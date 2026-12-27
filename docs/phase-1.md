# Phase 1 — Application foundation

## Scope

Phase 1 creates a small but realistic FastAPI service with:

- a liveness endpoint that checks only the process;
- a readiness endpoint that verifies PostgreSQL connectivity;
- unit tests that cover healthy and unhealthy dependency states;
- a multi-stage Docker image running as a non-root user;
- a local Docker Compose environment with PostgreSQL health gating;
- a GitHub Actions workflow for linting, compilation, and tests.

## Local development

Create and activate a virtual environment:

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r requirements-dev.txt
```

Run quality checks:

```bash
ruff check .
python -m compileall -q app tests
python -m pytest -q
```

Run the application and database:

```bash
docker compose up --build -d
docker compose ps
curl --fail http://localhost:8000/health/live
curl --fail http://localhost:8000/health/ready
curl --fail http://localhost:8000/version
```

Inspect logs and stop the environment:

```bash
docker compose logs --tail=100 api db
docker compose down
```

To remove the local PostgreSQL data volume as well (destructive):

```bash
docker compose down --volumes
```

## Acceptance criteria

- [ ] `ruff check .` exits successfully.
- [ ] `python -m pytest -q` passes all tests.
- [ ] Compose starts both services without restart loops.
- [ ] `/health/live` returns HTTP 200.
- [ ] `/health/ready` returns HTTP 200 only when PostgreSQL is reachable.
- [ ] The API container runs as UID 10001, not root.
- [ ] The second Compose start does not require manual database setup.

## Important design note

The default database credentials in `compose.yaml` are for local development only. They must not be reused in a public or production deployment. Later phases will introduce secure secret handling and deployment-specific configuration.
