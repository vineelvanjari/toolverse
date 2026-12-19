import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

import {
  DEPLOYMENTS_REPORTS_DIR,
  PLATFORM_ROOT,
  QUALITY_REPORTS_DIR,
  REPORTS_DIR,
  SITES_DIR,
  SPECIFICATIONS_DIR,
  assertValidSlug,
  resolveInside,
} from '../shared/paths.mjs';
import {
  ALLOWED_STATUSES,
  loadConfig,
  loadOpportunities,
  loadSettings,
  loadUsage,
  readAuditLogs,
  saveSettings,
  updateOpportunityStatus,
} from '../shared/store.mjs';
import { runDiscoverer } from '../discoverer/discoverer.mjs';
import { generateSpecification } from '../product-planner/planner.mjs';
import { createBuildTask, getAdapterCapabilities } from '../builder/builder.mjs';
import { auditSiteBuild } from '../quality-guardian/guardian.mjs';
import { prepareDeployment } from '../launcher/launcher.mjs';
import { runOptimizer } from '../optimizer/optimizer.mjs';

const DASHBOARD_DIR = path.join(PLATFORM_ROOT, 'dashboard');
const rateHits = new Map();

function isRateLimited(ip, maxPerMinute) {
  const now = Date.now();
  const bucket = (rateHits.get(ip) || []).filter((t) => now - t < 60_000);
  bucket.push(now);
  rateHits.set(ip, bucket);
  return bucket.length > maxPerMinute;
}

function sendJson(res, code, data) {
  res.writeHead(code, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
    'X-Content-Type-Options': 'nosniff',
  });
  res.end(JSON.stringify(data));
}

function readJsonBody(req) {
  return new Promise((resolve, reject) => {
    let raw = '';
    req.on('data', (chunk) => {
      raw += chunk;
      if (raw.length > 1024 * 1024) {
        reject(new Error('Request body too large'));
        req.destroy();
      }
    });
    req.on('end', () => {
      if (!raw.trim()) return resolve({});
      try {
        resolve(JSON.parse(raw));
      } catch {
        reject(new Error('Invalid JSON body'));
      }
    });
    req.on('error', reject);
  });
}

function listSiteHealth() {
  if (!fs.existsSync(SITES_DIR)) return [];
  return fs
    .readdirSync(SITES_DIR, { withFileTypes: true })
    .filter((d) => d.isDirectory())
    .map((d) => {
      const slug = d.name;
      const qaPath = path.join(QUALITY_REPORTS_DIR, `${slug}.json`);
      const depPath = path.join(DEPLOYMENTS_REPORTS_DIR, `${slug}.json`);
      const hasBuild = fs.existsSync(path.join(SITES_DIR, slug, 'build', 'site', 'index.html'));
      const qa = fs.existsSync(qaPath) ? JSON.parse(fs.readFileSync(qaPath, 'utf8')) : null;
      const dep = fs.existsSync(depPath) ? JSON.parse(fs.readFileSync(depPath, 'utf8')) : null;
      return {
        slug,
        hasBuild,
        qaStatus: qa?.status || 'NOT_RUN',
        qaWarnings: qa?.warnings?.length || 0,
        deploymentStatus: dep?.deploymentStatus || 'PENDING',
        liveUrl: dep?.liveUrl || null,
        expectedUrl: dep?.expectedUrl || `https://${slug}.pages.dev`,
      };
    });
}

function listReports() {
  const groups = ['opportunities', 'specifications', 'quality', 'deployments', 'feedback'];
  const out = {};
  for (const g of groups) {
    const dir = path.join(REPORTS_DIR, g);
    if (!fs.existsSync(dir)) { out[g] = []; continue; }
    const entries = [];
    function walk(curr) {
      for (const e of fs.readdirSync(curr, { withFileTypes: true })) {
        const full = path.join(curr, e.name);
        if (e.isDirectory()) walk(full);
        else if (e.name.endsWith('.md')) entries.push(path.relative(REPORTS_DIR, full).replace(/\\/g, '/'));
      }
    }
    walk(dir);
    out[g] = entries.sort().reverse();
  }
  return out;
}

