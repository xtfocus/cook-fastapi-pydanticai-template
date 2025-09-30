# Recipe API (FastAPI + Redis + pydantic-ai)

Minimal backend that returns recipes and demonstrates:
- Task-based processing with Redis-backed status
- A slow simulated job (`/slow_cook`) and an agent-driven job (`/slow_cook_agent`)
- Simple static frontend to exercise endpoints

## Prerequisites
- Docker and Docker Compose
- OpenAI API key (only required for `/slow_cook_agent`)

## Quick start
1) Set environment (optional but recommended)

Create `.env` in repo root (see `.env.example`):
```
FRONTEND_URL=http://localhost:5173
REDIS_URL=redis://redis:6379/0
OPENAI_API_KEY=sk-yourkey
```

2) Start the stack
```
docker compose up -d --build
```

Services:
- Backend: http://localhost:8000
- Frontend: http://localhost:5173
- Redis: redis://localhost:6379 (inside compose use host `redis`)

## Endpoints
- POST `/slow_cook` → returns `{ task_id }`, sets status to `processing`, then to `completed` with a generated recipe after ~5s
- POST `/slow_cook_agent` → same as above but recipe is generated via pydantic-ai (requires `OPENAI_API_KEY`)
- GET `/status/{task_id}` → returns current status and data

Example (curl):
```
curl -i http://localhost:8000/slow_cook \
  -H "Content-Type: application/json" \
  -d '{"dish":"Ramen"}'

curl -sS http://localhost:8000/status/<TASK_ID>
```

## Frontend
A minimal static app is served via Nginx at http://localhost:5173. It can:
- Trigger Slow Cook
- Trigger Slow Cook (Agent)
- Poll Status

## Makefile helpers
All commands default to `API=http://localhost:8000`.

```
make slow DISH="Ramen"          # Start slow job, prints X-Task-ID
make agent DISH="Ramen"         # Start agent job (needs OPENAI_API_KEY)
make status TASK=<id>            # Get status once
make status-loop TASK=<id>       # Poll status 10x @ 2s
make redis-audit                 # Inspect Redis keys/values
```

## Notes
- The original YouTube analysis example was removed to keep this minimal.
- No hard-coded project names are used; compose hostnames (e.g. `redis`) are referenced dynamically.
