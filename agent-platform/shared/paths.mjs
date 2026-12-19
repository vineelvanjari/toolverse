import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));

export const PLATFORM_ROOT = path.resolve(__dirname, '..');
export const REPO_ROOT = path.resolve(PLATFORM_ROOT, '..');
export const SITES_DIR = path.join(REPO_ROOT, 'sites');
export const REPORTS_DIR = path.join(REPO_ROOT, 'reports');
export const OPPORTUNITIES_REPORTS_DIR = path.join(REPORTS_DIR, 'opportunities');
export const SPECIFICATIONS_DIR = path.join(REPORTS_DIR, 'specifications');
export const QUALITY_REPORTS_DIR = path.join(REPORTS_DIR, 'quality');
export const DEPLOYMENTS_REPORTS_DIR = path.join(REPORTS_DIR, 'deployments');
export const FEEDBACK_REPORTS_DIR = path.join(REPORTS_DIR, 'feedback');
export const BUILDER_TASKS_DIR = path.join(PLATFORM_ROOT, 'builder', 'tasks');
export const STATE_DIR = path.join(PLATFORM_ROOT, 'state');
export const CONFIG_PATH = path.join(PLATFORM_ROOT, 'config', 'factory.config.json');

/**
 * Ensures a slug is strictly lowercase kebab-case to prevent path traversal.
 */
export function assertValidSlug(slug) {
  if (typeof slug !== 'string' || !/^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(slug)) {
    throw new Error(`Invalid slug "${slug}". Use lowercase kebab-case (a-z, 0-9, hyphens).`);
  }
  return slug;
}

/**
 * Resolves a relative path inside [baseDir] and throws if it escapes [baseDir].
 */
export function resolveInside(baseDir, relativePath) {
  const resolvedBase = path.resolve(baseDir);
  const resolvedTarget = path.resolve(resolvedBase, relativePath);
  if (resolvedTarget !== resolvedBase && !resolvedTarget.startsWith(resolvedBase + path.sep)) {
    throw new Error(`Path traversal rejected: "${relativePath}" escapes "${baseDir}".`);
  }
  return resolvedTarget;
}
