import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

import {
  DEPLOYMENTS_REPORTS_DIR,
  FEEDBACK_REPORTS_DIR,
  QUALITY_REPORTS_DIR,
  SITES_DIR,
} from '../shared/paths.mjs';
import { appendAuditLog, loadOpportunities, loadUsage, recordUsage } from '../shared/store.mjs';

export function runOptimizer() {
  const today = new Date().toISOString().slice(0, 10);
  const usage = loadUsage();
  const opportunities = loadOpportunities();
  const sites = fs.existsSync(SITES_DIR)
    ? fs.readdirSync(SITES_DIR, { withFileTypes: true }).filter((d) => d.isDirectory()).map((d) => d.name)
    : [];

  const analyticsConnections = {
    googleSearchConsole: Boolean(process.env.GSC_SITE_URL),
    googleAnalytics4: Boolean(process.env.GA4_PROPERTY_ID),
    cloudflareAnalytics: Boolean(process.env.CLOUDFLARE_API_TOKEN && process.env.CLOUDFLARE_ACCOUNT_ID),
    githubIssues: Boolean(process.env.GITHUB_TOKEN && process.env.GITHUB_REPOSITORY),
  };

  const siteSummaries = sites.map((slug) => {
    const qaPath = path.join(QUALITY_REPORTS_DIR, `${slug}.json`);
    const depPath = path.join(DEPLOYMENTS_REPORTS_DIR, `${slug}.json`);
    const qa = fs.existsSync(qaPath) ? JSON.parse(fs.readFileSync(qaPath, 'utf8')) : null;
    const dep = fs.existsSync(depPath) ? JSON.parse(fs.readFileSync(depPath, 'utf8')) : null;
    const suggestions = [];
    if (!qa) suggestions.push('Run Quality Guardian audit.');
    else if (qa.warnings?.length) suggestions.push(...qa.warnings);
    if (!dep || !dep.liveUrl) suggestions.push('Complete first Cloudflare Pages deployment to start collecting real traffic.');
    return {
      slug,
      qaStatus: qa?.status || 'NOT_RUN',
      deploymentStatus: dep?.deploymentStatus || 'PENDING',
      liveUrl: dep?.liveUrl || null,
      suggestions,
    };
  });

  const feedback = {
    generatedAt: new Date().toISOString(),
    date: today,
    analyticsDataAvailable: Object.values(analyticsConnections).some(Boolean),
    analyticsConnections,
    note: Object.values(analyticsConnections).some(Boolean)
      ? 'External analytics tokens detected; wire API fetchers in optimizer extensions.'
      : 'No external analytics credentials configured yet. No visitor/traffic/revenue metrics were fabricated.',
    resourceUsage: usage,
    trackedOpportunitiesCount: opportunities.length,
    rejectedCount: opportunities.filter((o) => o.status === 'Rejected').length,
    deployedCount: opportunities.filter((o) => o.status === 'Deployed').length,
    siteSummaries,
    nextResearchFocus: [
      'Prioritize local-first developer utilities and MCP-compatible data transformers that can reuse static hosting.',
      'Before creating a new site, inspect existing sites/ to identify high-value feature additions (e.g., chained discounts for Percentage Calculator, JSON-to-CSV tab for JSON Formatter).',
    ],
  };

  fs.mkdirSync(FEEDBACK_REPORTS_DIR, { recursive: true });
  fs.writeFileSync(path.join(FEEDBACK_REPORTS_DIR, `${today}.json`), JSON.stringify(feedback, null, 2) + '\n', 'utf8');
  const md = [
    `# TOOLVERSE Optimizer Feedback Report — ${today}`,
    '',
    `- **Generated:** ${feedback.generatedAt}`,
    `- **External analytics connected:** ${feedback.analyticsDataAvailable ? 'Yes' : 'No (zero fabricated metrics)'}`,
    `- **Workflow executions recorded:** ${usage.workflowExecutions}`,
    `- **Build failures recorded:** ${usage.buildFailures}`,
    `- **Estimated spend (USD):** $${usage.estimatedCostUsd.toFixed(2)}`,
    '',
    '## Analytics Integration Status',
    ...Object.entries(analyticsConnections).map(([k, v]) => `- ${k}: ${v ? 'Configured' : 'Not configured'}`),
    '',
    '## Site Health & Deployment Status',
    ...siteSummaries.map((s) => `- **${s.slug}** — QA: \`${s.qaStatus}\`, Deploy: \`${s.deploymentStatus}\`${s.suggestions.length ? ` | Action: ${s.suggestions.join(' ')}` : ''}`),
    '',
    '## Recommendations Sent Back to Discoverer',
    ...feedback.nextResearchFocus.map((r) => `- ${r}`),
    '',
  ].join('\n');
  fs.writeFileSync(path.join(FEEDBACK_REPORTS_DIR, `${today}.md`), md, 'utf8');

  recordUsage({ workflowExecutions: 1 });
  appendAuditLog({ event: 'optimizer.feedback_generated', actor: 'toolverse-optimizer', details: { date: today, sites: sites.length } });
  return feedback;
}

const isMain = process.argv[1] && pathToFileURL(path.resolve(process.argv[1])).href === import.meta.url;
if (isMain) {
  const fb = runOptimizer();
  console.log(`TOOLVERSE OPTIMIZER report saved: reports/feedback/${fb.date}.md`);
}
