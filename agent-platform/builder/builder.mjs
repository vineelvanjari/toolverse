import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

import { REPO_ROOT, SPECIFICATIONS_DIR, assertValidSlug } from '../shared/paths.mjs';
import {
  appendAuditLog,
  loadOpportunities,
  recordUsage,
  updateOpportunityStatus,
} from '../shared/store.mjs';
import { ManualHandoffAdapter } from './manual-adapter.mjs';
import {
  AntigravityAdapter,
  CodexAdapter,
  GenericCliAdapter,
} from './cli-adapter.mjs';

export function selectAdapter(name = 'manual') {
  switch (name) {
    case 'manual':
      return new ManualHandoffAdapter();
    case 'cli':
      return new GenericCliAdapter();
    case 'antigravity':
      return new AntigravityAdapter();
    case 'codex':
      return new CodexAdapter();
    default:
      throw new Error(`Unknown builder adapter: ${name}`);
  }
}

export function getAdapterCapabilities() {
  return {
    manual: { available: true, description: 'Creates a ready-to-run TASK_PROMPT.md for Antigravity, Codex, or manual dev.' },
    antigravity: { available: false, description: 'No unattended CLI/API detected on PATH; use manual handoff.' },
    codex: { available: false, description: 'Codex CLI not detected on PATH; use manual handoff.' },
    cli: { available: Boolean(process.env.BUILDER_CLI_COMMAND), description: 'Opt-in generic CLI adapter (disabled by default).' },
  };
}

export async function createBuildTask(slugInput, { adapterName = 'manual', targetAgent = 'antigravity', requireApproved = true } = {}) {
  const slug = assertValidSlug(slugInput);
  const specPath = path.join(SPECIFICATIONS_DIR, `${slug}.md`);
  if (!fs.existsSync(specPath)) {
    throw new Error(`Specification missing: reports/specifications/${slug}.md. Run Product Planner first.`);
  }

  const opps = loadOpportunities();
  const opp = opps.find((o) => o.slug === slug);
  if (requireApproved && opp && opp.status !== 'Approved') {
    throw new Error(
      `Approval gate blocked: "${slug}" has status "${opp.status}". Explicit human approval ("Approved") is required before creating a development job.`,
    );
  }

  const adapter = selectAdapter(adapterName);
  if (!adapter.isAvailable()) {
    throw new Error(`Adapter "${adapterName}" is not available. Fall back to "manual".`);
  }

  const specSummary = fs.readFileSync(specPath, 'utf8').slice(0, 1200);
  const result = await adapter.submitTask({
    slug,
    repoPath: REPO_ROOT,
    specPath: path.relative(REPO_ROOT, specPath),
    targetAgent,
    specSummary,
  });

  if (opp) {
    updateOpportunityStatus(opp.id, 'In development', {
      actor: 'toolverse-builder',
      note: `Task package created (${result.taskPath}) via ${adapterName} adapter.`,
    });
  }
  recordUsage({ workflowExecutions: 1 });
  appendAuditLog({
    event: 'builder.task_created',
    actor: 'toolverse-builder',
    target: slug,
    details: { jobId: result.jobId, adapter: adapterName, targetAgent, taskPath: result.taskPath },
  });

  return result;
}

const isMain = process.argv[1] && pathToFileURL(path.resolve(process.argv[1])).href === import.meta.url;
if (isMain) {
  const slug = process.argv[2];
  const targetIdx = process.argv.indexOf('--target');
  const targetAgent = targetIdx >= 0 ? process.argv[targetIdx + 1] : 'antigravity';
  if (!slug) {
    console.error('Usage: node builder/builder.mjs <slug> [--target antigravity|codex|human]');
    process.exit(1);
  }
  createBuildTask(slug, { targetAgent })
    .then((res) => console.log(res.message))
    .catch((err) => {
      console.error('TOOLVERSE BUILDER blocked:', err.message);
      process.exit(1);
    });
}
