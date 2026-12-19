import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { pathToFileURL } from 'node:url';

import { OPPORTUNITIES_REPORTS_DIR, SITES_DIR } from '../shared/paths.mjs';
import { jaccardSimilarity, scoreOpportunity } from '../shared/scoring.mjs';
import {
  detectPromptInjection,
  sanitizeUntrustedText,
} from '../shared/security.mjs';
import {
  appendAuditLog,
  loadConfig,
  loadOpportunities,
  recordUsage,
  upsertOpportunity,
} from '../shared/store.mjs';

function slugify(input) {
  return String(input || 'idea')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .slice(0, 48) || 'opportunity';
}

function getExistingSiteCatalog() {
  if (!fs.existsSync(SITES_DIR)) return [];
  return fs
    .readdirSync(SITES_DIR, { withFileTypes: true })
    .filter((d) => d.isDirectory())
    .map((d) => {
      const readmePath = path.join(SITES_DIR, d.name, 'README.md');
      const description = fs.existsSync(readmePath)
        ? fs.readFileSync(readmePath, 'utf8').slice(0, 600)
        : '';
      return { slug: d.name, text: `${d.name.replace(/-/g, ' ')} ${description}` };
    });
}

async function fetchJsonWithTimeout(url, timeoutMs, headers = {}) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const res = await fetch(url, {
      headers: {
        'User-Agent': 'TOOLVERSE-Discoverer/1.0 (public-research; +https://github.com/toolverse)',
        Accept: 'application/json',
        ...headers,
      },
      signal: controller.signal,
    });
    if (res.status === 429) {
      recordUsage({ rateLimitFailures: 1, externalApiRequests: 1 });
      throw new Error(`Rate limited (HTTP 429) from ${url}`);
    }
    recordUsage({ externalApiRequests: 1 });
    if (!res.ok) throw new Error(`HTTP ${res.status} from ${url}`);
    return await res.json();
  } finally {
    clearTimeout(timer);
  }
}

async function fetchHackerNews(config) {
  const hn = config.research.sources.hackerNews;
  if (!hn?.enabled) return { items: [], warnings: ['Hacker News source disabled.'] };
  const items = [];
  const warnings = [];
  for (const q of hn.queries.slice(0, 3)) {
    const url = `${hn.endpoint}?query=${encodeURIComponent(q)}&tags=story&hitsPerPage=${Math.min(5, config.research.maxItemsPerSource)}`;
    try {
      const data = await fetchJsonWithTimeout(url, config.research.requestTimeoutMs);
      for (const hit of data.hits || []) {
        const title = sanitizeUntrustedText(hit.title || '', 180);
        if (!title) continue;
        const points = Number(hit.points || 0);
        const comments = Number(hit.num_comments || 0);
        const injection = detectPromptInjection(`${hit.title || ''} ${hit.story_text || ''}`);
        items.push({
          source: 'Hacker News',
          query: q,
          title,
          summary: sanitizeUntrustedText(hit.story_text || `Discussion on Hacker News (${points} pts, ${comments} comments).`, 320),
          url: hit.url || `https://news.ycombinator.com/item?id=${hit.objectID}`,
          signalScore: Math.min(1, (points + comments * 1.5) / 150),
          verifiedFacts: [`Published on Hacker News with ${points} points and ${comments} comments.`],
          injectionFlagged: injection.flagged,
        });
      }
    } catch (err) {
      warnings.push(`Hacker News query "${q}" failed: ${err.message}`);
    }
  }
  return { items, warnings };
}

async function fetchGitHubRepos(config) {
  const gh = config.research.sources.githubIssues;
  if (!gh?.enabled) return { items: [], warnings: ['GitHub source disabled.'] };
  const items = [];
  const warnings = [];
  const headers = process.env.GITHUB_TOKEN
    ? { Authorization: `Bearer ${process.env.GITHUB_TOKEN}` }
    : {};
  for (const q of gh.queries.slice(0, 2)) {
    const url = `${gh.endpoint}?q=${encodeURIComponent(q)}&sort=updated&per_page=5`;
    try {
      const data = await fetchJsonWithTimeout(url, config.research.requestTimeoutMs, headers);
      for (const repo of data.items || []) {
        const title = sanitizeUntrustedText(repo.name || '', 120);
        const desc = sanitizeUntrustedText(repo.description || '', 300);
        const stars = Number(repo.stargazers_count || 0);
        const injection = detectPromptInjection(`${repo.name || ''} ${repo.description || ''}`);
        items.push({
          source: 'GitHub Public Search',
          query: q,
          title: `${title} — ${desc || 'Public developer utility'}`,
          summary: desc || 'Open-source repository surfaced by GitHub Search API.',
          url: repo.html_url,
          signalScore: Math.min(1, Math.log10(stars + 10) / 4),
          verifiedFacts: [`Public GitHub repo with ${stars} stars and ${repo.open_issues_count || 0} open issues.`],
          injectionFlagged: injection.flagged,
        });
      }
    } catch (err) {
      warnings.push(`GitHub query "${q}" failed: ${err.message}`);
    }
  }
  return { items, warnings };
}

