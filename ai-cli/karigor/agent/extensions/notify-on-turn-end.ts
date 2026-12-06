import type { ExtensionAPI } from "@oh-my-pi/pi-coding-agent";

/**
 * notify-on-turn-end
 *
 * Fires a native macOS banner notification whenever the agent finishes
 * responding to a user message (turn_end). Useful when you've switched
 * away from the terminal while a long task runs.
 *
 * - Skips headless/subagent runs (no UI) so task batches don't spam.
 * - Reports elapsed wall-clock time for the turn.
 * - Failures are swallowed: a notification hiccup must never break the agent.
 */
export default function notifyOnTurnEnd(pi: ExtensionAPI): void {
  pi.setLabel("Notify on turn end");

  // Track when the current turn started so the notification can show duration.
  let turnStartedAt: number | undefined;

  pi.on("turn_start", () => {
    turnStartedAt = Date.now();
  });

  pi.on("turn_end", async (_event, ctx) => {
    // No UI => headless / subagent / print mode. Skip silently.
    if (!ctx.hasUI) return;

    const elapsedMs =
      turnStartedAt !== undefined ? Date.now() - turnStartedAt : undefined;
    turnStartedAt = undefined;

    const elapsedLabel =
      elapsedMs !== undefined ? formatDuration(elapsedMs) : "";

    const title = "Karigor · turn complete";
    const body = [
      ctx.cwd ? shortCwd(ctx.cwd) : "session finished",
      elapsedLabel ? `· ${elapsedLabel}` : "",
    ]
      .filter(Boolean)
      .join(" ");

    try {
      await pi.exec(
        "osascript",
        [
          "-e",
          `display notification ${JSON.stringify(body)} with title ${JSON.stringify(
            title,
          )} sound name "Glass"`,
        ],
        { cwd: ctx.cwd },
      );
    } catch {
      // Swallow: notifications are best-effort and must not affect the agent.
    }
  });
}

function formatDuration(ms: number): string {
  const s = Math.round(ms / 1000);
  if (s < 60) return `${s}s`;
  const m = Math.floor(s / 60);
  const rem = s % 60;
  return rem ? `${m}m ${rem}s` : `${m}m`;
}

function shortCwd(cwd: string): string {
  const base = cwd.split("/").filter(Boolean).pop();
  return base ?? cwd;
}
