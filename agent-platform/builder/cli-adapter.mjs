import { BuilderAdapter } from './adapter.mjs';

/**
 * Opt-in generic CLI adapter.
 * Disabled by default because unattended execution requires explicit user setup,
 * an allowlisted binary, and an isolated workspace.
 */
export class GenericCliAdapter extends BuilderAdapter {
  constructor(binaryCommand = process.env.BUILDER_CLI_COMMAND || '') {
    super('generic-cli');
    this.binaryCommand = binaryCommand.trim();
  }

  isAvailable() {
    return this.binaryCommand.length > 0;
  }

  async submitTask() {
    if (!this.isAvailable()) {
      throw new Error(
        'Generic CLI adapter is disabled (BUILDER_CLI_COMMAND is not set). Use the manual handoff adapter for Antigravity or Codex.',
      );
    }
    throw new Error(
      'Automatic CLI spawning is intentionally gated behind isolated-sandbox setup. Review docs/FACTORY_ARCHITECTURE.md before enabling execution.',
    );
  }

  async getStatus(jobId) {
    return { jobId, status: 'disabled', message: 'Adapter not configured for unattended execution.' };
  }

  async getLogs(jobId) {
    return `[${jobId}] Generic CLI adapter disabled.`;
  }
}

/**
 * Placeholder honesty stubs for Antigravity and Codex unattended APIs.
 * Neither binary/API was detected on PATH during environment inspection.
 */
export class AntigravityAdapter extends BuilderAdapter {
  constructor() {
    super('antigravity');
  }

  isAvailable() {
    return false;
  }

  async submitTask() {
    throw new Error(
      'No official unattended Antigravity CLI/API is available in this environment. Use ManualHandoffAdapter with targetAgent="antigravity".',
    );
  }
}

export class CodexAdapter extends BuilderAdapter {
  constructor() {
    super('codex');
  }

  isAvailable() {
    return false;
  }

  async submitTask() {
    throw new Error(
      'Codex CLI was not detected on PATH in this environment. Use ManualHandoffAdapter with targetAgent="codex".',
    );
  }
}
