import type { ExtensionAPI, ExtensionContext } from "@mariozechner/pi-coding-agent";
import { truncateToWidth, visibleWidth } from "@mariozechner/pi-tui";

function displayPath(ctx: ExtensionContext): string {
	const cwd = ctx.sessionManager.getCwd() || ctx.cwd;
	const home = process.env.HOME || process.env.USERPROFILE;
	if (!home) return cwd;
	if (cwd === home) return "~";
	if (cwd.startsWith(`${home}/`) || cwd.startsWith(`${home}\\`)) return `~${cwd.slice(home.length)}`;
	return cwd;
}

function sessionCost(ctx: ExtensionContext): number {
	let cost = 0;
	for (const entry of ctx.sessionManager.getEntries()) {
		if (entry.type === "message" && entry.message.role === "assistant") {
			cost += entry.message.usage.cost.total;
		}
	}
	return cost;
}

function percentageRemaining(used: number, unitScale: number): string | undefined {
	if (!Number.isFinite(used) || used < 0 || used > unitScale) return undefined;
	return `${Math.round(100 - (used / unitScale) * 100)}%`;
}

// Use only quota information supplied by the provider; never poll a usage endpoint.
function providerQuota(headers: Record<string, string>): string | undefined {
	const normalized: Record<string, string> = {};
	for (const [key, value] of Object.entries(headers)) normalized[key.toLowerCase()] = value;
	const numberHeader = (name: string): number | undefined => {
		const raw = normalized[name];
		if (raw === undefined || raw.trim() === "") return undefined;
		const value = Number(raw);
		return Number.isFinite(value) ? value : undefined;
	};

	const codexUsed = numberHeader("x-codex-primary-used-percent");
	if (codexUsed !== undefined) {
		const remaining = percentageRemaining(codexUsed, 100);
		if (remaining !== undefined) return remaining;
	}
	for (const name of ["anthropic-ratelimit-unified-5h-utilization", "anthropic-ratelimit-unified-7d-utilization"]) {
		const used = numberHeader(name);
		if (used === undefined) continue;
		const remaining = percentageRemaining(used, used <= 1 ? 1 : 100);
		if (remaining !== undefined) return remaining;
	}
	for (const kind of ["requests", "tokens"]) {
		const remaining = numberHeader(`x-ratelimit-remaining-${kind}`);
		const limit = numberHeader(`x-ratelimit-limit-${kind}`);
		if (remaining === undefined || limit === undefined || limit <= 0 || remaining < 0) continue;
		return `${Math.round(Math.min(100, (remaining / limit) * 100))}%`;
	}
	return undefined;
}

function cleanStatus(text: string): string {
	return text.replace(/[\r\n\t]/g, " ").replace(/ +/g, " ").trim();
}

