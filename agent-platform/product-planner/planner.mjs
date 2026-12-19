import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

import { SPECIFICATIONS_DIR, assertValidSlug } from '../shared/paths.mjs';
import {
  appendAuditLog,
  loadOpportunities,
  recordUsage,
  updateOpportunityStatus,
} from '../shared/store.mjs';

export function decideArchitecturePlacement(opportunity) {
  const text = `${opportunity.name} ${opportunity.category} ${opportunity.problem}`.toLowerCase();
  if (/mcp|agent/.test(text)) {
    return {
      code: 'C',
      label: 'AI-agent service (MCP tool + optional REST API)',
      rationale: 'Primary consumer is an AI agent or automated workflow; Flutter UI is optional.',
    };
  }
  if (/backend|database|webhook|auth/.test(text)) {
    return {
      code: 'E',
      label: 'Separate backend service',
      rationale: 'Requires server-side state or external integrations that do not fit pure static hosting.',
    };
  }
  if (/shared|library|helper|formatter core/.test(text)) {
    return {
      code: 'D',
      label: 'Shared utility library',
      rationale: 'Reusable logic across multiple tools rather than a standalone website.',
    };
  }
  if (/improve|extend|enhance/.test(text)) {
    return {
      code: 'A',
      label: 'Existing website enhancement',
      rationale: 'Fits inside an existing TOOLVERSE site without fragmenting SEO or maintenance.',
    };
  }
  return {
    code: 'B',
    label: 'New independent website',
    rationale: 'Distinct search intent and standalone utility value matching the TOOLVERSE sites/ pattern.',
  };
}

export function generateSpecification(opportunityIdOrSlug, { dryRun = false } = {}) {
  const opportunities = loadOpportunities();
  const opp = opportunities.find(
    (o) => o.id === opportunityIdOrSlug || o.slug === opportunityIdOrSlug,
  );
  if (!opp) {
    throw new Error(`Opportunity not found in state: ${opportunityIdOrSlug}`);
  }

  const slug = assertValidSlug(opp.slug);
  const placement = decideArchitecturePlacement(opp);
  const spec = {
    schemaVersion: '1.0',
    generatedAt: new Date().toISOString(),
    opportunityId: opp.id,
    slug,
    name: opp.name,
    score: opp.score,
    placement,
    problemStatement: opp.problem,
    targetAudience: opp.targetAudience,
    features: opp.proposedFeatures || [],
    userStories: [
      `As a user, I can open ${opp.name} with zero login and immediately accomplish the core task.`,
      'As a privacy-conscious user, my inputs are processed locally without server uploads.',
      'As a mobile user on a 320px+ screen, I can use every control comfortably in light or dark mode.',
      'As an AI agent or power user, I can copy/export clean structured output.',
    ],
    uiUxRequirements: [
      'Follow TOOLVERSE neutral design system with a distinct accessible accent color.',
      'Support light mode, dark mode, keyboard navigation, and 320px–4K responsive layout.',
      'Clear inline validation errors, Copy button, and Reset button.',
    ],
    technicalArchitecture: opp.suggestedTech,
    databaseRequirements: 'None required for v1 (local-first client processing).',
    apiSpecifications: placement.code === 'C'
      ? 'Define OpenAPI 3.1 contract + deterministic JSON response schema.'
      : 'Not required for static client-side tool.',
    mcpIntegration: opp.agentIntegration,
    securityRequirements: [
      'Zero hardcoded secrets or API keys.',
      'Validate and bound all inputs safely; avoid eval/unsafe HTML injection.',
      'Include Cloudflare Pages security headers (_headers).',
    ],
    seoPlan: [
      'Unique <title>, meta description, canonical URL, and Open Graph metadata.',
      'Semantic HTML5 landing page with how-to guide, examples, and FAQ.',
      'Valid JSON-LD (WebSite, WebPage, SoftwareApplication, BreadcrumbList) without fake ratings.',
      'Generate sitemap.xml, robots.txt, and custom 404.html.',
    ],
    testingPlan: [
      'Unit tests covering normal cases, empty input, boundary cases, and malformed input.',
      'Static analysis (zero warnings) and formatting check.',
      'SEO audit verifying tags, canonical URLs, JSON-LD, and internal links.',
    ],
    deploymentPlan: {
      provider: placement.code === 'B' ? 'cloudflare-pages' : 'review-required',
      rootDirectory: placement.code === 'B' ? `sites/${slug}` : `agent-platform/${slug}`,
      outputDirectory: placement.code === 'B' ? 'build/site' : 'dist',
      requiresHumanApproval: true,
    },
    estimatedComplexity: opp.complexity || 'Medium',
    acceptanceCriteria: [
      'Core feature works end-to-end without network calls or paid APIs.',
      'Automated unit tests and static analysis pass with zero critical issues.',
      'Quality Guardian report returns PASS with zero secret findings.',
      'Human explicitly approves deployment before any live release.',
    ],
  };

  if (!dryRun) {
    fs.mkdirSync(SPECIFICATIONS_DIR, { recursive: true });
    const jsonPath = path.join(SPECIFICATIONS_DIR, `${slug}.json`);
    const mdPath = path.join(SPECIFICATIONS_DIR, `${slug}.md`);
    fs.writeFileSync(jsonPath, JSON.stringify(spec, null, 2) + '\n', 'utf8');
    fs.writeFileSync(mdPath, renderSpecMarkdown(spec), 'utf8');

    updateOpportunityStatus(opp.id, 'Ready for approval', {
      actor: 'toolverse-product-planner',
      note: `PRD written to reports/specifications/${slug}.md`,
    });
    recordUsage({ workflowExecutions: 1 });
    appendAuditLog({
      event: 'planner.spec_created',
      actor: 'toolverse-product-planner',
      target: slug,
      details: { placement: placement.code, mdPath: `reports/specifications/${slug}.md` },
    });
  }

  return spec;
}

