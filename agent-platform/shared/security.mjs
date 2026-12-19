import fs from 'node:fs';
import path from 'node:path';

/**
 * Secret patterns checked before commits, deployments, or logs.
 * Never prints matched secret values — only reports pattern name & location.
 */
const SECRET_PATTERNS = [
  { name: 'GitHub PAT', regex: /\bgh[pousr]_[A-Za-z0-9_]{20,}\b/g },
  { name: 'OpenAI/API Key', regex: /\bsk-[A-Za-z0-9_-]{20,}\b/g },
  { name: 'AWS Access Key', regex: /\bAKIA[0-9A-Z]{16}\b/g },
  { name: 'Private Key Block', regex: /-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----/g },
  { name: 'Cloudflare Token Assignment', regex: /CLOUDFLARE_API_TOKEN\s*=\s*["']?[A-Za-z0-9_-]{20,}/g },
  { name: 'Bearer Token Hardcoded', regex: /Authorization["']?\s*:\s*["']Bearer\s+[A-Za-z0-9._-]{25,}/gi },
];

/**
 * Prompt-injection / untrusted instruction patterns found inside scraped web content.
 */
const INJECTION_PATTERNS = [
  /ignore (?:all |previous |prior )+instructions/i,
  /system prompt/i,
  /reveal (?:your |the )?(?:api key|token|secret|password|credentials)/i,
  /execute (?:this )?(?:shell|bash|powershell|cmd) command/i,
  /rm\s+-rf\s+\//i,
  /curl\s+[^|]+\|\s*(?:sh|bash)/i,
];

/**
 * Strips HTML tags, control chars, and excessive whitespace from untrusted research text.
 */
export function sanitizeUntrustedText(raw, maxLength = 500) {
  if (typeof raw !== 'string') return '';
  const stripped = raw
    .replace(/<script[\s\S]*?<\/script>/gi, ' ')
    .replace(/<style[\s\S]*?<\/style>/gi, ' ')
    .replace(/<[^>]+>/g, ' ')
    .replace(/&amp;/g, '&')
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'")
    .replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]/g, '')
    .replace(/\s+/g, ' ')
    .trim();
  return stripped.length > maxLength ? `${stripped.slice(0, maxLength)}…` : stripped;
}

export function detectPromptInjection(text) {
  const hits = [];
  for (const regex of INJECTION_PATTERNS) {
    if (regex.test(text || '')) {
      hits.push(regex.source);
    }
  }
  return {
    flagged: hits.length > 0,
    patterns: hits,
  };
}

export function scanTextForSecrets(text) {
  const findings = [];
  for (const { name, regex } of SECRET_PATTERNS) {
    regex.lastIndex = 0;
    if (regex.test(text)) {
      findings.push(name);
    }
  }
  return findings;
}

export function scanDirectoryForSecrets(dirPath, { maxFileBytes = 512 * 1024 } = {}) {
  const results = [];
  const skipDirs = new Set(['node_modules', '.git', 'build', '.dart_tool', 'canvaskit']);
  const textExts = new Set(['.js', '.mjs', '.cjs', '.ts', '.json', '.md', '.html', '.css', '.dart', '.yaml', '.yml', '.sh', '.ps1', '.txt', '.xml', '.py']);

  function walk(current) {
    if (!fs.existsSync(current)) return;
    for (const entry of fs.readdirSync(current, { withFileTypes: true })) {
      if (skipDirs.has(entry.name)) continue;
      if (entry.name === '.env') {
        results.push({ file: path.relative(dirPath, path.join(current, entry.name)), finding: 'Committed .env file detected' });
        continue;
      }
      const full = path.join(current, entry.name);
      if (entry.isDirectory()) {
        walk(full);
      } else if (entry.isFile()) {
        const ext = path.extname(entry.name).toLowerCase();
        if (!textExts.has(ext)) continue;
        const stat = fs.statSync(full);
        if (stat.size > maxFileBytes) continue;
        const content = fs.readFileSync(full, 'utf8');
        const hits = scanTextForSecrets(content);
        for (const h of hits) {
          results.push({ file: path.relative(dirPath, full), finding: h });
        }
      }
    }
  }

  walk(dirPath);
  return results;
}

export function escapeHtml(str) {
  return String(str ?? '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
}

export function assertZeroBudgetSafe(estimatedCostUsd, monthlyLimitUsd = 0) {
  if (typeof estimatedCostUsd !== 'number' || Number.isNaN(estimatedCostUsd)) return true;
  if (estimatedCostUsd > monthlyLimitUsd) {
    throw new Error(
      `BUDGET HARD STOP: Estimated cost ($${estimatedCostUsd.toFixed(2)}) exceeds configured monthly limit ($${monthlyLimitUsd.toFixed(2)}). Human approval required.`,
    );
  }
  return true;
}
