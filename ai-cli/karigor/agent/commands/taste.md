---
description: Teach Karigor your coding taste — record a preference or distill conventions from this session into TASTE.md
argument-hint: [optional preference, e.g. "always use pnpm, never npm"]
---
The user is teaching you their coding **taste** — durable conventions to follow in this repository.
Their input (may be empty): $ARGUMENTS

Do this:

1. Read `./TASTE.md` if it exists. If not, you'll create it. It is the human-readable,
   git-committable record of this project's conventions, grouped under short headings such as:
   **Package manager**, **Language & style**, **Formatting**, **Naming**, **Libraries**,
   **Architecture**, **Testing**, **Git/commits**, **Other**.

2. If the user gave input above, capture it as a concise imperative bullet under the right heading.
   If the input is empty, review **this session** — the edits you made and what the user accepted,
   corrected, reverted, or rejected — and infer 1–5 concrete, durable conventions. Add only
   high-signal rules that will apply to future work; skip one-off details.

3. Keep `TASTE.md` tight: short imperative bullets, deduplicated. Do not delete existing rules
   unless a new one directly contradicts them (then update in place).

4. Write `./TASTE.md`. Then mirror its content into `./.karigor/RULES.md` (create the `.karigor/`
   directory if needed), with this exact first line so it's clearly generated:
   `<!-- generated from TASTE.md by /taste — edit TASTE.md, not this file -->`
   This makes Karigor apply your taste as always-on rules starting immediately.

5. Show the user a 1–3 line summary of what you added or changed.