function renderSpecMarkdown(spec) {
  return [
    `# Product Requirements Document — ${spec.name}`,
    '',
    `- **Opportunity ID:** \`${spec.opportunityId}\``,
    `- **Slug:** \`${spec.slug}\``,
    `- **Opportunity Score:** ${spec.score}/100`,
    `- **Architecture Placement:** **${spec.placement.code} — ${spec.placement.label}**`,
    `- **Rationale:** ${spec.placement.rationale}`,
    `- **Generated:** ${spec.generatedAt}`,
    `- **Estimated Complexity:** ${spec.estimatedComplexity}`,
    '',
    '## Problem Statement',
    spec.problemStatement,
    '',
    '## Target Audience',
    spec.targetAudience,
    '',
    '## Proposed Features',
    ...spec.features.map((f) => `- ${f}`),
    '',
    '## User Stories',
    ...spec.userStories.map((s) => `- ${s}`),
    '',
    '## UI/UX Requirements',
    ...spec.uiUxRequirements.map((r) => `- ${r}`),
    '',
    '## Technical Architecture & Integrations',
    `- **Primary Stack:** ${spec.technicalArchitecture}`,
    `- **Database:** ${spec.databaseRequirements}`,
    `- **API:** ${spec.apiSpecifications}`,
    `- **MCP / Agent Integration:** ${spec.mcpIntegration}`,
    '',
    '## Security Requirements',
    ...spec.securityRequirements.map((r) => `- ${r}`),
    '',
    '## SEO Plan',
    ...spec.seoPlan.map((r) => `- ${r}`),
    '',
    '## Testing Plan',
    ...spec.testingPlan.map((r) => `- ${r}`),
    '',
    '## Deployment Plan',
    `- **Provider:** ${spec.deploymentPlan.provider}`,
    `- **Root Directory:** \`${spec.deploymentPlan.rootDirectory}\``,
    `- **Output Directory:** \`${spec.deploymentPlan.outputDirectory}\``,
    `- **Human Approval Required:** Yes`,
    '',
    '## Acceptance Criteria',
    ...spec.acceptanceCriteria.map((c) => `- [ ] ${c}`),
    '',
  ].join('\n');
}

const isMain = process.argv[1] && pathToFileURL(path.resolve(process.argv[1])).href === import.meta.url;
if (isMain) {
  const id = process.argv[2];
  if (!id) {
    console.error('Usage: node product-planner/planner.mjs <opportunity-id-or-slug>');
    process.exit(1);
  }
  try {
    const spec = generateSpecification(id);
    console.log(`PRD generated: reports/specifications/${spec.slug}.md (placement ${spec.placement.code})`);
  } catch (err) {
    console.error('TOOLVERSE PRODUCT PLANNER failed:', err.message);
    process.exit(1);
  }
}
