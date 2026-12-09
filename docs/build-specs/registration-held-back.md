# Registration: what `maludb-os.json` does not declare yet

The kernel's installer refuses to register an application while a declared endpoint does not
answer. So the manifest declares only what is built, and each entry below is added back by the
phase that builds it.

| Entry | Added back in |
|---|---|
| Endpoint `Records MCP` (`/mcp/records`, `MCP_RECORDS_PORT`, bearer, agent-reachable, surface 1.0) | builder Phase 4 |
| Endpoint `Activity MCP` (`/mcp/activity`, `MCP_ACTIVITY_PORT`, bearer, agent-reachable, surface 1.0) | builder Phase 4 |
| Endpoint `Callbacks and handoff API` (`/api/v1`, http_api, bearer) | slices 14, 15 and M5 |
| Services `skilliks-records-mcp`, `skilliks-activity-mcp`, `skilliks-activity-ingest` (+ timer) | builder Phase 4 |
| Services `skilliks-outbox` (+ timer) | slice 4 |
| `deploy/kernel-registry-skilliks.json` (the `find_*` resolvers) | builder Phase 4 |
| `skills[]` | builder Phase 4 |

The expert's `tool_grants` already name the tools of the two MCP servers; the installer proposes
the agent and the grants take effect when the endpoints are registered.
