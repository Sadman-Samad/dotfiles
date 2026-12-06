---
type: project
---

Always use TDD for all code changes: write the failing test first, watch it fail, then implement the fix, then run the full gates.

Agent hub is single-user only (no other users will access it); password/multi-user auth explicitly declined for now — shared token + Cloudflare tunnel is the accepted setup.