const esc = (s) =>
  String(s ?? '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');

function toast(msg) {
  const el = document.getElementById('toast');
  el.textContent = msg;
  el.hidden = false;
  setTimeout(() => (el.hidden = true), 3500);
}

async function api(url, opts = {}) {
  const res = await fetch(url, {
    headers: { 'Content-Type': 'application/json' },
    ...opts,
  });
  const data = await res.json();
  if (!res.ok) throw new Error(data.error || `HTTP ${res.status}`);
  return data;
}

function pillClass(status) {
  if (['PASS', 'Deployed', 'Approved'].includes(status)) return 'ok';
  if (['FAIL', 'Rejected', 'BLOCKED', 'Failed'].includes(status)) return 'bad';
  return 'warn';
}

async function loadOverview() {
  const data = await api('/api/overview');
  const pauseBtn = document.getElementById('pause-btn');
  pauseBtn.textContent = data.settings.scheduledWorkflowsPaused ? 'Resume Schedules' : 'Pause Schedules';
  pauseBtn.dataset.paused = String(Boolean(data.settings.scheduledWorkflowsPaused));

  const pending = data.opportunities.filter((o) => ['Evaluated', 'Ready for approval'].includes(o.status)).length;
  const kpis = [
    ['Sites in Monorepo', data.sites.length],
    ['QA Passed', data.sites.filter((s) => s.qaStatus === 'PASS').length],
    ['Opportunities Tracked', data.opportunities.length],
    ['Pending Approvals', pending],
    ['Workflow Runs', data.usage.workflowExecutions],
    ['Spend (Budget $0)', `$${Number(data.usage.estimatedCostUsd || 0).toFixed(2)}`],
  ];
  document.getElementById('kpis').innerHTML = kpis
    .map(([lbl, val]) => `<div class="kpi"><div class="val">${esc(val)}</div><div class="lbl">${esc(lbl)}</div></div>`)
    .join('');

  document.getElementById('sites-body').innerHTML = data.sites
    .map(
      (s) => `<tr>
        <td><strong>${esc(s.slug)}</strong><div class="muted">${esc(s.liveUrl || s.expectedUrl + ' (pending)')}</div></td>
        <td><span class="pill ${s.hasBuild ? 'ok' : 'warn'}">${s.hasBuild ? 'BUILT' : 'MISSING'}</span></td>
        <td><span class="pill ${pillClass(s.qaStatus)}">${esc(s.qaStatus)}</span>${s.qaWarnings ? ` <span class="muted">(${s.qaWarnings} warn)</span>` : ''}</td>
        <td><span class="pill ${pillClass(s.deploymentStatus)}">${esc(s.deploymentStatus)}</span></td>
        <td>
          <button class="btn secondary" data-qa="${esc(s.slug)}">Run QA</button>
          <button class="btn secondary" data-deploy="${esc(s.slug)}">Check Deploy</button>
        </td>
      </tr>`,
    )
    .join('');

  document.getElementById('opp-summary').textContent = `${pending} awaiting review`;
  document.getElementById('opps-container').innerHTML =
    data.opportunities.length === 0
      ? '<p class="muted">No opportunities discovered yet. Click <strong>Run Research</strong> to execute TOOLVERSE DISCOVERER.</p>'
      : data.opportunities
          .map(
            (o) => `<div class="opp-card">
              <div class="opp-top">
                <div><strong>${esc(o.name)}</strong> <span class="muted">(${esc(o.category)})</span></div>
                <div><span class="pill ok">Score ${esc(o.score)}/100</span> <span class="pill ${pillClass(o.status)}">${esc(o.status)}</span></div>
              </div>
              <div class="muted">${esc(o.problem)}</div>
              <div class="opp-actions">
                <button class="btn primary" data-plan="${esc(o.id)}">Generate PRD</button>
                <button class="btn secondary" data-status="${esc(o.id)}" data-next="Approved">Approve</button>
                <button class="btn danger" data-status="${esc(o.id)}" data-next="Rejected">Reject</button>
                <button class="btn secondary" data-build="${esc(o.slug)}">Create Build Task</button>
              </div>
            </div>`,
          )
          .join('');

  const adaptersHtml = Object.entries(data.adapters)
    .map(([k, v]) => `<div><strong>${esc(k)}</strong>: <span class="pill ${v.available ? 'ok' : 'warn'}">${v.available ? 'AVAILABLE' : 'UNAVAILABLE'}</span> <span class="muted">${esc(v.description)}</span></div>`)
    .join('');
  document.getElementById('adapters-usage').innerHTML =
    adaptersHtml +
    `<hr style="border-color:var(--border);margin:0.75rem 0;">
     <div class="muted">Research runs: ${data.usage.researchRuns} · API requests: ${data.usage.externalApiRequests} · Build failures: ${data.usage.buildFailures} · Rate limits: ${data.usage.rateLimitFailures}</div>`;

  const reportsHtml = Object.entries(data.reports)
    .map(([group, files]) => `<div><strong>${esc(group)}</strong> (${files.length})${files.slice(0, 5).map((f) => `<button class="report-link" data-report="${esc(f)}">${esc(f)}</button>`).join('')}</div>`)
    .join('');
  document.getElementById('reports-list').innerHTML = reportsHtml || '<span class="muted">No reports yet.</span>';

  document.getElementById('audit-log').innerHTML = data.auditLogs
    .map((l) => `<div>[${esc(l.at)}] <strong>${esc(l.event)}</strong> (${esc(l.actor)}) ${esc(l.target || '')}</div>`)
    .join('') || '<div class="muted">No audit events recorded yet.</div>';

  bindDynamicHandlers();
}

