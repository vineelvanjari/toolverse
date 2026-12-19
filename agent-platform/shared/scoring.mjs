/**
 * Transparent 0-100 Opportunity Scoring Model.
 * Every input criterion is graded 0.0 to 1.0 and multiplied by its configured weight.
 * Never fabricates search volumes, revenue, or user counts.
 */

export const DEFAULT_WEIGHTS = {
  problemSeverity: 14,
  demandEvidence: 14,
  competitionGap: 10,
  differentiation: 10,
  lowComplexity: 10,
  freeHostingFit: 10,
  lowMaintenance: 8,
  seoPotential: 10,
  agentCompatibility: 8,
  monetization: 6,
};

export function clamp01(value) {
  if (typeof value !== 'number' || Number.isNaN(value)) return 0;
  return Math.max(0, Math.min(1, value));
}

export function scoreOpportunity(criteria, weights = DEFAULT_WEIGHTS) {
  const breakdown = {};
  let total = 0;
  let maxTotal = 0;

  for (const [key, weight] of Object.entries(weights)) {
    const normalized = clamp01(criteria[key] ?? 0.5);
    const points = Number((normalized * weight).toFixed(2));
    breakdown[key] = {
      rating: Number(normalized.toFixed(2)),
      weight,
      points,
    };
    total += points;
    maxTotal += weight;
  }

  const score = maxTotal > 0 ? Math.round((total / maxTotal) * 100) : 0;
  let recommendation;
  if (score >= 75) recommendation = 'Strong candidate — proceed to PRD planning';
  else if (score >= 60) recommendation = 'Promising — review evidence and approve planning if strategic';
  else if (score >= 45) recommendation = 'Moderate — gather more research or merge into existing site';
  else recommendation = 'Low priority — defer or reject';

  return { score, breakdown, recommendation };
}

/**
 * Simple deterministic token similarity (Jaccard) for duplicate detection
 * against existing sites and previously evaluated/rejected opportunities.
 */
const STOP_WORDS = new Set([
  'a', 'an', 'the', 'and', 'or', 'for', 'to', 'of', 'in', 'on', 'with',
  'free', 'online', 'tool', 'utility', 'app', 'web', 'new', 'how', 'build',
]);

export function tokenize(text) {
  return new Set(
    String(text || '')
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, ' ')
      .split(' ')
      .filter((t) => t.length >= 2 && !STOP_WORDS.has(t)),
  );
}

export function jaccardSimilarity(aText, bText) {
  const a = tokenize(aText);
  const b = tokenize(bText);
  if (a.size === 0 || b.size === 0) return 0;
  let intersection = 0;
  for (const token of a) {
    if (b.has(token)) intersection += 1;
  }
  const union = a.size + b.size - intersection;
  return union === 0 ? 0 : intersection / union;
}
