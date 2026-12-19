import readline from 'node:readline';

import { getAdapterCapabilities } from '../builder/builder.mjs';
import { auditSiteBuild } from '../quality-guardian/guardian.mjs';
import {
  loadOpportunities,
  loadSettings,
  loadUsage,
  updateOpportunityStatus,
} from '../shared/store.mjs';

/**
 * Minimal stdio JSON-RPC 2.0 MCP Server for TOOLVERSE Application Factory.
 * Never exposes credentials or performs unapproved deployments.
 */
const TOOLS = [
  {
    name: 'get_factory_status',
    description: 'Returns TOOLVERSE factory status, resource usage, pause state, and adapter availability.',
    inputSchema: { type: 'object', properties: {} },
  },
  {
    name: 'list_opportunities',
    description: 'Lists tracked software opportunities and their evaluation scores/statuses.',
    inputSchema: {
      type: 'object',
      properties: { status: { type: 'string', description: 'Optional status filter.' } },
    },
  },
  {
    name: 'set_opportunity_status',
    description: 'Updates an opportunity status (human approval required for Approved/Deployed).',
    inputSchema: {
      type: 'object',
      required: ['idOrSlug', 'status'],
      properties: {
        idOrSlug: { type: 'string' },
        status: { type: 'string' },
        note: { type: 'string' },
      },
    },
  },
  {
    name: 'run_quality_audit',
    description: 'Runs TOOLVERSE Quality Guardian SEO/security/build checks on a site slug.',
    inputSchema: {
      type: 'object',
      required: ['slug'],
      properties: { slug: { type: 'string' } },
    },
  },
];

function respond(id, result) {
  process.stdout.write(JSON.stringify({ jsonrpc: '2.0', id, result }) + '\n');
}

function respondError(id, code, message) {
  process.stdout.write(JSON.stringify({ jsonrpc: '2.0', id, error: { code, message } }) + '\n');
}

const rl = readline.createInterface({ input: process.stdin, crlfDelay: Infinity });
rl.on('line', (line) => {
  if (!line.trim()) return;
  let req;
  try {
    req = JSON.parse(line);
  } catch {
    respondError(null, -32700, 'Parse error');
    return;
  }

  const { id, method, params = {} } = req;
  try {
    if (method === 'initialize') {
      respond(id, {
        protocolVersion: '2024-11-05',
        serverInfo: { name: 'toolverse-factory', version: '1.0.0' },
        capabilities: { tools: {} },
      });
    } else if (method === 'tools/list') {
      respond(id, { tools: TOOLS });
    } else if (method === 'tools/call') {
      const name = params.name;
      const args = params.arguments || {};
      let payload;
      if (name === 'get_factory_status') {
        payload = { settings: loadSettings(), usage: loadUsage(), adapters: getAdapterCapabilities() };
      } else if (name === 'list_opportunities') {
        const all = loadOpportunities();
        payload = args.status ? all.filter((o) => o.status === args.status) : all;
      } else if (name === 'set_opportunity_status') {
        payload = updateOpportunityStatus(args.idOrSlug, args.status, { actor: 'mcp-client', note: args.note || '' });
      } else if (name === 'run_quality_audit') {
        payload = auditSiteBuild(args.slug, { writeReport: true });
      } else {
        respondError(id, -32601, `Unknown tool: ${name}`);
        return;
      }
      respond(id, { content: [{ type: 'text', text: JSON.stringify(payload, null, 2) }] });
    } else if (id !== undefined) {
      respondError(id, -32601, `Method not found: ${method}`);
    }
  } catch (err) {
    respondError(id, -32000, err.message);
  }
});
