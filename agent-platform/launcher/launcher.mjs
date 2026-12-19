import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

import {
  DEPLOYMENTS_REPORTS_DIR,
  QUALITY_REPORTS_DIR,
  REPO_ROOT,
  SITES_DIR,
  assertValidSlug,
} from '../shared/paths.mjs';
import { appendAuditLog, loadConfig, recordUsage } from '../shared/store.mjs';

const MANIFEST_PATH = path.join(REPO_ROOT, 'infrastructure', 'cloudflare', 'sites-manifest.json');

export function prepareDeployment(slugInput, { approvedByHuman = false } = {}) {
  const slug = assertValidSlug(slugInput);
  const config = loadConfig();
  const siteDir = path.join(SITES_DIR, slug);
  const buildDir = path.join(siteDir, 'build', 'site');
  const qaPath = path.join(QUALITY_REPORTS_DIR, `${slug}.json`);
  const blockers = [];

  if (!fs.existsSync(siteDir)) blockers.push(`Site folder missing: sites/${slug}`);
  if (!fs.existsSync(buildDir)) blockers.push(`Build output missing: sites/${slug}/build/site`);

  if (!fs.existsSync(qaPath)) {
    blockers.push(`Quality Guardian report missing: reports/quality/${slug}.json. Run npm run qa -- ${slug} first.`);
  } else {
    const qa = JSON.parse(fs.readFileSync(qaPath, 'utf8'));
    if (qa.status !== 'PASS' || !qa.deploymentAllowed) {
      blockers.push(`Quality Guardian blocked deployment: ${qa.criticalFailures.join('; ')}`);
    }
  }

  if (config.approvals.requireHumanApprovalForDeployment && !approvedByHuman) {
    blockers.push('Human deployment approval required. Pass --approved-by-human only after explicit review.');
  }

  let cfEntry = null;
  if (fs.existsSync(MANIFEST_PATH)) {
    const manifest = JSON.parse(fs.readFileSync(MANIFEST_PATH, 'utf8'));
    cfEntry = (manifest.sites || []).find((s) => s.slug === slug) || null;
  }

  const credentialsPresent = Boolean(process.env.CLOUDFLARE_API_TOKEN && process.env.CLOUDFLARE_ACCOUNT_ID);
  const record = {
    generatedAt: new Date().toISOString(),
    slug,
    readyForDeployment: blockers.length === 0,
    deploymentStatus: blockers.length > 0
      ? 'BLOCKED'
      : credentialsPresent
        ? 'READY_TO_DEPLOY_WITH_CREDENTIALS'
        : 'READY_PENDING_MANUAL_CLOUDFLARE_DEPLOY',
    liveUrl: null, // Never fabricated before verified deployment.
    expectedUrl: cfEntry?.expectedUrl || `https://${slug}.pages.dev`,
    cloudflareConfig: cfEntry || {
      projectName: slug,
      rootDirectory: `sites/${slug}`,
      buildCommand: 'bash scripts/build_web.sh',
      buildOutputDirectory: 'build/site',
      watchPaths: [`sites/${slug}/**`],
    },
    cloudflareCredentialsConfigured: credentialsPresent,
    blockers,
    nextStep: blockers.length > 0
      ? 'Resolve blockers and re-run Quality Guardian.'
      : credentialsPresent
        ? 'Run Wrangler or trigger Cloudflare Pages deploy from GitHub main branch, then verify live HTTP 200.'
        : 'Connect the GitHub repository in Cloudflare Dashboard using the config above (zero cost).',
  };

  fs.mkdirSync(DEPLOYMENTS_REPORTS_DIR, { recursive: true });
  fs.writeFileSync(path.join(DEPLOYMENTS_REPORTS_DIR, `${slug}.json`), JSON.stringify(record, null, 2) + '\n', 'utf8');
  const md = [
    `# Deployment Record — ${slug}`,
    '',
    `- **Status:** \`${record.deploymentStatus}\``,
    `- **Live URL:** ${record.liveUrl || 'Pending (not yet deployed)'}`,
    `- **Expected Subdomain:** ${record.expectedUrl} (check availability)`,
    `- **Cloudflare Credentials Configured:** ${credentialsPresent ? 'Yes' : 'No (manual dashboard setup required)'}`,
    `- **Updated:** ${record.generatedAt}`,
    '',
    ...(blockers.length ? ['## Blockers', ...blockers.map((b) => `- ${b}`), ''] : []),
    '## Cloudflare Pages Configuration',
    `- Project name: \`${record.cloudflareConfig.projectName}\``,
    `- Root directory: \`${record.cloudflareConfig.rootDirectory}\``,
    `- Build command: \`${record.cloudflareConfig.buildCommand}\``,
    `- Output directory: \`${record.cloudflareConfig.buildOutputDirectory}\``,
    '',
    `## Next Step`,
    record.nextStep,
    '',
  ].join('\n');
  fs.writeFileSync(path.join(DEPLOYMENTS_REPORTS_DIR, `${slug}.md`), md, 'utf8');

  recordUsage({ workflowExecutions: 1 });
  appendAuditLog({
    event: 'launcher.deployment_checked',
    actor: 'toolverse-launcher',
    target: slug,
    details: { status: record.deploymentStatus, blockers: blockers.length },
  });

  return record;
}

const isMain = process.argv[1] && pathToFileURL(path.resolve(process.argv[1])).href === import.meta.url;
if (isMain) {
  const args = process.argv.slice(2);
  const slug = args.find((a) => !a.startsWith('--'));
  const approvedByHuman = args.includes('--approved-by-human');
  if (!slug) {
    console.error('Usage: node launcher/launcher.mjs <site-slug> [--approved-by-human]');
    process.exit(1);
  }
  const rec = prepareDeployment(slug, { approvedByHuman });
  console.log(`[${rec.deploymentStatus}] ${slug} — ${rec.nextStep}`);
  process.exit(rec.readyForDeployment ? 0 : 1);
}
