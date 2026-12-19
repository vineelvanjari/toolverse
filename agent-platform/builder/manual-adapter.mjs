import fs from 'node:fs';
import path from 'node:path';
import { BuilderAdapter } from './adapter.mjs';
import { BUILDER_TASKS_DIR, assertValidSlug } from '../shared/paths.mjs';

/**
 * Reliable human-in-the-loop handoff adapter for Antigravity, Codex, or manual dev.
 * Generates a self-contained task package with prompt, constraints, and checklists.
 */
export class ManualHandoffAdapter extends BuilderAdapter {
  constructor() {
    super('manual-handoff');
  }

  isAvailable() {
    return true;
  }

  async submitTask({ slug, repoPath, specPath, targetAgent = 'antigravity', specSummary = '' }) {
    const safeSlug = assertValidSlug(slug);
    const jobId = `job-${safeSlug}-${Date.now()}`;
    const taskDir = path.join(BUILDER_TASKS_DIR, safeSlug);
    fs.mkdirSync(taskDir, { recursive: true });

    const branchName = `feat/${safeSlug}`;
    const promptText = [
      `# TOOLVERSE Development Task Package — ${safeSlug}`,
      '',
      `- **Job ID:** \`${jobId}\``,
      `- **Target Agent / Tool:** ${targetAgent}`,
      `- **Suggested Git Branch:** \`${branchName}\` (do NOT push straight to \`main\`)`,
      `- **Repository Root:** \`${repoPath}\``,
      `- **Specification Path:** \`${specPath}\``,
      '',
      '## Instructions for Developer / Agent',
      '',
      `1. Create and switch to branch \`${branchName}\`.`,
      `2. Read the approved PRD at \`${specPath}\`.`,
      '3. Inspect the existing `sites/` projects to match TOOLVERSE design & hybrid SEO conventions.',
      `4. Implement the application cleanly inside its own isolated directory (do not break existing sites).`,
      '5. Add unit tests covering normal inputs, empty inputs, and edge cases.',
      '6. Run formatting, static analysis, tests, and production build.',
      '7. Run `TOOLVERSE QUALITY GUARDIAN` (`npm run qa -- <slug>`) and fix any blocking issues.',
      '8. Open a pull request for human review & deployment approval.',
      '',
      '## Specification Summary',
      specSummary || 'Open the referenced PRD file for complete requirements and acceptance criteria.',
      '',
      '## Safety Guardrails',
      '- Zero hardcoded secrets or API keys.',
      '- No paid APIs or automatic subscriptions.',
      '- Do not deploy automatically without explicit human approval.',
      '',
    ].join('\n');

    const manifest = {
      jobId,
      slug: safeSlug,
      adapter: this.name,
      targetAgent,
      branchName,
      repoPath,
      specPath,
      status: 'awaiting-manual-execution',
      createdAt: new Date().toISOString(),
    };

    const promptPath = path.join(taskDir, 'TASK_PROMPT.md');
    const manifestPath = path.join(taskDir, 'manifest.json');
    fs.writeFileSync(promptPath, promptText, 'utf8');
    fs.writeFileSync(manifestPath, JSON.stringify(manifest, null, 2) + '\n', 'utf8');

    return {
      jobId,
      status: manifest.status,
      taskPath: path.relative(repoPath, promptPath),
      message: `Task package ready for ${targetAgent}. Open ${path.relative(repoPath, promptPath)} to run development safely.`,
    };
  }

  async getStatus(jobId) {
    return { jobId, status: 'awaiting-manual-execution', message: 'Awaiting developer/agent completion.' };
  }

  async getLogs(jobId) {
    return `[${jobId}] Manual handoff adapter active. No unattended process spawned.`;
  }
}