function classifyOpportunity(raw) {
  const text = `${raw.title} ${raw.summary}`.toLowerCase();
  if (/mcp|agent|llm|ai-agent/.test(text)) {
    return { category: 'AI-agent / MCP tool', tech: 'Node.js / TypeScript MCP + REST API', hosting: 'Free tier / local stdio', agentCompat: 0.95 };
  }
  if (/csv|json|xml|yaml|convert|format|diff|regex|base64|sql/.test(text)) {
    return { category: 'Developer / data utility', tech: 'Flutter Web + Semantic HTML SEO shell', hosting: 'Cloudflare Pages (free)', agentCompat: 0.85 };
  }
  if (/calc|tax|gst|loan|emi|unit|percent|date|age/.test(text)) {
    return { category: 'Calculator / everyday utility', tech: 'Flutter Web + Semantic HTML SEO shell', hosting: 'Cloudflare Pages (free)', agentCompat: 0.7 };
  }
  if (/pdf|image|file|compress|resize/.test(text)) {
    return { category: 'File / media utility', tech: 'Client-side Web / WASM or Flutter Web', hosting: 'Cloudflare Pages (free)', agentCompat: 0.55 };
  }
  return { category: 'Productivity / web utility', tech: 'Flutter Web + Semantic HTML SEO shell', hosting: 'Cloudflare Pages (free)', agentCompat: 0.65 };
}

function buildCriteria(raw, classification) {
  return {
    problemSeverity: raw.criteria?.problemSeverity ?? 0.68,
    demandEvidence: raw.criteria?.demandEvidence ?? Math.max(0.35, raw.signalScore ?? 0.5),
    competitionGap: raw.criteria?.competitionGap ?? 0.6,
    differentiation: raw.criteria?.differentiation ?? 0.7,
    lowComplexity: raw.criteria?.lowComplexity ?? 0.72,
    freeHostingFit: raw.criteria?.freeHostingFit ?? (classification.hosting.includes('Cloudflare') || classification.hosting.includes('stdio') ? 0.95 : 0.6),
    lowMaintenance: raw.criteria?.lowMaintenance ?? 0.8,
    seoPotential: raw.criteria?.seoPotential ?? 0.7,
    agentCompatibility: raw.criteria?.agentCompatibility ?? classification.agentCompat,
    monetization: raw.criteria?.monetization ?? 0.55,
  };
}

export function detectDuplicates(candidateTitle, candidateSummary, existingSites, previousOpportunities) {
  const combined = `${candidateTitle} ${candidateSummary}`;
  for (const site of existingSites) {
    const sim = jaccardSimilarity(combined, site.text);
    if (sim >= 0.35 || candidateTitle.toLowerCase().includes(site.slug.replace(/-/g, ' '))) {
      return {
        isDuplicate: true,
        duplicateType: 'existing-site',
        match: site.slug,
        similarity: Number(sim.toFixed(2)),
        suggestion: `Recommend improving existing site "sites/${site.slug}" instead of creating a duplicate.`,
      };
    }
  }
  for (const prev of previousOpportunities) {
    const sim = jaccardSimilarity(combined, `${prev.name} ${prev.problem}`);
    if (sim >= 0.55) {
      return {
        isDuplicate: true,
        duplicateType: prev.status === 'Rejected' ? 'previously-rejected' : 'previously-evaluated',
        match: prev.slug || prev.id,
        similarity: Number(sim.toFixed(2)),
        suggestion: `Already tracked (${prev.status}) as "${prev.name}".`,
      };
    }
  }
  return { isDuplicate: false };
}

