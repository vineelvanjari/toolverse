"""Zero-dependency Python client for the TOOLVERSE Factory REST API."""

from __future__ import annotations

import json
import urllib.request
from typing import Any


class ToolverseFactoryClient:
    def __init__(self, base_url: str = "http://127.0.0.1:4310", token: str = "") -> None:
        self.base_url = base_url.rstrip("/")
        self.token = token

    def _request(self, method: str, path: str, body: dict[str, Any] | None = None) -> Any:
        headers = {"Content-Type": "application/json"}
        if self.token:
            headers["X-Toolverse-Token"] = self.token
        data = json.dumps(body).encode("utf-8") if body is not None else None
        req = urllib.request.Request(f"{self.base_url}{path}", data=data, headers=headers, method=method)
        with urllib.request.urlopen(req, timeout=30) as resp:
            return json.loads(resp.read().decode("utf-8"))

    def get_overview(self) -> dict[str, Any]:
        return self._request("GET", "/api/overview")

    def list_opportunities(self) -> list[dict[str, Any]]:
        return self._request("GET", "/api/opportunities")

    def set_status(self, id_or_slug: str, status: str, note: str = "") -> dict[str, Any]:
        return self._request("POST", f"/api/opportunities/{id_or_slug}/status", {"status": status, "note": note})

    def run_quality_audit(self, slug: str) -> dict[str, Any]:
        return self._request("POST", f"/api/actions/qa/{slug}")
