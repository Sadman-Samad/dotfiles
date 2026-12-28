import { execFile, execFileSync } from "node:child_process"
import { promisify } from "node:util"
import { define } from "@opencode-ai/plugin/v2/promise"

const run = promisify(execFile)

const SERVERS: Record<string, { unit: string; port: number }> = {
  "llama.cpp-saluki": { unit: "llama-saluki.service", port: 8081 },
  "llama.cpp": { unit: "llama-server.service", port: 8080 },
  "llama-inkling": { unit: "llama-inkling.service", port: 8082 },
  "llama-inkling-iq3": { unit: "llama-inkling-iq3.service", port: 8083 },
  "llama-qwen36": { unit: "llama-qwen36.service", port: 8084 },
  "llama-glimmer": { unit: "llama-glimmer.service", port: 8085 },
  "llama-glimmer-q4": { unit: "llama-glimmer-q4.service", port: 8086 },
}

const ALL_UNITS = Object.values(SERVERS).map((s) => s.unit)

export default define({
  id: "llama-autostart",
  async setup(ctx) {
    let last = "off"
    let activeUnit: string | null = null
    let queue: Promise<void> = Promise.resolve()

    function stopSync() {
      if (!activeUnit) return
      const unit = activeUnit
      activeUnit = null
      try {
        execFileSync("systemctl", ["--user", "stop", unit], {
          stdio: "ignore",
          timeout: 5000,
        })
      } catch {}
    }

    process.once("exit", stopSync)

    async function waitReady(port: number) {
      for (let i = 0; i < 120; i++) {
        try {
          const res = await fetch(`http://127.0.0.1:${port}/v1/models`, {
            signal: AbortSignal.timeout(1500),
          })
          if (res.ok) return
        } catch {}
        await new Promise((resolve) => setTimeout(resolve, 1000))
      }
    }

    async function stopAll() {
      activeUnit = null
      await run("systemctl", ["--user", "stop", ...ALL_UNITS]).catch(() => {})
    }

    async function sync(providerID?: string) {
      const target = providerID && SERVERS[providerID] ? providerID : null
      const key = target ?? "off"
      if (key === last) return

      if (target) {
        const { unit, port } = SERVERS[target]
        const others = ALL_UNITS.filter((u) => u !== unit)
        await run("systemctl", ["--user", "stop", ...others]).catch(() => {})
        await run("systemctl", ["--user", "start", unit]).catch(() => {})
        activeUnit = unit
        await waitReady(port)
      } else {
        await stopAll()
      }
      last = key
    }

    await ctx.session.hook("context", async (event) => {
      queue = queue
        .then(() => sync(event.model?.providerID))
        .catch(() => {})
      await queue
    })
  },
})
