import fs from 'node:fs';
import path from 'node:path';
import { execSync } from 'node:child_process';
import { pathToFileURL } from 'node:url';

import {
  QUALITY_REPORTS_DIR,
  SITES_DIR,
  assertValidSlug,
  resolveInside,
} from '../shared/paths.mjs';
import { scanDirectoryForSecrets } from '../shared/security.mjs';
import { appendAuditLog, recordUsage } from '../shared/store.mjs';

const REQUIRED_SITE_FILES = [
  'index.html',
  'about/index.html',
  'privacy/index.html',
  'terms/index.html',
  'contact/index.html',
  '404.html',
  'robots.txt',
  'sitemap.xml',
  'favicon.svg',
  '_headers',
  'ads.txt.template',
  'assets/styles.css',
  'assets/site.js',
  'app/index.html',
  'app/flutter_bootstrap.js',
  'app/main.dart.js',
];

export function auditSiteBuild(slugInput, { runFlutterChecks = false, writeReport = true } = {}) {
  const slug = assertValidSlug(slugInput);
  const siteDir = resolveInside(SITES_DIR, slug);
  if (!fs.existsSync(siteDir)) {
    throw new Error(`Site folder does not exist: sites/${slug}`);
  }

  const buildDir = path.join(siteDir, 'build', 'site');
  const checks = [];
  const criticalFailures = [];
  const warnings = [];

  // 1. Secret scan on source directory (never reads build artifacts)
  const secretFindings = scanDirectoryForSecrets(siteDir);
  if (secretFindings.length > 0) {
    criticalFailures.push(`Secret scan detected ${secretFindings.length} issue(s): ${secretFindings.map((f) => `${f.file} (${f.finding})`).join(', ')}`);
    checks.push({ name: 'Security: Secret scan', status: 'FAIL', detail: `${secretFindings.length} finding(s)` });
  } else {
    checks.push({ name: 'Security: Secret scan', status: 'PASS', detail: 'No hardcoded secrets detected' });
  }

  // 2. Build output existence + required files
  if (!fs.existsSync(buildDir)) {
    criticalFailures.push(`Missing build output: sites/${slug}/build/site`);
    checks.push({ name: 'Build: Output directory', status: 'FAIL', detail: 'Run scripts/build_web first' });
  } else {
    const missing = REQUIRED_SITE_FILES.filter((f) => !fs.existsSync(path.join(buildDir, f)));
    if (missing.length > 0) {
      criticalFailures.push(`Missing required build files: ${missing.join(', ')}`);
      checks.push({ name: 'Build: Required files', status: 'FAIL', detail: `Missing: ${missing.join(', ')}` });
    } else {
      checks.push({ name: 'Build: Required files', status: 'PASS', detail: `${REQUIRED_SITE_FILES.length}/${REQUIRED_SITE_FILES.length} present` });
    }

    // 3. Cloudflare Pages 25 MiB per-file check
    let maxBytes = 0;
    let maxFile = '';
    function checkSizes(dir) {
      for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
        const full = path.join(dir, entry.name);
        if (entry.isDirectory()) checkSizes(full);
        else {
          const sz = fs.statSync(full).size;
          if (sz > maxBytes) { maxBytes = sz; maxFile = path.relative(buildDir, full); }
        }
      }
    }
    checkSizes(buildDir);
    const maxMb = Number((maxBytes / (1024 * 1024)).toFixed(2));
    if (maxBytes > 25 * 1024 * 1024) {
      criticalFailures.push(`File exceeds Cloudflare Pages 25 MiB limit: ${maxFile} (${maxMb} MB)`);
      checks.push({ name: 'Deployment: File size limit', status: 'FAIL', detail: `${maxFile} is ${maxMb} MB` });
    } else {
      checks.push({ name: 'Deployment: File size limit', status: 'PASS', detail: `Largest file ${maxFile} (${maxMb} MB)` });
    }

    // 4. SEO Audit on index.html & public pages
    const seoIssues = [];
    const seenTitles = new Set();
    const pages = ['index.html', 'about/index.html', 'privacy/index.html', 'terms/index.html', 'contact/index.html', '404.html'];
    for (const p of pages) {
      const fullPage = path.join(buildDir, p);
      if (!fs.existsSync(fullPage)) continue;
      const html = fs.readFileSync(fullPage, 'utf8');
      const is404 = p === '404.html';
      if (!/<html\s+lang="en"/i.test(html)) seoIssues.push(`${p}: missing lang="en"`);
      const titleMatch = html.match(/<title>([\s\S]*?)<\/title>/i);
      if (!titleMatch) seoIssues.push(`${p}: missing <title>`);
      else if (seenTitles.has(titleMatch[1].trim())) seoIssues.push(`${p}: duplicate <title>`);
      else seenTitles.add(titleMatch[1].trim());
      const h1s = (html.match(/<h1[\s>]/gi) || []).length;
      if (h1s !== 1) seoIssues.push(`${p}: expected 1 <h1>, found ${h1s}`);
      if (is404 && !/noindex/i.test(html)) seoIssues.push(`${p}: 404 should set noindex`);
      if (!is404 && /noindex/i.test(html)) seoIssues.push(`${p}: public page contains noindex`);
      if (!is404 && !/<link\s+rel="canonical"\s+href="https:\/\//i.test(html)) seoIssues.push(`${p}: missing canonical URL`);
      if (p === 'index.html') {
        const ld = html.match(/<script\s+type="application\/ld\+json">([\s\S]*?)<\/script>/i);
        if (!ld) seoIssues.push('index.html: missing JSON-LD');
        else {
          try { JSON.parse(ld[1]); }
          catch (err) { seoIssues.push(`index.html: invalid JSON-LD (${err.message})`); }
        }
      }
      // Internal link check
      for (const m of html.matchAll(/href="(\/[^"#?]*)"/g)) {
        const href = m[1];
        const target = href === '/'
          ? path.join(buildDir, 'index.html')
          : href.endsWith('/')
            ? path.join(buildDir, href.slice(1), 'index.html')
            : path.join(buildDir, href.slice(1));
        if (!fs.existsSync(target)) seoIssues.push(`${p}: broken internal link ${href}`);
      }
    }

    const robotsPath = path.join(buildDir, 'robots.txt');
    if (!fs.existsSync(robotsPath) || !/Sitemap:\s*https:\/\//i.test(fs.readFileSync(robotsPath, 'utf8'))) {
      seoIssues.push('robots.txt: missing Sitemap directive');
    }

    if (seoIssues.length > 0) {
      criticalFailures.push(...seoIssues);
      checks.push({ name: 'SEO & Accessibility audit', status: 'FAIL', detail: seoIssues.join('; ') });
    } else {
      checks.push({ name: 'SEO & Accessibility audit', status: 'PASS', detail: `${pages.length} pages checked, valid JSON-LD & links` });
    }

    // 5. Privacy placeholder check
    const contactHtml = fs.readFileSync(path.join(buildDir, 'contact/index.html'), 'utf8');
    if (contactHtml.includes('REPLACE_WITH_SUPPORT_EMAIL')) {
      warnings.push('contact/index.html still contains REPLACE_WITH_SUPPORT_EMAIL placeholder (update before public launch).');
    }
  }

  // 6. Optional live Flutter analyze + test
  if (runFlutterChecks) {
    try {
      execSync('flutter analyze', { cwd: siteDir, stdio: 'pipe' });
      checks.push({ name: 'Flutter analyze', status: 'PASS', detail: '0 issues' });
    } catch (err) {
      criticalFailures.push(`flutter analyze failed: ${err.message}`);
      checks.push({ name: 'Flutter analyze', status: 'FAIL', detail: err.message.slice(0, 200) });
    }
    try {
      execSync('flutter test', { cwd: siteDir, stdio: 'pipe' });
      checks.push({ name: 'Flutter unit/widget tests', status: 'PASS', detail: 'All tests passed' });
    } catch (err) {
      criticalFailures.push(`flutter test failed: ${err.message}`);
      checks.push({ name: 'Flutter unit/widget tests', status: 'FAIL', detail: err.message.slice(0, 200) });
    }
  } else {
    checks.push({ name: 'Flutter analyze & tests', status: 'SKIP', detail: 'Run with --run-flutter to re-execute Flutter suite' });
  }

  const passed = criticalFailures.length === 0;
  const report = {
    generatedAt: new Date().toISOString(),
    slug,
    status: passed ? 'PASS' : 'FAIL',
    deploymentAllowed: passed,
    checks,
    criticalFailures,
    warnings,
  };

  if (writeReport) {
    fs.mkdirSync(QUALITY_REPORTS_DIR, { recursive: true });
    fs.writeFileSync(path.join(QUALITY_REPORTS_DIR, `${slug}.json`), JSON.stringify(report, null, 2) + '\n', 'utf8');
    const md = [
      `# Quality Guardian Report — ${slug}`,
      '',
      `- **Status:** **${report.status}**`,
      `- **Deployment Allowed:** ${report.deploymentAllowed ? 'Yes (pending human approval)' : 'NO — blocked by critical failures'}`,
      `- **Generated:** ${report.generatedAt}`,
      '',
      '| Check | Status | Detail |',
      '|---|---|---|',
      ...checks.map((c) => `| ${c.name} | ${c.status} | ${c.detail.replace(/\|/g, '\\|')} |`),
      '',
      ...(criticalFailures.length ? ['## Critical Failures', ...criticalFailures.map((f) => `- ${f}`), ''] : []),
      ...(warnings.length ? ['## Warnings (Non-blocking)', ...warnings.map((w) => `- ${w}`), ''] : []),
    ].join('\n');
    fs.writeFileSync(path.join(QUALITY_REPORTS_DIR, `${slug}.md`), md + '\n', 'utf8');
    recordUsage({ workflowExecutions: 1, buildFailures: passed ? 0 : 1 });
    appendAuditLog({
      event: 'guardian.audit_completed',
      actor: 'toolverse-quality-guardian',
      target: slug,
      details: { status: report.status, criticalFailures: criticalFailures.length, warnings: warnings.length },
    });
  }

  return report;
}

const isMain = process.argv[1] && pathToFileURL(path.resolve(process.argv[1])).href === import.meta.url;
if (isMain) {
  const args = process.argv.slice(2);
  const slug = args.includes('--all')
    ? '--all'
    : args.find((a) => !a.startsWith('--'));
  const runFlutterChecks = args.includes('--run-flutter');
  if (!slug) {
    console.error('Usage: node quality-guardian/guardian.mjs <site-slug|--all> [--run-flutter]');
    process.exit(1);
  }
  const slugs = slug === '--all'
    ? fs.readdirSync(SITES_DIR, { withFileTypes: true }).filter((d) => d.isDirectory()).map((d) => d.name)
    : [slug];
  let anyFail = false;
  for (const s of slugs) {
    const res = auditSiteBuild(s, { runFlutterChecks });
    console.log(`[${res.status}] ${s} (${res.criticalFailures.length} critical, ${res.warnings.length} warnings)`);
    if (res.status !== 'PASS') anyFail = true;
  }
  process.exit(anyFail ? 1 : 0);
}
