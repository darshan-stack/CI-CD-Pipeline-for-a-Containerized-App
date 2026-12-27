"""ContainerFlow demonstration API."""

from __future__ import annotations

import os

from fastapi import FastAPI, HTTPException
from fastapi.responses import JSONResponse

from app.database import check_database_connection

APP_VERSION = os.getenv("APP_VERSION", "dev")

app = FastAPI(
    title="ContainerFlow API",
    description="A small API used to exercise an end-to-end CI/CD delivery pipeline.",
    version=APP_VERSION,
)


@app.get("/", tags=["service"])
def root() -> dict[str, str]:
    return {"service": "containerflow-api", "version": APP_VERSION}


@app.get("/health/live", tags=["health"])
def liveness() -> dict[str, str]:
    """Indicate that the API process is alive; do not depend on PostgreSQL."""
    return {"status": "alive"}


@app.get("/health/ready", tags=["health"])
def readiness() -> dict[str, str] | JSONResponse:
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
