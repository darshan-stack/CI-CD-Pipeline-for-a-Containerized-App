"""Small PostgreSQL connectivity check used by the readiness endpoint."""

from __future__ import annotations

import os

import psycopg


def check_database_connection() -> bool:
    """Return whether PostgreSQL accepts a simple query.

    Connection details are supplied through environment variables so the same
    image can run in Compose, Kubernetes, or another container platform.
    """
    database_url = os.getenv(
        "DATABASE_URL",
        "postgresql://containerflow:containerflow-dev-only@localhost:5432/containerflow",
    )
    timeout = int(os.getenv("DB_CONNECT_TIMEOUT", "2"))

    try:
        with psycopg.connect(database_url, connect_timeout=timeout) as connection:
            connection.execute("SELECT 1")
        return True
    except psycopg.Error:
        return False