export async function runDiscoverer({ inputFile = null, dateStr = null, dryRun = false } = {}) {
  const config = loadConfig();
  const today = dateStr || new Date().toISOString().slice(0, 10);
  const existingSites = getExistingSiteCatalog();
  const previousOpportunities = loadOpportunities();
  const warnings = [];
  const rawItems = [];

  if (inputFile) {
    const loaded = JSON.parse(fs.readFileSync(inputFile, 'utf8'));
    if (Array.isArray(loaded)) {
      rawItems.push(...loaded);
    } else {
      throw new Error('Input file must contain a JSON array of candidate opportunities.');
    }
  } else {
    const hn = await fetchHackerNews(config);
    rawItems.push(...hn.items);
    warnings.push(...hn.warnings);

    const gh = await fetchGitHubRepos(config);
    rawItems.push(...gh.items);
    warnings.push(...gh.warnings);

    for (const [key, src] of Object.entries(config.research.sources)) {
      if (src.type === 'requires-api-key' && !src.enabled) {
        warnings.push(`Source "${key}" not configured: ${src.note}`);
      }
    }
  }

  const evaluated = [];
  const duplicates = [];

  for (const raw of rawItems) {
    const title = sanitizeUntrustedText(raw.title || raw.name || '', 140);
    const summary = sanitizeUntrustedText(raw.summary || raw.problem || '', 360);
    if (!title) continue;

    const injectionCheck = raw.injectionFlagged
      ? { flagged: true }
      : detectPromptInjection(`${title} ${summary}`);

    const dup = detectDuplicates(title, summary, existingSites, previousOpportunities);
    if (dup.isDuplicate) {
      duplicates.push({ title, ...dup });
      continue;
    }

    const classification = classifyOpportunity({ title, summary });
    const criteria = buildCriteria(raw, classification);
    const scored = scoreOpportunity(criteria, config.scoringWeights);
    const slug = slugify(raw.slug || title);
    const id = `opp-${crypto.createHash('sha1').update(slug).digest('hex').slice(0, 8)}`;

    evaluated.push({
      id,
      slug,
      name: title,
      category: raw.category || classification.category,
      problem: summary || 'Repetitive user workflow surfaced from public community research.',
      targetAudience: raw.targetAudience || 'Developers, students, and everyday web users',
      demandEvidence: raw.verifiedFacts || ['Surfaced from public research; validate demand further before building.'],
      sources: raw.url ? [{ label: raw.source || 'Public source', url: raw.url }] : [],
      competitors: raw.competitors || ['Verify existing free web tools and open-source CLI utilities during PRD review.'],
      proposedFeatures: raw.proposedFeatures || [
        'Local-first core utility workflow (zero backend upload)',
        'Responsive light/dark interface + keyboard shortcuts',
        'Copy/export output with input validation',
        'SEO landing page with guide, examples, and FAQ',
      ],
      usp: raw.usp || 'Free, zero-registration, privacy-first local execution with TOOLVERSE quality standards.',
      humanWebConcept: 'Hybrid semantic HTML5 SEO landing page embedding an interactive tool workspace.',
      agentIntegration: raw.agentIntegration || 'Expose core transformation as a pure module + optional JSON-schema MCP tool.',
      suggestedTech: raw.suggestedTech || classification.tech,
      hostingRequirements: raw.hostingRequirements || classification.hosting,
      seoOpportunities: raw.seoOpportunities || ['Verify target keywords and intent using Search Console / Keyword Planner (no search volumes fabricated).'],
      monetization: raw.monetization || 'Free core tool; optional non-intrusive display ads after traffic and policy review.',
      complexity: scored.score >= 75 ? 'Low–Medium' : 'Medium',
      risks: [
        ...(injectionCheck.flagged ? ['WARNING: External source text triggered untrusted-instruction filter; review manually.'] : []),
        'Unverified search volume and competition depth.',
      ],
      factStatus: {
        verifiedFacts: raw.verifiedFacts || [],
        researchObservations: [`Discovered via ${raw.source || 'manual/offline input'} on ${today}.`],
        estimates: ['Complexity and hosting fit are rubric estimates, not measured engineering hours.'],
        hypotheses: ['Users will prefer a zero-login, local-first TOOLVERSE implementation.'],
      },
      score: scored.score,
      scoreBreakdown: scored.breakdown,
      recommendation: scored.recommendation,
      status: 'Evaluated',
      discoveredAt: today,
      injectionFlagged: injectionCheck.flagged,
    });
  }

  evaluated.sort((a, b) => b.score - a.score);
  const shortlist = evaluated
    .filter((item) => item.score >= config.research.minShortlistScore)
    .slice(0, config.research.maxShortlistSize);

  const reportDir = path.join(OPPORTUNITIES_REPORTS_DIR, today);
  const reportPayload = {
    generatedAt: new Date().toISOString(),
    date: today,
    mode: inputFile ? 'offline-input' : 'live-public-sources',
    scannedCount: rawItems.length,
    duplicateCount: duplicates.length,
    shortlistCount: shortlist.length,
    warnings,
    duplicates,
    shortlist,
  };

  if (!dryRun) {
    fs.mkdirSync(reportDir, { recursive: true });
    fs.writeFileSync(path.join(reportDir, 'shortlist.json'), JSON.stringify(reportPayload, null, 2) + '\n', 'utf8');
    fs.writeFileSync(path.join(reportDir, 'shortlist.md'), renderMarkdownReport(reportPayload), 'utf8');

    for (const item of shortlist) {
      upsertOpportunity(item);
    }
    recordUsage({ workflowExecutions: 1, researchRuns: 1 });
    appendAuditLog({
      event: 'discoverer.completed',
      actor: 'toolverse-discoverer',
      details: { date: today, scanned: rawItems.length, shortlisted: shortlist.length, duplicates: duplicates.length, warnings: warnings.length },
    });
  }

  return reportPayload;
}

