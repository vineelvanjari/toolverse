/**
 * Zero-dependency JS client for the TOOLVERSE Factory REST API.
 */
export class ToolverseFactoryClient {
  constructor({ baseUrl = 'http://127.0.0.1:4310', token = '' } = {}) {
    this.baseUrl = baseUrl.replace(/\/$/, '');
    this.token = token;
  }

  async _request(method, path, body = undefined) {
    const headers = { 'Content-Type': 'application/json' };
    if (this.token) headers['X-Toolverse-Token'] = this.token;
    const res = await fetch(`${this.baseUrl}${path}`, {
      method,
      headers,
      body: body !== undefined ? JSON.stringify(body) : undefined,
    });
    const data = await res.json();
    if (!res.ok) throw new Error(data.error || `HTTP ${res.status}`);
    return data;
  }

  getOverview() { return this._request('GET', '/api/overview'); }
  listOpportunities() { return this._request('GET', '/api/opportunities'); }
  setStatus(idOrSlug, status, note = '') {
    return this._request('POST', `/api/opportunities/${encodeURIComponent(idOrSlug)}/status`, { status, note });
  }
  runDiscoverer() { return this._request('POST', '/api/actions/discover'); }
  generatePlan(idOrSlug) { return this._request('POST', `/api/actions/plan/${encodeURIComponent(idOrSlug)}`); }
  createBuildTask(slug, targetAgent = 'antigravity') {
    return this._request('POST', `/api/actions/build-task/${encodeURIComponent(slug)}`, { targetAgent });
  }
  runQualityAudit(slug) { return this._request('POST', `/api/actions/qa/${encodeURIComponent(slug)}`); }
  toggleScheduledPause(paused) { return this._request('POST', '/api/settings', { scheduledWorkflowsPaused: Boolean(paused) }); }
}