export default function agentStatusline(pi: ExtensionAPI) {
	let ctx: ExtensionContext | undefined;
	let requestRender: () => void = () => {};
	let disposeFooter: (() => void) | undefined;
	let gitAbort: AbortController | undefined;
	let gitRevision = 0;
	let dirty: boolean | undefined;
	let cost = 0;
	let contextPercent: number | null | undefined;
	let quota: string | undefined;

	function refreshSession(): void {
		if (!ctx) return;
		cost = sessionCost(ctx);
		contextPercent = ctx.getContextUsage()?.percent;
		requestRender();
	}

	async function refreshGit(): Promise<void> {
		if (!ctx) return;
		const sessionCtx = ctx;
		const revision = ++gitRevision;
		gitAbort?.abort();
		const controller = new AbortController();
		gitAbort = controller;
		try {
			const result = await pi.exec("git", ["status", "--porcelain=v1", "--untracked-files=normal"], {
				cwd: sessionCtx.cwd,
				signal: controller.signal,
				timeout: 2000,
			});
			if (revision !== gitRevision || ctx !== sessionCtx) return;
			dirty = result.code === 0 ? result.stdout.trim().length > 0 : undefined;
			requestRender();
		} catch {
			// Aborted or unavailable Git simply leaves the dirty marker unavailable.
		} finally {
			if (gitAbort === controller) gitAbort = undefined;
		}
	}

	function installFooter(sessionCtx: ExtensionContext): void {
		ctx = sessionCtx;
		dirty = undefined;
		quota = undefined;
		refreshSession();
		if (!sessionCtx.hasUI) return;
		sessionCtx.ui.setFooter((tui, theme, footerData) => {
			requestRender = () => tui.requestRender();
			let disposed = false;
			const unsubscribe = footerData.onBranchChange(() => {
				void refreshGit();
				requestRender();
			});
			disposeFooter = () => {
				if (disposed) return;
				disposed = true;
				unsubscribe();
				if (requestRender) requestRender = () => {};
			};

			return {
				dispose: disposeFooter,
				invalidate() {},
				render(width: number): string[] {
					if (width <= 0) return [""];
					const branch = footerData.getGitBranch();
					const path = displayPath(sessionCtx) + (branch ? ` (${branch}${dirty ? "*" : ""})` : "");
					const model = sessionCtx.model?.id;
					const modelText = model
						? footerData.getAvailableProviderCount() > 1
							? `(${sessionCtx.model?.provider}) ${model}`
							: model
						: "";
					let pathLine: string;
					if (modelText && visibleWidth(path) + visibleWidth(modelText) + 2 <= width) {
						pathLine = path + " ".repeat(width - visibleWidth(path) - visibleWidth(modelText)) + modelText;
					} else if (modelText && visibleWidth(modelText) + 4 < width) {
						const pathWidth = width - visibleWidth(modelText) - 2;
						pathLine = truncateToWidth(path, pathWidth, "...") + "  " + modelText;
					} else {
						pathLine = truncateToWidth(path + (modelText ? `  ${modelText}` : ""), width, "...");
					}

					const stats: string[] = [];
					if (contextPercent !== undefined && contextPercent !== null) {
						const context = `ctx ${contextPercent.toFixed(1)}%`;
						stats.push(theme.fg(contextPercent > 90 ? "error" : contextPercent > 70 ? "warning" : "dim", context));
					}
					stats.push(theme.fg("dim", `$${cost.toFixed(3)}`));
					if (quota !== undefined) stats.push(theme.fg("dim", `quota ${quota}`));
					const lines = [
						truncateToWidth(theme.fg("dim", pathLine), width, theme.fg("dim", "...")),
						truncateToWidth(stats.join(theme.fg("dim", "  ")), width, theme.fg("dim", "...")),
					];
					const statuses = Array.from(footerData.getExtensionStatuses().entries())
						.sort(([a], [b]) => a.localeCompare(b))
						.map(([, text]) => cleanStatus(text))
						.filter(Boolean);
					if (statuses.length > 0) {
						lines.push(truncateToWidth(statuses.join(" "), width, theme.fg("dim", "...")));
					}
					return lines;
				},
			};
		});
		void refreshGit();
	}

	pi.on("session_start", (_event, sessionCtx) => installFooter(sessionCtx));
	pi.on("session_shutdown", (_event, sessionCtx) => {
		gitRevision++;
		gitAbort?.abort();
		gitAbort = undefined;
		disposeFooter?.();
		disposeFooter = undefined;
		requestRender = () => {};
		if (sessionCtx.hasUI) sessionCtx.ui.setFooter(undefined);
		ctx = undefined;
	});
	pi.on("model_select", () => {
		quota = undefined;
		refreshSession();
	});
	pi.on("message_end", refreshSession);
	pi.on("turn_end", () => {
		refreshSession();
		void refreshGit();
	});
	pi.on("session_compact", refreshSession);
	pi.on("session_tree", refreshSession);
	pi.on("user_bash", () => void refreshGit());
	pi.on("tool_execution_end", (event) => {
		if (event.toolName === "bash" || event.toolName === "edit" || event.toolName === "write") void refreshGit();
	});
	pi.on("after_provider_response", (event) => {
		const nextQuota = providerQuota(event.headers);
		if (nextQuota !== undefined) {
			quota = nextQuota;
			requestRender();
		}
	});
}