function renderMarkdownReport(report) {
  const lines = [
    `# TOOLVERSE Opportunity Shortlist — ${report.date}`,
    '',
    `- **Generated:** ${report.generatedAt}`,
    `- **Mode:** \`${report.mode}\``,
    `- **Items scanned:** ${report.scannedCount}`,
    `- **Duplicates filtered:** ${report.duplicateCount}`,
    `- **Shortlisted:** ${report.shortlistCount}`,
    '',
  ];

  if (report.warnings.length > 0) {
    lines.push('## Source Warnings & Unconfigured Providers', '');
    for (const w of report.warnings) lines.push(`- ${w}`);
    lines.push('');
  }

  if (report.duplicates.length > 0) {
    lines.push('## Filtered Duplicates / Existing Improvements', '');
    for (const d of report.duplicates) {
      lines.push(`- **${d.title}** (${d.duplicateType}: \`${d.match}\`, similarity ${d.similarity}) — ${d.suggestion}`);
    }
    lines.push('');
  }

  lines.push('## Ranked Shortlist', '');
  if (report.shortlist.length === 0) {
    lines.push('No candidates cleared the shortlist threshold in this run.');
  } else {
    report.shortlist.forEach((item, index) => {
      lines.push(
        `### ${index + 1}. ${item.name} — Score: **${item.score}/100**`,
        '',
        `- **Slug:** \`${item.slug}\``,
        `- **Category:** ${item.category}`,
        `- **Status:** ${item.status} (human approval required before planning/development)`,
        `- **Problem:** ${item.problem}`,
        `- **Target audience:** ${item.targetAudience}`,
        `- **USP:** ${item.usp}`,
        `- **Suggested tech:** ${item.suggestedTech}`,
        `- **Hosting:** ${item.hostingRequirements}`,
        `- **Agent integration:** ${item.agentIntegration}`,
        `- **Recommendation:** ${item.recommendation}`,
        `- **Sources:** ${item.sources.map((s) => `[${s.label}](${s.url})`).join(', ') || 'None provided'}`,
        `- **Risks:** ${item.risks.join(' ')}`,
        '',
      );
    });
  }

  lines.push('---', '*Note: No search volumes, revenue estimates, or user traffic numbers are fabricated in this report.*');
  return lines.join('\n') + '\n';
}

const isMain = process.argv[1] && pathToFileURL(path.resolve(process.argv[1])).href === import.meta.url;
if (isMain) {
  const args = process.argv.slice(2);
  const inputIdx = args.indexOf('--input');
  const inputFile = inputIdx >= 0 ? args[inputIdx + 1] : null;
  const dryRun = args.includes('--dry-run');
  runDiscoverer({ inputFile, dryRun })
    .then((res) => {
      console.log(`TOOLVERSE DISCOVERER completed: ${res.shortlistCount} shortlisted, ${res.duplicateCount} duplicates filtered, ${res.warnings.length} warnings.`);
    })
    .catch((err) => {
      console.error('TOOLVERSE DISCOVERER failed:', err.message);
      process.exit(1);
    });
}
