---
name: deploy-firebase-gcp
description: Configure Firebase and deploy containerized backends to GCP Cloud Run.
---

# Deploy Firebase GCP

Use for Firebase mobile config and Docker/GCP deploys (`kube-app-flutter`, `ocr_analysis`).

## Firebase

- Source of truth: `kube-app-flutter/firebase.json` for project `kubemoney-ai`.
- After app ID changes, regenerate `android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist` with FlutterFire.
- Never commit `distribution.p12` or `.mobileprovision` files.

## GCP Cloud Run

- Source of truth: `ocr_analysis/Dockerfile` (Node frontend stage, Python `uvicorn app.main:app` stage) and `docker-compose.yml`.
- Build: `docker build -t ocr-app .`.
- Run: `docker compose up --build`.
- Deploy: `gcloud run deploy` with the service name and region from `DEPLOYMENT-GCP.md`.
- Keep `env.yaml` and Cloud Run env vars in sync; never commit secrets.
