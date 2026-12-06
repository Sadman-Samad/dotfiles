---
description: Check your Karigor usage and plan status — see remaining quota and get upgrade information
---

The user wants to check their **Karigor usage and plan status**.

Show them:

## Plan information

Query the gateway at `KARIGOR_GATEWAY_URL` with the stored `KARIGOR_TOKEN` to get:

1. **Available models** — call `/models` to see what this token is entitled to
2. **Plan inference** — if both `karigor-pro` and `karigor-free` are present, they're on a **paid plan**; if only `karigor-free`, they're on the **free plan**

## Quota status

For managed mode users, explain:

- Your quota is enforced per 30-day window
- When you approach or exceed your quota, requests will be blocked with HTTP 429
- To check exact usage, contact support or run: `./bin/karigor-admin user <token>`

For BYOK mode, explain:

- You're using your own provider key
- No quota is enforced by Karigor
- Consider opting in to telemetry to help improve the service: `/telemetry on`

## Upgrade information

If the user is on the free plan, show:

```
Free plan: karigor-free model only
Upgrade to Starter (100৳) or Pro to access karigor-pro (GLM 5.2)

To upgrade:
1. Send 100৳ (Starter) or 300৳ (Pro) via bKash to: <your-number>
2. Include your username in the reference
3. We'll enable your upgraded plan and send you a new token

Or contact: kubofintech.uk@gmail.com
```

If the user is on a paid plan, show:

```
Paid plan: karigor-pro + karigor-free models
Your quota resets every 30 days

Need more? Contact us for custom plans.
```

Keep the response brief and actionable.
