# Webhook Event API Demo Workflow

This repository contains the verification and demonstration workflow for:

https://github.com/britbufkin1225-web/webhook-event-api

It is intentionally separate from the application repository. The workflow
installs dependencies, validates the backend, starts it locally, exercises the
event API, and removes the demonstration event.

## Contents

- `DEMO_BACKEND_WORKFLOW.md` - verified setup, commands, API examples, and
  known environment limitations.
- `scripts/demo-backend.ps1` - reusable Windows PowerShell demo runner.

## Run

From this repository:

```powershell
.\scripts\demo-backend.ps1 -ApiRepoPath "C:\path\to\webhook-event-api"
```

The script does not edit application source files. It creates normal ignored
runtime artifacts such as `node_modules`, `dist`, the generated Prisma client,
and the local SQLite database.