export function createFactoryServer() {
  const config = loadConfig();
  const controlToken = process.env.TOOLVERSE_CONTROL_TOKEN || '';

  return http.createServer(async (req, res) => {
    const ip = req.socket.remoteAddress || 'local';
    if (isRateLimited(ip, config.server.rateLimitPerMinute || 120)) {
      sendJson(res, 429, { error: 'Rate limit exceeded' });
      return;
    }

    const url = new URL(req.url || '/', `http://${req.headers.host || '127.0.0.1'}`);
    const pathname = url.pathname;

    // Require optional token on mutating endpoints when configured
    if (req.method === 'POST' && controlToken && req.headers['x-toolverse-token'] !== controlToken) {
      sendJson(res, 401, { error: 'Missing or invalid X-Toolverse-Token' });
      return;
    }

    try {
      // Static Control Center UI
      if (req.method === 'GET' && (pathname === '/' || pathname === '/styles.css' || pathname === '/app.js')) {
        const file = pathname === '/' ? 'index.html' : pathname.slice(1);
        const contentType = file.endsWith('.css')
          ? 'text/css; charset=utf-8'
          : file.endsWith('.js')
            ? 'application/javascript; charset=utf-8'
            : 'text/html; charset=utf-8';
        res.writeHead(200, { 'Content-Type': contentType, 'X-Content-Type-Options': 'nosniff' });
        fs.createReadStream(path.join(DASHBOARD_DIR, file)).pipe(res);
        return;
      }

      if (req.method === 'GET' && pathname === '/api/overview') {
        sendJson(res, 200, {
          brand: config.brand,
          budget: config.budget,
          settings: loadSettings(),
          usage: loadUsage(),
          adapters: getAdapterCapabilities(),
          allowedStatuses: ALLOWED_STATUSES,
          sites: listSiteHealth(),
          opportunities: loadOpportunities(),
          reports: listReports(),
          auditLogs: readAuditLogs(25),
        });
        return;
      }

      if (req.method === 'GET' && pathname === '/api/opportunities') {
        sendJson(res, 200, loadOpportunities());
        return;
      }

      if (req.method === 'GET' && pathname === '/api/report') {
        const rel = url.searchParams.get('path') || '';
        const target = resolveInside(REPORTS_DIR, rel);
        if (!target.endsWith('.md') || !fs.existsSync(target)) {
          sendJson(res, 404, { error: 'Report not found' });
          return;
        }
        res.writeHead(200, { 'Content-Type': 'text/plain; charset=utf-8', 'X-Content-Type-Options': 'nosniff' });
        fs.createReadStream(target).pipe(res);
        return;
      }

      if (req.method === 'POST' && pathname === '/api/settings') {
        const body = await readJsonBody(req);
        const updated = saveSettings({
          scheduledWorkflowsPaused: Boolean(body.scheduledWorkflowsPaused),
        });
        sendJson(res, 200, updated);
        return;
      }

      const statusMatch = pathname.match(/^\/api\/opportunities\/([^/]+)\/status$/);
      if (req.method === 'POST' && statusMatch) {
        const id = decodeURIComponent(statusMatch[1]);
        const body = await readJsonBody(req);
        const updated = updateOpportunityStatus(id, body.status, { actor: 'human-dashboard', note: body.note || '' });
        sendJson(res, 200, updated);
        return;
      }

      if (req.method === 'POST' && pathname === '/api/actions/discover') {
        const resData = await runDiscoverer();
        sendJson(res, 200, resData);
        return;
      }

      const planMatch = pathname.match(/^\/api\/actions\/plan\/([^/]+)$/);
      if (req.method === 'POST' && planMatch) {
        const spec = generateSpecification(decodeURIComponent(planMatch[1]));
        sendJson(res, 200, spec);
        return;
      }

      const buildMatch = pathname.match(/^\/api\/actions\/build-task\/([^/]+)$/);
      if (req.method === 'POST' && buildMatch) {
        const body = await readJsonBody(req);
        const task = await createBuildTask(decodeURIComponent(buildMatch[1]), {
          targetAgent: body.targetAgent || 'antigravity',
          requireApproved: true,
        });
        sendJson(res, 200, task);
        return;
      }

      const qaMatch = pathname.match(/^\/api\/actions\/qa\/([^/]+)$/);
      if (req.method === 'POST' && qaMatch) {
        const slug = assertValidSlug(decodeURIComponent(qaMatch[1]));
        const report = auditSiteBuild(slug, { writeReport: true });
        sendJson(res, 200, report);
        return;
      }

      const deployMatch = pathname.match(/^\/api\/actions\/deploy-check\/([^/]+)$/);
      if (req.method === 'POST' && deployMatch) {
        const body = await readJsonBody(req);
        const slug = assertValidSlug(decodeURIComponent(deployMatch[1]));
        const rec = prepareDeployment(slug, { approvedByHuman: Boolean(body.approvedByHuman) });
        sendJson(res, 200, rec);
        return;
      }

      if (req.method === 'POST' && pathname === '/api/actions/optimize') {
        const fb = runOptimizer();
        sendJson(res, 200, fb);
        return;
      }

      sendJson(res, 404, { error: 'Not found' });
    } catch (err) {
      sendJson(res, 400, { error: err.message });
    }
  });
}

const isMain = process.argv[1] && pathToFileURL(path.resolve(process.argv[1])).href === import.meta.url;
if (isMain) {
  const config = loadConfig();
  const host = process.env.TOOLVERSE_API_HOST || config.server.host || '127.0.0.1';
  const port = Number(process.env.TOOLVERSE_API_PORT || config.server.port || 4310);
  const server = createFactoryServer();
  server.listen(port, host, () => {
    console.log(`TOOLVERSE Control Center running at http://${host}:${port}`);
    console.log(`Specifications dir: ${SPECIFICATIONS_DIR}`);
  });
}
