import { Plugin } from "@opencode/plugin/tui"
import type { Context } from "@opencode/plugin/tui/context"
import type { UsageLimitsInfo } from "@opencode/client"
import { createEffect, createMemo, createSignal } from "solid-js"
import {
  buildSegments,
  contextPercentage,
  modelContextLimit,
  modelName,
  quotaText,
} from "./status.js"

function Footer(props: {
  context: Context
  sessionID?: string
  dirty: () => boolean | undefined
  quota: () => UsageLimitsInfo | null | undefined
}) {
  const { context } = props
  const location = context.location ?? context.data.location.default()

  createEffect(() => {
    if (props.sessionID) void context.data.session.message.sync(props.sessionID).catch(() => undefined)
  })

  const selected = () => context.ui.model.current()
  const models = () => context.data.location.model.list(location)
  const usedContext = createMemo(() =>
    props.sessionID
      ? contextPercentage(
          context.data.session.message.list(props.sessionID),
          modelContextLimit(selected(), models()),
        )
      : undefined,
  )
  const segments = createMemo(() =>
    buildSegments({
      path: context.ui.format.path(location.directory),
      branch: context.data.location.vcs.info(location)?.branch.current,
      dirty: props.dirty(),
      model: modelName(selected(), models()),
      context: usedContext(),
      cost: props.sessionID ? context.data.session.cost(props.sessionID) : undefined,
      quota: quotaText(props.quota()),
    }),
  )

  return <text fg={context.theme.text.muted}>{segments().map((segment) => segment.text).join("  ·  ")}</text>
}

export default Plugin.define({
  id: "agent-statusline",
  setup(context) {
    const location = context.location ?? context.data.location.default()
    const [dirty, setDirty] = createSignal<boolean | undefined>()
    const [quota, setQuota] = createSignal<UsageLimitsInfo | null | undefined>()
    let disposed = false
    let dirtyRequest = 0
    let quotaRequest = 0

    async function refreshDirty() {
      const request = ++dirtyRequest
      try {
        const response = await context.client.vcs.status({ location })
        if (!disposed && request === dirtyRequest) setDirty(response.data.length > 0)
      } catch {
        if (!disposed && request === dirtyRequest) setDirty(undefined)
      }
    }

    async function refreshQuota() {
      const request = ++quotaRequest
      try {
        const response = await context.client.usage.limits({ location })
        if (!disposed && request === quotaRequest) setQuota(response.data)
      } catch {
        if (!disposed && request === quotaRequest) setQuota(undefined)
      }
    }

    void context.data.location.model.sync(location).catch(() => undefined)
    void context.data.location.vcs.sync(location).catch(() => undefined)
    void refreshDirty()
    void refreshQuota()

    const unsubscribers = [
      context.data.on("vcs.branch.updated", () => void refreshDirty()),
      context.data.on("filesystem.changed", () => void refreshDirty()),
      context.data.on("session.execution.succeeded", () => {
        void refreshDirty()
        void refreshQuota()
      }),
      context.data.on("session.execution.failed", () => void refreshQuota()),
    ]
    const removeHome = context.ui.slot({
      append: "home.footer.status",
      render: () => <Footer context={context} dirty={dirty} quota={quota} />,
    })
    const removePrompt = context.ui.slot({
      append: "prompt.footer.status",
      render: (input) => (
        <Footer context={context} sessionID={input.sessionID} dirty={dirty} quota={quota} />
      ),
    })

    return () => {
      disposed = true
      removeHome()
      removePrompt()
      unsubscribers.forEach((unsubscribe) => unsubscribe())
    }
  },
})
