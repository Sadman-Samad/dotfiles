---
description: Create a new Karigor plugin — the agent scaffolds, links, and verifies it loads
argument-hint: "<what the plugin should do, e.g. 'a tool that counts lines of code'>"
---

The user wants to **author a new Karigor plugin**. Their description: $ARGUMENTS

You will scaffold a working plugin package, install it locally, and verify it loads.

## Plugin location

All agent-authored plugins live in the user's global studio folder:
- **Folder:** `~/.karigor/studio/<slug>/`
- This is a personal workspace that follows the user across projects
- Plugins are linked globally via `karigor plugin link`

## Step 1 — Generate a valid plugin name/slug

From the user's description, create a **kebab-case slug** (lowercase, hyphens only). Examples:
- "tool that counts lines of code" → `loc-counter`
- "convert markdown to pdf" → `md-to-pdf`
- "git blame helper" → `git-blame-helper`

**Constraints:**
- Must be a valid npm package name (no spaces, no special chars except `-`)
- Keep it short but descriptive (2-3 words max)
- Must not conflict with existing plugins in `~/.karigor/studio/`

Show the user the chosen slug before proceeding.

## Step 2 — Scaffold the plugin package

Create the folder `~/.karigor/studio/<slug>/` and write these files:

### `package.json`

```json
{
  "name": "<slug>",
  "version": "0.1.0",
  "description": "A Karigor plugin: <one-line summary based on user input>",
  "type": "module",
  "omp": {
    "extensions": ["./index.ts"]
  }
}
```

### `index.ts` (the extension entry point)

Write a TypeScript extension that:
1. **Default-exports** a factory function: `(pi) => { ... }`
2. **Registers only during load** — no runtime calls in the factory body
3. **Uses `pi.zod`** for parameter schemas (zod/v4 is canonical)
4. **Registers at least one capability** — tool, command, or hook

Choose the best fit based on the user's description:

- **Tool** (most common): `pi.registerTool({ name, label, description, parameters: pi.zod.object({...}), async execute(...) {...} })`
- **Command:** `pi.registerCommand("<name>", { description, handler: async (args, ctx) => {...} })`
- **Hook:** `pi.on("event_name", async (event, ctx) => {...})`

**Writing guidelines:**
- Use `pi.zod.object({...})` for tool parameters
- Tool `execute` signature: `(toolCallId, params, signal, onUpdate, ctx) => Promise<{content: [...], details?: {...}>`
- Command handlers get `(args, ctx)` where `ctx` has `ui`, `cwd`, `sessionManager`, etc.
- Keep it focused on the described functionality
- Include inline comments explaining what each part does

## Step 3 — Install and verify

1. **Create the studio dir if missing:**
   ```bash
   mkdir -p ~/.karigor/studio
   ```

2. **Link the plugin** (this validates the package and enables it):
   ```bash
   karigor plugin link ~/.karigor/studio/<slug>
   ```

3. **Verify it loaded:**
   ```bash
   karigor plugin list | grep <slug>
   ```

If the link command fails (e.g., syntax error, missing factory export), report the error and offer to fix the code. The engine's built-in validation checks that:
- `package.json` has a valid `name`
- The `omp.extensions` entry points exist and **import to a function**

## Step 4 — Report completion

Show the user:
1. **Plugin path:** `~/.karigor/studio/<slug>/`
2. **What was registered:** tool/command/hook name and what it does
3. **Next steps:** "Restart karigor or run `/reload-plugins` to use `<tool-or-command-name>`"

Keep the summary concise (3-4 lines max).
