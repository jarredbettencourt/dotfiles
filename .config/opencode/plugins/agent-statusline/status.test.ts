import assert from "node:assert/strict"
import test from "node:test"
import type { ModelInfo, SessionMessageInfo, UsageLimitsInfo } from "@opencode/client"
import { buildSegments, contextPercentage, modelName, quotaText } from "./status.ts"

const assistant = (input: number, output: number, read: number, write: number) =>
  ({
    type: "assistant",
    tokens: { input, output, reasoning: 5, cache: { read, write } },
  }) as SessionMessageInfo

test("renders every available field from session and location data", () => {
  assert.deepEqual(
    buildSegments({ path: "~/work/app", branch: "main", dirty: true, model: "Ergo", context: 42, cost: 1.234, quota: "73%" }),
    [
      { id: "path", text: "~/work/app" },
      { id: "branch", text: "main*" },
      { id: "model", text: "Ergo" },
      { id: "context", text: "ctx 42%" },
      { id: "cost", text: "$1.23" },
      { id: "quota", text: "quota 73%" },
    ],
  )
})

test("omits missing and unmeasured fields", () => {
  assert.deepEqual(buildSegments({ path: "/tmp", dirty: false }), [{ id: "path", text: "/tmp" }])
  assert.equal(contextPercentage([], 200_000), undefined)
  assert.equal(contextPercentage([assistant(100, 0, 0, 0)], undefined), undefined)
  assert.equal(quotaText(null), undefined)
  assert.equal(quotaText({ budgets: [] } as UsageLimitsInfo), undefined)
})

test("uses the latest assistant request including cache tokens", () => {
  const messages = [assistant(20_000, 1_000, 5_000, 2_000), assistant(40_000, 2_000, 4_000, 1_000)]
  assert.equal(contextPercentage(messages, 100_000), 47)
  assert.equal(contextPercentage([assistant(90_000, 20_000, 0, 0)], 100_000), 100)
})

test("uses the native model display name and variant", () => {
  const models = [
    { id: "amazon/ergo", modelID: "ergo", providerID: "bedrock", name: "Ergo", limit: { context: 200_000 } },
  ] as ModelInfo[]
  assert.equal(modelName({ providerID: "bedrock", modelID: "ergo", variant: "high" }, models), "Ergo (high)")
  assert.equal(modelName({ providerID: "other", modelID: "unknown" }, models), "unknown")
})

test("shows the tightest remaining provider quota", () => {
  const limits = {
    go: {
      rolling: { percent: 25, limited: false, resetsAt: 0 },
      weekly: { percent: 40, limited: false, resetsAt: 0 },
      monthly: { percent: 10, limited: false, resetsAt: 0 },
    },
    budgets: [],
  } as UsageLimitsInfo
  assert.equal(quotaText(limits), "60%")
})

test("falls back to the selected monetary budget", () => {
  const limits = {
    budgets: [
      { picked: false, limit: 100, spent: 90 },
      { picked: true, limit: 50, spent: 12.5 },
      { picked: true, limit: 20, spent: 5 },
    ],
  } as UsageLimitsInfo
  assert.equal(quotaText(limits), "$15.00 left")
})