function bindDynamicHandlers() {
  document.querySelectorAll('[data-qa]').forEach((b) =>
    b.addEventListener('click', async () => {
      try {
        const res = await api(`/api/actions/qa/${encodeURIComponent(b.dataset.qa)}`, { method: 'POST' });
        toast(`QA ${res.status}: ${res.slug}`);
        loadOverview();
      } catch (e) { toast(e.message); }
    }),
  );
  document.querySelectorAll('[data-deploy]').forEach((b) =>
    b.addEventListener('click', async () => {
      try {
        const res = await api(`/api/actions/deploy-check/${encodeURIComponent(b.dataset.deploy)}`, {
          method: 'POST',
          body: JSON.stringify({ approvedByHuman: false }),
        });
        toast(`${res.slug}: ${res.deploymentStatus}`);
        loadOverview();
      } catch (e) { toast(e.message); }
    }),
  );
  document.querySelectorAll('[data-plan]').forEach((b) =>
    b.addEventListener('click', async () => {
      try {
        const res = await api(`/api/actions/plan/${encodeURIComponent(b.dataset.plan)}`, { method: 'POST' });
        toast(`PRD created: ${res.slug}`);
        loadOverview();
      } catch (e) { toast(e.message); }
    }),
  );
  document.querySelectorAll('[data-status]').forEach((b) =>
    b.addEventListener('click', async () => {
      try {
        await api(`/api/opportunities/${encodeURIComponent(b.dataset.status)}/status`, {
          method: 'POST',
          body: JSON.stringify({ status: b.dataset.next, note: 'Updated via Control Center' }),
        });
        toast(`Status updated to ${b.dataset.next}`);
        loadOverview();
      } catch (e) { toast(e.message); }
    }),
  );
  document.querySelectorAll('[data-build]').forEach((b) =>
    b.addEventListener('click', async () => {
      try {
        const res = await api(`/api/actions/build-task/${encodeURIComponent(b.dataset.build)}`, {
          method: 'POST',
          body: JSON.stringify({ targetAgent: 'antigravity' }),
        });
        toast(res.message);
        loadOverview();
      } catch (e) { toast(e.message); }
    }),
  );
  document.querySelectorAll('[data-report]').forEach((b) =>
    b.addEventListener('click', async () => {
      const text = await fetch(`/api/report?path=${encodeURIComponent(b.dataset.report)}`).then((r) => r.text());
      document.getElementById('report-title').textContent = b.dataset.report;
      document.getElementById('report-content').textContent = text;
      document.getElementById('report-dialog').showModal();
    }),
  );
}

document.getElementById('refresh-btn').addEventListener('click', () => loadOverview().catch((e) => toast(e.message)));
document.getElementById('discover-btn').addEventListener('click', async () => {
  toast('Running TOOLVERSE DISCOVERER...');
  try {
    const res = await api('/api/actions/discover', { method: 'POST' });
    toast(`Research done: ${res.shortlistCount} shortlisted, ${res.duplicateCount} duplicates filtered.`);
    loadOverview();
  } catch (e) { toast(e.message); }
});
document.getElementById('optimize-btn').addEventListener('click', async () => {
  try {
    await api('/api/actions/optimize', { method: 'POST' });
    toast('Optimizer report generated.');
    loadOverview();
  } catch (e) { toast(e.message); }
});
document.getElementById('pause-btn').addEventListener('click', async (e) => {
  const paused = e.target.dataset.paused !== 'true';
  try {
    await api('/api/settings', { method: 'POST', body: JSON.stringify({ scheduledWorkflowsPaused: paused }) });
    toast(paused ? 'Scheduled workflows paused.' : 'Scheduled workflows resumed.');
    loadOverview();
  } catch (err) { toast(err.message); }
});
document.getElementById('close-dialog').addEventListener('click', () => document.getElementById('report-dialog').close());

loadOverview().catch((e) => toast(e.message));
