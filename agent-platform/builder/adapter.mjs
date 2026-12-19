/**
 * Common interface for TOOLVERSE Builder development adapters.
 * Every adapter must implement these methods without bypassing auth/security.
 */
export class BuilderAdapter {
  constructor(name) {
    this.name = name;
  }

  isAvailable() {
    return false;
  }

  /** @returns {Promise<{jobId: string, status: string, taskPath?: string, message: string}>} */
  async submitTask(_task) {
    throw new Error(`${this.name}: submitTask not implemented`);
  }

  async getStatus(_jobId) {
    throw new Error(`${this.name}: getStatus not implemented`);
  }

  async getLogs(_jobId) {
    throw new Error(`${this.name}: getLogs not implemented`);
  }

  async getChangedFiles(_jobId) {
    return [];
  }
}
