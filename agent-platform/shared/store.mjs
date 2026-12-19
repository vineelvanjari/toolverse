import fs from 'node:fs';
import path from 'node:path';
import { CONFIG_PATH, STATE_DIR } from './paths.mjs';

export const ALLOWED_STATUSES = [
  'Discovered',
  'Researching',
  'Evaluated',
  'Ready for approval',
  'Approved',
  'Rejected',
  'In development',
  'Testing',
  'Ready for deployment',
  'Deployed',
  'Failed',
];

const OPPORTUNITIES_FILE = path.join(STATE_DIR, 'opportunities.json');
const USAGE_FILE = path.join(STATE_DIR, 'usage.json');
const SETTINGS_FILE = path.join(STATE_DIR, 'settings.json');
const AUDIT_LOG_FILE = path.join(STATE_DIR, 'audit.log.jsonl');

function ensureStateDir() {
  fs.mkdirSync(STATE_DIR, { recursive: true });
}

function writeJsonAtomic(filePath, data) {
  ensureStateDir();
  const tmp = `${filePath}.${process.pid}.${Date.now()}.tmp`;
  fs.writeFileSync(tmp, JSON.stringify(data, null, 2) + '\n', 'utf8');
  fs.renameSync(tmp, filePath);
}

function readJsonOrDefault(filePath, fallback) {
  if (!fs.existsSync(filePath)) return fallback;
  try {
    return JSON.parse(fs.readFileSync(filePath, 'utf8'));
  } catch {
    return fallback;
  }
}

export function loadConfig() {
  return JSON.parse(fs.readFileSync(CONFIG_PATH, 'utf8'));
}

export function loadOpportunities() {
  return readJsonOrDefault(OPPORTUNITIES_FILE, []);
}

export function saveOpportunities(list) {
  writeJsonAtomic(OPPORTUNITIES_FILE, list);
}

export function upsertOpportunity(opportunity) {
  const list = loadOpportunities();
  const idx = list.findIndex((o) => o.id === opportunity.id || o.slug === opportunity.slug);
  const now = new Date().toISOString();
  if (idx >= 0) {
    list[idx] = { ...list[idx], ...opportunity, updatedAt: now };
  } else {
    list.push({ ...opportunity, createdAt: now, updatedAt: now });
  }
  saveOpportunities(list);
  return idx >= 0 ? list[idx] : list[list.length - 1];
}

export function updateOpportunityStatus(idOrSlug, status, { actor = 'human', note = '' } = {}) {
  if (!ALLOWED_STATUSES.includes(status)) {
    throw new Error(`Invalid status "${status}". Allowed: ${ALLOWED_STATUSES.join(', ')}`);
  }
  const list = loadOpportunities();
  const item = list.find((o) => o.id === idOrSlug || o.slug === idOrSlug);
  if (!item) {
    throw new Error(`Opportunity not found: ${idOrSlug}`);
  }
  const previousStatus = item.status;
  item.status = status;
  item.updatedAt = new Date().toISOString();
  item.history = Array.isArray(item.history) ? item.history : [];
  item.history.push({ at: item.updatedAt, actor, from: previousStatus, to: status, note });
  saveOpportunities(list);
  appendAuditLog({
    event: 'opportunity.status_changed',
    actor,
    target: item.slug || item.id,
    details: { from: previousStatus, to: status, note },
  });
  return item;
}

export function loadUsage() {
  return readJsonOrDefault(USAGE_FILE, {
    workflowExecutions: 0,
    researchRuns: 0,
    externalApiRequests: 0,
    buildRuns: 0,
    buildFailures: 0,
    rateLimitFailures: 0,
    estimatedCostUsd: 0,
    lastUpdatedAt: null,
  });
}

export function recordUsage(delta) {
  const current = loadUsage();
  const next = {
    workflowExecutions: current.workflowExecutions + (delta.workflowExecutions || 0),
    researchRuns: current.researchRuns + (delta.researchRuns || 0),
    externalApiRequests: current.externalApiRequests + (delta.externalApiRequests || 0),
    buildRuns: current.buildRuns + (delta.buildRuns || 0),
    buildFailures: current.buildFailures + (delta.buildFailures || 0),
    rateLimitFailures: current.rateLimitFailures + (delta.rateLimitFailures || 0),
    estimatedCostUsd: Number((current.estimatedCostUsd + (delta.estimatedCostUsd || 0)).toFixed(4)),
    lastUpdatedAt: new Date().toISOString(),
  };
  writeJsonAtomic(USAGE_FILE, next);
  return next;
}

export function loadSettings() {
  return readJsonOrDefault(SETTINGS_FILE, {
    scheduledWorkflowsPaused: false,
    updatedAt: null,
  });
}

export function saveSettings(patch) {
  const current = loadSettings();
  const next = { ...current, ...patch, updatedAt: new Date().toISOString() };
  writeJsonAtomic(SETTINGS_FILE, next);
  appendAuditLog({ event: 'settings.updated', actor: 'human', details: patch });
  return next;
}

export function appendAuditLog(entry) {
  ensureStateDir();
  const line = JSON.stringify({ at: new Date().toISOString(), ...entry });
  fs.appendFileSync(AUDIT_LOG_FILE, line + '\n', 'utf8');
}

export function readAuditLogs(limit = 50) {
  if (!fs.existsSync(AUDIT_LOG_FILE)) return [];
  const lines = fs
    .readFileSync(AUDIT_LOG_FILE, 'utf8')
    .trim()
    .split('\n')
    .filter(Boolean);
  return lines
    .slice(-limit)
    .reverse()
    .map((line) => {
      try {
        return JSON.parse(line);
      } catch {
        return { raw: line };
      }
    });
}
