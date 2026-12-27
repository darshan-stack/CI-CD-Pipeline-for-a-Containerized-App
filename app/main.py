"""ContainerFlow demonstration API with Prometheus instrumentation."""

from __future__ import annotations

import os
from time import perf_counter

from fastapi import FastAPI, HTTPException, Request, Response
from prometheus_client import CONTENT_TYPE_LATEST, Counter, Histogram, generate_latest

from app.database import check_database_connection

APP_VERSION = os.getenv("APP_VERSION", "dev")

HTTP_REQUESTS = Counter(
    "containerflow_http_requests_total",
    "Total HTTP requests handled by the API.",
    ("method", "route", "status_code"),
)
HTTP_REQUEST_DURATION = Histogram(
    "containerflow_http_request_duration_seconds",
    "HTTP request duration in seconds.",
    ("method", "route"),
)

app = FastAPI(
    title="ContainerFlow API",
    description="A small API used to exercise an end-to-end CI/CD delivery pipeline.",
    version=APP_VERSION,
)


@app.middleware("http")
async def observe_http_requests(request: Request, call_next):
    """Record request count and latency without creating high-cardinality path labels."""
    if request.url.path == "/metrics":
        return await call_next(request)

    started = perf_counter()
    status_code = 500
    try:
        response = await call_next(request)
        status_code = response.status_code
        return response
    finally:
        route = request.scope.get("route")
        route_name = getattr(route, "path", "unmatched")
        labels = (request.method, route_name)
        HTTP_REQUESTS.labels(*labels, str(status_code)).inc()
        HTTP_REQUEST_DURATION.labels(*labels).observe(perf_counter() - started)


@app.get("/metrics", tags=["observability"], include_in_schema=False)
def metrics() -> Response:
    """Expose Prometheus metrics in the standard text exposition format."""
    return Response(content=generate_latest(), media_type=CONTENT_TYPE_LATEST)


@app.get("/", tags=["service"])
def root() -> dict[str, str]:
    return {"service": "containerflow-api", "version": APP_VERSION}


@app.get("/health/live", tags=["health"])
def liveness() -> dict[str, str]:
    """Indicate that the API process is alive; do not depend on PostgreSQL."""
    return {"status": "alive"}


@app.get("/health/ready", tags=["health"])
def readiness() -> dict[str, str]:
    """Indicate whether the API can serve traffic requiring its database."""
    if not check_database_connection():
        raise HTTPException(
            status_code=503,
            detail={"status": "not_ready", "dependency": "postgresql"},
        )
    return {"status": "ready"}


@app.get("/version", tags=["service"])
def version() -> dict[str, str]:
    return {"version": APP_VERSION}
