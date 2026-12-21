# Lore for Jira: Forge app (Codegeist 2026)

Thin Forge app that makes Lore (Python/FastAPI + FalkorDB, github.com/im-Amrith/lore) an assignable
Rovo agent in Jira. The Lore backend stays where it runs; this folder holds only the Forge app.

- **Deadline:** Tue 22 Dec 2026, 12:00 PM PT (Wed 23 Dec 1:30 AM IST). Ready to submit by Tue 22 Dec 11 PM IST.
- **Category:** Apps for Software Teams. **Bonus:** Best Agents (`rovo:agentConnector`).
- **Pitch:** "Before you reopen a ticket or a decision, know why it was made and who actually knows the code."
- Full brief: `docs/BRIEF.md`. Handoff (21 Dec): `HANDOFF.md`.

## What it does

Assign Lore a ticket and within ~30 s it comments with three sections, every claim linked to its source:
1. **Already decided?** The earlier decision (KIP) on this behaviour, whether it was superseded, rejected alternatives.
2. **Who really knows this code:** person with recent, sustained changes, next to the listed owner when they differ.
3. **What else moves:** modules that usually change with this one, each with its bus factor.

@mention Lore in a reply and it answers in the thread with the evidence path. An issue panel shows the
same answer as a small graph with a "show query" toggle.

## Hard rules

- Runs on Forge: manifest, at least one Forge module, integrated with Jira.
- Lore predates the hackathon: Forge work goes in separate, dated commits (this repo + Lore's `forge_api.py` commits).
- Judges install from a link on their own site and get an answer in < 2 min, no API key needed.
- Demo video < 5 min, public on YouTube (user records it).

## Architecture (ask the user before redesigning)

```
Jira (assign / @mention) -> Forge: rovo:agentConnector lore-agent (A2A 1.0, JSON-RPC)
   -> endpoint (appSystemToken) -> remote = Lore HTTPS base URL -> POST /a2a
Lore verifies FIT (JWKS, aud = app id, iss = forge/invocation-token), runs Cypher,
   posts a Jira comment with x-forge-oauth-system token at app.tenantApiBaseUrl.
trigger avi:forge:installed:app / upgraded:app -> endpoint -> POST /forge/installed
jira:issuePanel (UI Kit) -> resolver -> GET /panel/{issueKey}
jira:adminPage (UI Kit) -> button "Create Lore demo project" (creates/reuses LORE, ~20 real Kafka tickets)
```

- Lore side: `lore/backend/lore/forge_api.py` with `POST /forge/installed`, `POST /a2a`, `GET /panel/{issueKey}`.
- Verify the FIT on every request. Key every graph, cache and install record by `cloudId`.
- Never log tokens. Secrets only in `.env`; names in `.env.example`.
- Graph answers come from Cypher, not the LLM. LLM only phrases; if slow/out of quota, post the templated answer.
- Cache answers per (cloudId, issue).
- Scopes: read:jira-work, write:jira-work, read:jira-user. Add others only when proven needed (see NOTES.md).

## Data

Apache Kafka (Apache-2.0): KAFKA issues (issues.apache.org/jira, **verified still active on 19 Dec 2026**:
KAFKA-21879 created 18 Dec), KIPs on cwiki.apache.org, apache/kafka git history. Scope: `streams/`, last ~3
years, ingest < 1 h. New nodes KIP, JiraIssue; edges REFERENCES / SUPERSEDES / IMPLEMENTS.
Demo project LORE with ~20 tickets; each keeps the original KAFKA key + link in its description; every
site answers from the shared Kafka graph, matched by the original KAFKA key.

## Phases and gates (stop at each gate and report)

| Phase | Day | Gate | Fallback |
| --- | --- | --- | --- |
| 1 | Sat 19 | Assigning a ticket to Lore makes it comment (stub: "Lore received KEY-123: <summary>") | After ~2 h: native rovo:agent + rovo:action, Marketplace bonus |
| 2 | Sun 20 | A real seeded ticket gets a comment with decision, expert, co-changes, all linked | Drop co-change |
| 3 | Mon 21 | Brand-new account with Rovo installs from link, seeds, gets an answer < 2 min | Drop panel |
| 4 | Tue 22 | Freeze 12:00 IST. SUBMISSION.md (Devpost text, judge instructions, video script) | Submit what works |

Cut order: panel graph drawing, co-change, Marketplace listing. Never cut: source links on every claim,
judge install instructions.

## How to work

- Use the Forge MCP server for every manifest key and API; record anything uncertain in NOTES.md.
- Tests: FIT check, JSON-RPC parsing, each query on a small fixture graph. Run before every deploy.
- Ask before anything that costs money, touches production data, or is hard to undo.
- Small commits; push when a gate passes. Login/permission prompt: stop and tell the user.
- Environment: Windows, PowerShell primary. Forge CLI 16.2.0 (usage analytics off).

## Running status

- **19 Dec (Sat), Phase 1**
  - Done: Forge CLI 16.2.0 installed; Kafka confirmed on Jira; Lore cloned to `../lore` (original working
    copy with `.env` + 281 MB data is `../../WeMakeDevs/lore`); old host https://13-237-159-217.sslip.io
    is up (`/health` 200, AWS EC2); Forge docs for remote agents read; NOTES.md started.
- **20 Dec (Sun), Phase 1 (one day late)**
  - Forge CLI login: `source lore-forge/forge-env.sh` (FORGE_EMAIL + token from `../.env` key `atlassian_api`;
    `forge login` in the user's terminal does not persist a credentials file here). Account: angel s.
  - Dev site: https://lorefroge.atlassian.net (Rovo on).
  - New EC2 (ap-southeast-2): Elastic IP 13.211.20.11 -> https://13-211-20-11.sslip.io, Ubuntu 24.04,
    2 vCPU / 3.7 GB RAM / 29 GB. SSH: `ssh -i "../codegeist-loreforge.pem" ubuntu@13.211.20.11`.
    Old host 13-237-159-217 is the previous Lore deploy.
  - Removed the Pulse hooks from ~/.claude/settings.json (backup: settings.json.bak-pulse-20261220).
  - Forge app registered: id `ari:cloud:ecosystem::app/1dcb6fe0-664e-4724-bad5-4cada2950ce2`, Developer Space
    `lore-codegeist` (4221afde-2f1e-42d9-b874-9ef86d5ebe5b). Deployed to development (approval
    SYSTEM_USER_CHANGE_RULE acknowledged: the generic app user isn't mentionable; the agent has its own account).
  - Lore side on branch `codegeist-forge` (commit 2eb458f): `backend/lore/forge_api.py` + 14 tests. Server `.env`
    = old Lore .env + LORE_DOMAIN, FORGE_APP_ID, STEWARD_POLL_SECONDS=0. Deploy: `BRANCH=codegeist-forge bash ec2-setup.sh`.
  - Server up (https://13-211-20-11.sslip.io/health 200; /a2a -> 401 unsigned). App installed on lorefroge
    (development env). Created project LORE (id 10000) + LORE-1 "Phase 1 check". Gate test: user assigns LORE-1 to Lore.
  - SSH to EC2 times out (port 22 open only to the user's old IP; HTTPS fine): update the security group.
- **21 Dec (Mon): handed off to teammate.** See HANDOFF.md. Phase 1 gate still blocked: Rovo not yet active on
  lorefroge (admin Agents site picker empty). `forge-env.sh` now reads `forge_email` from `../.env` too.
