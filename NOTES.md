# NOTES: manifest keys I wasn't sure of, and where the docs differed from the plan

Sources: Forge MCP server (search-forge-docs, forge-app-manifest-guide), 19 Dec 2026.
Main page: https://developer.atlassian.com/platform/forge/remote-agents-in-jira/

## Differences from the architecture sketch

1. **`auth.appSystemToken` goes on the `endpoint`, not on the `remote`.** The sketch put it under
   `remotes[].auth`. Docs (remote-agents-in-jira, "Authenticating requests from your agent to the Jira
   REST API") set `endpoint[].auth.appSystemToken.enabled: true`; the token then arrives in the
   `x-forge-oauth-system` header.
2. **Endpoint `route` shape is inconsistent in the docs.** The remote-agents example uses
   `route: /a2a/json-rpc` (a string); the endpoint reference uses `route: { path: /webtrigger }`.
   Resolved 20 Dec: `route: { path: /a2a }` passes `forge lint` and deploys.
3. **Extra scope `read:app-system-token`.** The docs' example manifest lists `read:app-system-token`
   (and `read:app-user-token`). The brief says only read:jira-work, write:jira-work, read:jira-user unless
   proven needed. Plan: try without it; if `x-forge-oauth-system` doesn't arrive, add it and note it here.
   **Resolved 20 Dec:** `forge install` adds `read:app-system-token` by itself when an endpoint enables
   `appSystemToken`; it's not in our manifest but is in the installed scopes.
4. **`productContexts: [jira]`** is set on `rovo:agentConnector` in the docs example; the sketch omitted it.
5. **Runtime:** docs recommend `nodejs24.x`; the sketch had `nodejs22.x`.
6. **Remote `operations`:** docs example uses `[compute, storage]`; `compute` is what `invokeRemote`
   needs, `fetch` is for egress. We need `compute` (endpoints) and `fetch` only if a Forge function
   calls Lore with fetch.
7. **Task privacy:** Jira does NOT copy agent task messages onto the work item ("conversations between
   users and agents are private to the user"). So the visible comment must be posted by Lore itself via
   Jira REST (POST /rest/api/3/issue/{key}/comment) with the system token. The A2A task outcome is shown
   only to the invoking user in the agent panel.
8. **Use `app.tenantApiBaseUrl` from the FIT**, not `app.apiBaseUrl` (deprecated; migrate by 15 Jun 2027).
   Treat it as opaque; read it on every call; don't cache it.
9. **Docs advise `appUserToken` for reading context** (respects the user's permissions). We only read
   what's in the payload plus issue fields; posting the comment as the app uses the system token, which
   the docs list as the right case ("creating ... a domain object ... attributed to your app user").

## Protocol facts used by /a2a

- JSON-RPC 2.0 methods: `SendMessage`, `GetTask`, `CancelTask` (+ `SendStreamingMessage`,
  `SubscribeToTask` only if `streaming: true`).
- Initial message parts: `[{text}, {data}]`; `data.invocationType` in ISSUE_ASSIGNMENT,
  ISSUE_COMMENT_MENTION, ISSUE_WORKFLOW_ASSIGNMENT, ISSUE_MANUAL_TRIGGER, AUTOMATION. Rovo chat: text only.
- `data.issue.id`, `data.issue.fields.{key,summary,description}`; `data.comment.{id,body}` for mentions.
- No `contextId` on new invocations: the agent creates one. Terminal states can't restart; retry = new task.
- States: TASK_STATE_SUBMITTED / WORKING / INPUT_REQUIRED / AUTH_REQUIRED / REJECTED / COMPLETED /
  CANCELED / FAILED / UNSPECIFIED. Jira polls GetTask for active ones.
- SendMessage response: `result.task{id, contextId, status{state, message{role: ROLE_AGENT, parts, messageId, taskId, contextId}, timestamp}}`.
  GetTask response: `result{id, contextId, status{...}}` (no `task` wrapper).

## FIT verification

- JWKS: https://forge.cdn.prod.atlassian-dev.net/.well-known/jwks.json
- `iss` = `forge/invocation-token`, `aud` = our app ARI. Check `app.id` against the configured app id.
- cloudId: `context.cloudId` (also `app.installation.contexts[].cloudId`).
- `icLabel` present = Isolated Cloud: reject (we don't support IC) rather than build URLs from it.
