# Demo Backend Workflow Report

## Repository

- Repository URL: `https://github.com/britbufkin1225-web/webhook-event-api.git`
- Branch inspected: `main`
- Commit inspected: `b3dde7b60dc691b567ab88c9f1a93560a0ddda4e`
- Commit subject: `Add Prisma schema screenshot`

## Project Stack

- Framework: NestJS 11
- Runtime: Node.js and TypeScript
- Package manager: npm
- Database: SQLite
- ORM: Prisma 7 with the `better-sqlite3` adapter
- Testing: Jest, ts-jest, and Supertest
- API prefix: `/api/v1`

## Environment

Required:

```env
DATABASE_URL="file:./dev.db"
API_KEY="replace-with-at-least-16-characters"
```

Optional:

```env
PORT=3000
NODE_ENV=development
```

`API_KEY` is validated during startup but is not currently used to authenticate
routes.

## Setup And Validation

Run from the application repository:

```powershell
npm ci
$env:NODE_OPTIONS = "--use-system-ca"
$env:DATABASE_URL = "file:./dev.db"
$env:API_KEY = "local-demo-api-key"
$env:NODE_ENV = "test"
npx prisma generate
npx prisma migrate deploy
npm run lint
npm run build
npm test -- --runInBand
npm run test:e2e -- --runInBand
```

Verified results after the correction pass:

| Check | Result |
|---|---|
| Dependency install | PASS |
| Lint | PASS |
| Build | PASS |
| Unit/controller tests | 21/21 PASS |
| E2E tests | 3/3 PASS |
| Production startup | PASS |
| Root endpoint | PASS |
| Health endpoint | PASS |
| Event workflow | PASS |

## Start The Backend

Development:

```powershell
$env:DATABASE_URL = "file:./dev.db"
$env:API_KEY = "local-demo-api-key"
$env:PORT = "3000"
npm run start
```

Production build:

```powershell
npm run build
npm run start:prod
```

## Demo API Workflow

### Root

```bash
curl http://localhost:3000/
```

```text
Webhook Receiver API is running
```

### Health

```bash
curl http://localhost:3000/api/v1/health
```

```json
{"status":"ok"}
```

### Create Event

```bash
curl -X POST http://localhost:3000/api/v1/events \
  -H "Content-Type: application/json" \
  -d '{"source":"demo","eventType":"workflow.verified","payload":"{\"message\":\"demo event\"}"}'
```

Response shape:

```json
{
  "success": true,
  "message": "Event created successfully",
  "data": {
    "id": "<uuid>",
    "source": "demo",
    "eventType": "workflow.verified",
    "payload": "{\"message\":\"demo event\"}",
    "processed": false,
    "processedAt": null
  }
}
```

Set the returned ID:

```bash
EVENT_ID="<uuid>"
```

### List Events

```bash
curl "http://localhost:3000/api/v1/events?source=demo"
```

### Get Event

```bash
curl "http://localhost:3000/api/v1/events/$EVENT_ID"
```

### Mark Processed

```bash
curl -X PATCH "http://localhost:3000/api/v1/events/$EVENT_ID/processed"
```

### Summary

```bash
curl http://localhost:3000/api/v1/events/summary
```

Response shape:

```json
{
  "success": true,
  "message": "Event summary retrieved successfully",
  "data": {
    "totalEvents": 1,
    "processedEvents": 1,
    "unprocessedEvents": 0,
    "sources": {
      "demo": 1
    },
    "eventTypes": {
      "workflow.verified": 1
    }
  }
}
```

### Cleanup

```bash
curl -X DELETE "http://localhost:3000/api/v1/events/$EVENT_ID"
```

## Known Environment Issue

On the Windows verification machine, Prisma Client generation and schema
validation succeeded, but `prisma migrate deploy` returned the opaque message
`Schema engine error`. The installed schema-engine binary executed directly,
and the committed migration SQL successfully initialized SQLite when applied
through `better-sqlite3`.

This appears specific to Prisma CLI engine invocation on that machine. The
workflow script stops if migration fails rather than silently replacing the
documented Prisma setup.

## Final Status

**DEMO WORKFLOW READY**

The corrected application passes lint, build, unit tests, e2e tests, production
startup, validation rejection, and the complete event lifecycle over HTTP.

