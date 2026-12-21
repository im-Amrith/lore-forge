# Handoff: Lore for Jira (Codegeist 2026), 21 Dec 2026

Read this first, then `CLAUDE.md` (plan, rules, running status), `NOTES.md` (Forge findings) and
`docs/BRIEF.md` (full design brief).

**Deadline:** Wed 23 Dec 2026, 1:30 AM IST (Tue 22 Dec, 12:00 PM PT). Target: ready by Tue 22 Dec, 11 PM IST.
**Where we are:** Phase 1 is built and deployed, but the gate is not yet passed (see "Blocker" below).
We are about 1.5 days behind plan: Phase 2 should have finished Sunday.

## Two repos

| Repo | Branch | What's in it |
| --- | --- | --- |
| github.com/im-Amrith/lore-forge (this one) | `main` | The Forge app: `manifest.yml`, icon, `forge-env.sh`, plan docs |
| github.com/im-Amrith/lore | `codegeist-forge` | Lore backend + new `backend/lore/forge_api.py` and `backend/tests/test_forge_api.py`. `main` is untouched (it's the earlier Graph Hacks submission). |

Clone both side by side, so `lore-forge/../lore` and `lore-forge/../.env` resolve.

## Done

1. **Forge app registered and deployed.**
   - App id: `ari:cloud:ecosystem::app/1dcb6fe0-664e-4724-bad5-4cada2950ce2`.
   - Developer Space: `lore-codegeist`.
   - Environment: development, version 2.
   - Modules: `rovo:agentConnector` (A2A 1.0, JSON-RPC), a lifecycle trigger (installed/upgraded), two remote endpoints with `appSystemToken`, and one remote (`https://13-211-20-11.sslip.io`).
   - Scopes: `read:jira-work`, `write:jira-work`, `read:jira-user`. `read:app-system-token` is added automatically.
2. **Installed on dev site** https://lorefroge.atlassian.net (Jira).
   - Created project **LORE** (id 10000) and the test issue **LORE-1** "Phase 1 check: assign me to Lore".
   - The app user "Lore for Jira" exists (`712020:08a53a7c-a65d-4299-a5dc-25f9ab82e9dc`).
3. **Lore backend Forge endpoints** (`lore` repo, branch `codegeist-forge`, commit `2eb458f`):
   - `POST /forge/installed` verifies the Forge Invocation Token (RS256 against the Atlassian JWKS; checks aud = app id and iss = `forge/invocation-token`; rejects Isolated Cloud). It records the install per `cloudId`.
   - `POST /a2a` handles JSON-RPC `SendMessage`, `GetTask` and `CancelTask`. Tasks are keyed per `(cloudId, taskId)`. On an issue it runs the handler in the background and posts a Jira comment (ADF), using the `x-forge-oauth-system` token at `app.tenantApiBaseUrl`.
   - The current handler is the **stub**: it comments "Lore received **KEY**: summary".
   - `FORGE_APP_ID` setting; dependency `pyjwt[crypto]==2.15.1`.
   - Test results: `test_forge_api.py` 14 passed. Full suite: 110 passed, 30 skipped, 1 failed. The failure is `test_mcp_tools.py::test_unknown_org_is_refused`, which needs a local FalkorDB.
4. **Server:** new EC2 t3.small in ap-southeast-2. Elastic IP 13.211.20.11, Ubuntu 24.04, docker compose (FalkorDB + backend + Caddy).
   - `https://13-211-20-11.sslip.io/health` returns 200. An unsigned `/a2a` gets 401, as intended.
   - Deployed with `BRANCH=codegeist-forge bash ec2-setup.sh` (from `lore/deploy/`). `APP_DIR=/opt/lore`; server env is `/opt/lore/.env`.

## Blocker: Phase 1 gate not passed

**The gate:** assigning LORE-1 to Lore must make Lore post the stub comment. Lore does not show up as an assignee, and there is no Rovo button in Jira or Confluence.

Here's what admin.atlassian.com showed:
- AI and Rovo → Agents: the site picker shows "No options", so **Rovo is not active on lorefroge yet**.
- Rovo was only just upgraded to Standard on billing.

The app side looks correct; this is Atlassian provisioning. Next steps:
1. Hard-refresh Jira and check whether the Rovo button and agents have appeared. Then assign LORE-1 to Lore; the assignee picker should list it.
2. If they still haven't appeared, create a fresh developer site at go.atlassian.com/cloud-dev with Rovo, then install there:
   ```bash
   source forge-env.sh
   forge install --site <new-site>.atlassian.net --product jira -e development --non-interactive --confirm-scopes
   ```
   After that, create a project and an issue and assign it to Lore. This takes about 5 minutes.
3. If an agentConnector still won't appear, use the fallback in `CLAUDE.md`: a native `rovo:agent` + `rovo:action`.

## Other open items

- **SSH to EC2 times out.** The security group's port 22 rule is the old IP. Set it to "My IP" in the AWS console.
  - SSH command: `ssh -i ../codegeist-loreforge.pem ubuntu@13.211.20.11`. The key is not in git; get it from Amrith.
  - You need SSH to read logs (`docker compose logs backend` in `/opt/lore`) and to redeploy.
- **Phase 2 (not started):** ingest Apache Kafka data and replace the stub with the real answer.
  - Data: KIPs (cwiki.apache.org), KAFKA issues (issues.apache.org/jira), and apache/kafka `streams/` git history for the last ~3 years.
  - New nodes `KIP` and `JiraIssue`; new edges `REFERENCES`, `SUPERSEDES` and `IMPLEMENTS`.
  - The answer comment has three sections: decision, expert and co-changes. Every claim is linked.
  - Answers come from Cypher; the LLM only phrases them, with a templated fallback. Cache answers per `(cloudId, issue)`.
  - To plug it in, set `app.state.forge_handler` in `forge_api.py`, or replace `stub_answer`.
  - Ask Amrith before running a full LLM extraction.
- **Phase 3:**
  - `jira:adminPage` with a "Create Lore demo project" button that seeds about 20 real Kafka tickets, keeping the KAFKA key and link in each.
  - Issue panel.
  - Test on a brand-new account: install from a link and get an answer in under 2 minutes.
- **Phase 4:** freeze at 12:00 IST Tue 22. Write `SUBMISSION.md`: the Devpost text, judge install instructions and video script.
- **Cut order if late:** panel graph drawing, then co-change, then the Marketplace listing. Never cut source links on every claim, or the judge install instructions.

## How to run things

- **Forge CLI.** Run commands in Git Bash from `lore-forge/`:
  ```bash
  source forge-env.sh   # reads forge_email + atlassian_api from ../.env (not in git)
  forge lint
  forge deploy -e development --non-interactive   # add --approve SYSTEM_USER_CHANGE_RULE if lint asks
  forge install list
  ```
  `forge login` in a separate terminal did not persist credentials here, which is why the env-var approach is used. If you're using your own Atlassian account, put your email and API token in `../.env`. You also need to be in the Developer Space, or Amrith's account has to deploy.
- **Backend tests:**
  ```bash
  cd ../lore/backend
  uv sync
  uv run pytest tests/test_forge_api.py
  ```
- **Redeploy the backend:**
  1. Push to `codegeist-forge`.
  2. Copy the setup script and run it on the server:
     ```bash
     scp -i ../codegeist-loreforge.pem ../lore/deploy/ec2-setup.sh ubuntu@13.211.20.11:~
     ssh -i ../codegeist-loreforge.pem ubuntu@13.211.20.11 "BRANCH=codegeist-forge bash ec2-setup.sh"
     ```
- **Check the backend is live:** `curl https://13-211-20-11.sslip.io/health`

## Secrets (never commit)

- `../.env`: Forge login (`forge_email` and `atlassian_api`).
- `../codegeist-loreforge.pem`: the EC2 SSH key.
- `/opt/lore/.env` on the server: the LLM keys etc. and `FORGE_APP_ID`. It's a copy of the old Lore `.env`.

Get these from Amrith directly, not over git.
