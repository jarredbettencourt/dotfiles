import type {
  ModelInfo,
  SessionMessageInfo,
  UsageLimitsInfo,
} from "@opencode/client"

export type ModelSelection = {
  readonly providerID: string
  readonly modelID: string
  readonly variant?: string
}

export type Segment = {
  readonly id: "path" | "branch" | "model" | "context" | "cost" | "quota"
  readonly text: string
}

export function tokenTotal(tokens: {
  input: number
  output: number
  reasoning: number
  cache: { read: number; write: number }
}): number {
  return tokens.input + tokens.output + tokens.reasoning + tokens.cache.read + tokens.cache.write
}

export function contextPercentage(
  messages: readonly SessionMessageInfo[],
  contextLimit: number | undefined,
): number | undefined {
  if (contextLimit === undefined || !Number.isFinite(contextLimit) || contextLimit <= 0) return undefined
  for (let index = messages.length - 1; index >= 0; index--) {
    const message = messages[index]
    if (message.type !== "assistant" || !message.tokens) continue
    return Math.max(0, Math.min(100, Math.round((tokenTotal(message.tokens) / contextLimit) * 100)))
  }
  return undefined
}

export function modelName(
  selected: ModelSelection | undefined,
  models: readonly ModelInfo[] | undefined,
): string | undefined {
  if (!selected) return undefined
  const model = models?.find(
    (candidate) =>
      candidate.providerID === selected.providerID &&
      (candidate.modelID === selected.modelID || candidate.id === selected.modelID),
  )
  const name = model?.name || selected.modelID
  return selected.variant ? `${name} (${selected.variant})` : name
}

export function modelContextLimit(
  selected: ModelSelection | undefined,
  models: readonly ModelInfo[] | undefined,
): number | undefined {
  if (!selected) return undefined
  return models?.find(
    (candidate) =>
      candidate.providerID === selected.providerID &&
      (candidate.modelID === selected.modelID || candidate.id === selected.modelID),
  )?.limit.context
}

export function costText(cost: number | undefined): string | undefined {
  if (cost === undefined || !Number.isFinite(cost) || cost < 0) return undefined
  if (cost > 0 && cost < 0.01) return "<$0.01"
  return `$${cost.toFixed(2)}`
}

export function quotaText(limits: UsageLimitsInfo | null | undefined): string | undefined {
  if (!limits) return undefined

  const meters = [limits.go?.rolling, limits.go?.weekly, limits.go?.monthly].filter(
    (meter) => meter && Number.isFinite(meter.percent),
  )
  if (meters.length > 0) {
    const remaining = Math.min(...meters.map((meter) => 100 - meter!.percent))
    return `${Math.max(0, Math.min(100, Math.round(remaining)))}%`
  }

  const budgets = limits.budgets.filter(
    (budget) => budget.picked && Number.isFinite(budget.limit) && budget.limit > 0 && Number.isFinite(budget.spent),
  )
  if (budgets.length === 0) return undefined
  const budget = budgets.reduce((tightest, candidate) =>
    candidate.limit - candidate.spent < tightest.limit - tightest.spent ? candidate : tightest,
  )
  return `${costText(Math.max(0, budget.limit - budget.spent))} left`
}

export function buildSegments(input: {
  path?: string
  branch?: string
  dirty?: boolean
  model?: string
  context?: number
  cost?: number
  quota?: string
}): Segment[] {
  const segments: Segment[] = []
  if (input.path) segments.push({ id: "path", text: input.path })
  if (input.branch) segments.push({ id: "branch", text: `${input.branch}${input.dirty ? "*" : ""}` })
  if (input.model) segments.push({ id: "model", text: input.model })
  if (input.context !== undefined) segments.push({ id: "context", text: `ctx ${input.context}%` })
  const cost = costText(input.cost)
  if (cost) segments.push({ id: "cost", text: cost })
  if (input.quota) segments.push({ id: "quota", text: `quota ${input.quota}` })
  return segments
}
