# Lore for Jira: Codegeist 2026 architecture

Dec 19, 2026 · @Amrithesh S Menon · Deadline Dec 23, 2026 1:30 AM IST

## Pitch, category and bonus

Lore becomes a teammate in Jira: assign it a ticket and it comments with the past decision behind it, who really knows that code, and what else breaks if it changes.

- **One-line pain:** “Before you reopen a ticket or a decision, know why it was made and who actually knows the code.”
- **Main category:** Apps for Software Teams. The brief names issue triage that understands what matters, which is exactly this.
- **Bonus prize: Best Agents (Rovo / assignable agents) only.** One submission can win one grand prize and one bonus prize, so entering more bonuses adds nothing. Lore runs as a remote agent through the `rovo:agentConnector` module, which is what that bonus asks for.
- **Not entered:** MCP, Teamwork Graph and Marketplace. Teamwork Graph API is EAP-only and must be installed only in test organisations, so judges couldn’t test it. Marketplace is the fallback bonus if the agent connector fails on Day 1.

**What makes it different from the other “context brain” entries:** the answers come from graph algorithms over real commit and ticket history (decision supersession, real expert vs listed owner, bus factor, co-change impact), not from an LLM summarising search results. Every claim in a Lore comment links to the ticket, PR or commit it came from.

## Architecture

Keep Lore’s Python and FalkorDB backend where it is, and add a small Forge app that registers it in Jira as a remote agent.

*Diagram: Jira talks to Lore only through a thin Forge app (Lore for Jira · Forge middleware in front of the existing Lore service)*

The only new code is the Forge app and two routes on Lore (`/forge/installed` and `/a2a`). Jira sends the assignment or mention to the Forge app, which forwards it with a signed token. Lore checks the token, queries the graph, and posts its comment back through Jira’s REST API.

## Manifest sketch

The Forge app is thin middleware: one agent connector, one remote, one install trigger and one issue panel. Field names below follow the public `rovo:agentConnector` docs; check every key against Atlassian’s remote-agent starter app before deploying, because the module is new.

```yaml
app:
  id: ari:cloud:ecosystem::app/<generated>
  runtime:
    name: nodejs22.x

modules:
  rovo:agentConnector:
    - key: lore-agent
      name: Lore
      description: Knows why things were decided and who really knows the code.
      protocols:
        agent2Agent:
          version: "1.0"
          jsonRpcTransport:
            endpoint: lore-a2a

  trigger:
    - key: lore-install
      events:
        - avi:forge:installed:app
        - avi:forge:upgraded:app
      endpoint: lore-install-endpoint

  jira:issuePanel:
    - key: lore-panel
      title: Lore context
      resource: panel
      resolver:
        function: panel-resolver
      render: native

  function:
    - key: panel-resolver
      handler: index.handler

  endpoint:
    - key: lore-a2a
      remote: lore-remote
      route:
        path: /a2a
    - key: lore-install-endpoint
      remote: lore-remote
      route:
        path: /forge/installed

remotes:
  - key: lore-remote
    baseUrl: https://<your-lore-host>
    operations: [compute, fetch]
    auth:
      appSystemToken:
        enabled: true

permissions:
  scopes:
    - read:jira-work
    - write:jira-work
    - read:jira-user
  external:
    fetch:
      backend:
        - <your-lore-host>

resources:
  - key: panel
    path: src/frontend/index.jsx
```

- **Auth:** Forge sends an Atlassian token to the remote, not your own API key. Lore must verify the Forge Invocation Token (a JWT) on every request and use the app system token it carries to call Jira’s REST API.
- **Multi-tenant:** key every graph and cache by `cloudId` from the install event. Atlassian requires this for any Marketplace listing.

## Data

Use Apache Kafka: its public KAFKA Jira tickets, its KIPs (Kafka Improvement Proposals) as decision records, and the apache/kafka commit history. Scope it to `streams/` over the last three years so ingest finishes in under an hour. Commit messages cite KAFKA-NNNN and KIP-NNN, so the links from decision to ticket to commit are real, not inferred.

- **Judges’ sites:** an admin-page button, “Create Lore demo project”, copies about 20 real Kafka tickets into the judge’s Jira. Lore answers them from the shared Kafka graph, matched by the original KAFKA key.
- **Check first:** confirm Kafka still tracks issues in Jira. If it has moved, pick another Apache project that does.

## Hero demo flow

The video is built around one action a Jira user already knows: assigning a ticket.

1. A developer opens a ticket that asks to change how a module behaves, and assigns it to **Lore**.
2. Within about 30 seconds Lore posts one comment with three parts, each linked to its source:
   - **Already decided?** The earlier decision on this behaviour, whether it was later replaced, and the alternatives that were rejected.
   - **Who really knows this code:** the person with the most recent, sustained changes, shown next to the listed owner when they differ.
   - **What else moves:** modules that usually change together with this one, and the bus factor for each.
3. The developer @mentions Lore in a reply: “why was the old approach dropped?” Lore answers in the thread with the path of evidence.
4. The Lore panel on the ticket shows the same answer as a small graph, with a “show query” toggle.
5. Close: Rovo Chat asks Lore a question across the whole project.

**What judges can do themselves:** install from the link, open the seeded ticket, and assign it to Lore. Graph answers (expert, bus factor, co-change) come from queries, not the LLM, so they still work if the model is slow.

## 3.5-day plan and cut list

Each day ends on a gate; if a gate fails, take the fallback instead of debugging into the night.

| Day | Build | Gate (must be true by night) | If the gate fails |
| --- | --- | --- | --- |
| Sat 19 Dec | Forge CLI, dev site with Rovo on, deploy the remote-agent starter app pointed at a stub `/a2a` on the Lore server | Assigning a ticket to the agent makes the stub post a comment | Switch to a native `rovo:agent` with `action` modules calling Lore; enter the Marketplace bonus instead |
| Sun 20 Dec | Ingest the real project data; Lore’s `/a2a` handler runs the three graph queries and writes the comment | The comment on a real ticket shows a decision, an expert and co-changes, all linked | Drop co-change; ship decision + expert only |
| Mon 21 Dec | @mention replies, the issue panel, judge install link, README | A fresh account can install and get an answer in under 2 minutes | Drop the panel; the comment is the product |
| Tue 22 Dec (until \~23:00) | Feature freeze at noon. Video under 5 minutes, Devpost form, Marketplace submission if time allows | Submitted on Devpost | Submit what works; never miss the 1:30 AM deadline |

**Cut first, in this order:** Rovo Chat close, the issue panel’s graph drawing, co-change, Marketplace listing. **Never cut:** source links on every claim, and the judge install instructions.

## Risks

The biggest risk is the agent connector itself: it is new, and Day 1 exists to prove it works before anything else is built on it.

| Risk | Why it matters | Mitigation |
| --- | --- | --- |
| Agent connector won’t register or call the remote | No assignable agent, no Agents bonus | Day 1 gate; fall back to native `rovo:agent` + actions |
| Rovo not enabled on the dev site or the judges’ site | The agent never appears | Confirm Rovo on your site first; state the requirement at the top of the install instructions |
| LLM quota or latency during judging | Slow or failed answers, as happened with Lore at Graph Hacks | Graph answers are deterministic; the LLM only phrases them; cache answers; pay for a small quota through judging |
| Lore server sleeps or runs out of RAM | First judge request times out | Use at least 2 GB RAM, a health check, and keep it running until results are announced |
| Token handling | Leaking a Jira token is a security failure | Verify the Forge Invocation Token on every call; never log tokens; no secrets in the repo |
| Existing-project rule | Disqualification | Rules allow it only if rebuilt on Forge during the period; say so in the submission and show the new Forge commits |

## Claude Code handoff prompt

Paste this into Claude Code in an empty `lore-forge` folder next to the Lore repo. It covers the whole build through to submission, one gate at a time. Its first task is to copy the plan into `lore-forge/CLAUDE.md`, so a new session can pick up where the last one stopped. Connect the Forge MCP server first, so Claude Code works from current Forge docs instead of guessing:

`claude mcp add --transport http forge https://mcp.atlassian.com/v1/forge/mcp`

```text
You're taking over my Atlassian Codegeist 2026 entry and building it end to end.
Deadline: Tue 22 Dec 2026, 12:00 PM PT (Wed 23 Dec, 1:30 AM IST). Today is Sat 19 Dec.
I want it ready to submit by Tue 22 Dec, 11 PM IST.

## The project
"Lore for Jira". My existing project Lore (github.com/im-Amrith/lore; Python/FastAPI + FalkorDB:
decision lineage and supersession, real expert vs listed owner, bus factor, co-change impact,
cited answers) becomes an assignable agent in Jira. Assign Lore a ticket and within ~30 s it
comments with three sections, every claim linked to its source:
1. Already decided? The earlier decision on this behaviour, whether it was superseded, and the
   rejected alternatives.
2. Who really knows this code: the person with recent, sustained changes, shown next to the
   listed owner when they differ.
3. What else moves: modules that usually change with this one, with each one's bus factor.
@mention Lore in a reply ("why was the old approach dropped?") and it answers in the thread with
the evidence path. A Jira issue panel shows the same answer as a small graph with a "show query"
toggle.
Pitch: "Before you reopen a ticket or a decision, know why it was made and who actually knows
the code."
Category: Apps for Software Teams. Bonus: Best Agents (rovo:agentConnector).

## Hard rules from the hackathon
- It must run on Forge: a manifest, at least one Forge module, integrated with Jira.
- Lore existed before the hackathon. That's allowed only because it's rebuilt on Forge now, so
  keep the Forge work in separate, dated commits that prove it.
- Judges get an installation link and test on their own Jira site. A stranger must get an answer
  in under 2 minutes, without supplying any API key.
- Demo video under 5 minutes, public on YouTube.

## Architecture (ask me before redesigning)
Keep Lore's backend where it runs. Add a thin Forge app in ./lore-forge:
- rovo:agentConnector (key lore-agent, A2A 1.0 over JSON-RPC) -> endpoint -> remote = Lore's
  HTTPS base URL, with appSystemToken enabled.
- trigger on avi:forge:installed:app and avi:forge:upgraded:app -> Lore /forge/installed.
- jira:issuePanel (UI Kit) whose resolver calls Lore.
- jira:adminPage with one button: "Create Lore demo project" (see Data).
- Scopes: read:jira-work, write:jira-work, read:jira-user. Add others only when you prove you
  need them.
In Lore, add lore/forge_api.py with POST /forge/installed, POST /a2a and GET /panel/{issueKey}.
Verify the Forge Invocation Token (JWT) on every request. Call Jira REST with the app system
token it carries. Key every graph, cache and install record by cloudId. Never log tokens;
secrets go only in .env, with their names in .env.example.
Graph answers come from Cypher queries, not the LLM. The LLM only phrases them: if it's slow or
out of quota, post the templated answer anyway. Cache answers per (cloudId, issue).

## Data (real, not a sandbox)
Use Apache Kafka (Apache-2.0): KAFKA issues on issues.apache.org/jira, KIPs on cwiki.apache.org
as decision records, and the apache/kafka git history (commit messages cite KAFKA-NNNN and
KIP-NNN). First check that Kafka still tracks issues in Jira. If it has moved, stop, tell me,
and propose another Apache project that does.
Scope to one area (start with streams/) over about the last 3 years, so ingest finishes in under
an hour. Extend Lore's existing ingest with KIP and Jira nodes and REFERENCES / SUPERSEDES /
IMPLEMENTS edges.
Demo project: the admin-page button creates a Jira project LORE (or reuses it) with about 20 real
Kafka tickets picked because they give good answers. Each keeps its original key and link in
the description. Seed my dev site the same way. Every site answers from the shared Kafka graph,
matched by the original KAFKA key.

## Phases and gates: one phase at a time; stop at each gate and report
Phase 1 (Sat): Use the Forge MCP server for every manifest key and API; don't guess. Run
  forge --version and forge whoami; if I'm not logged in, stop and tell me. Scaffold, get
  forge lint clean. Stub /a2a on Lore so it replies "Lore received KEY-123: <summary read from
  Jira>". Deploy and install on my dev site (Rovo must be on there).
  GATE: assigning a ticket to Lore makes it comment. If that isn't working after about 2 hours,
  stop and tell me. The fallback is a native rovo:agent with rovo:action modules calling Lore,
  entered for the Marketplace bonus instead.
Phase 2 (Sun): Kafka ingest, the three queries inside /a2a, demo-project seeding, answer cache.
  GATE: a real seeded ticket gets a comment with a decision, an expert and co-changes, all
  linked. If co-change is unreliable, drop it.
Phase 3 (Mon): @mention replies, issue panel, admin page, the judge installation link (from the
  developer console's distribution / sharing page), README.
  GATE: a brand-new Atlassian account with Rovo on installs from the link, seeds the demo
  project and gets an answer in under 2 minutes. If time is short, drop the panel; the comment
  is the product.
Phase 4 (Tue, feature freeze 12:00 IST): bug fixes only. Write SUBMISSION.md with:
  - the Devpost description: problem, who it's for, what it does, how it's built, how it meets
    the Forge requirement, evidence for the Best Agents bonus, the existing-project note
  - testing instructions for judges (Rovo requirement first)
  - a shot-by-shot video script under 5 minutes: assign -> comment -> @mention -> panel
  I'll record the video and submit on Devpost myself.
If behind, cut in this order: panel graph drawing, co-change, Marketplace listing.
Never cut: source links on every claim, and the judge install instructions.

## How to work
- Start by reading ../lore (README, CLAUDE.md, ingest and query code; clone it from GitHub if
  it's not there) and the Forge docs. Then write lore-forge/CLAUDE.md with this plan, the
  decisions above and a running status, and keep it current.
- Tests for the token check, the JSON-RPC parsing and each query against a small fixture
  graph. Run them before every deploy.
- Server: check whether Lore's old host is still up. It needs at least 2 GB RAM, HTTPS and a
  health check, and must stay up until results are announced.
- Ask me before anything that costs money, touches production data, or is hard to undo.
- Commit in small steps and push to GitHub when a gate passes. If you hit a login or
  permission prompt, stop and tell me; I'll log in.
- In lore-forge/NOTES.md, record every manifest key you weren't sure of and anything that
  differed from the docs.
- At each gate, report: what works, what doesn't, what you cut, and time left.
```

If the Phase 1 gate fails after about two hours, let it switch to the fallback instead of debugging into the night.

## Sources

- [Codegeist 2026 rules](https://codegeist2026.devpost.com/rules): existing projects, one grand plus one bonus prize, Forge-only requirement
- [rovo:agentConnector module](https://developer.atlassian.com/platform/forge/manifest-reference/modules/rovo-agent-connector/)
- [Integrate remote agents with Jira](https://developer.atlassian.com/platform/forge/remote-agents-in-jira/)
- [Migrate remote agents from A2A 0.3 to 1.0](https://developer.atlassian.com/platform/forge/migrate-remote-agents-in-jira-from-a2a-0.3-to-1.0/)
- [rovo:mcp module](https://developer.atlassian.com/platform/forge/manifest-reference/modules/rovo-mcp/)
- [Teamwork Graph: ways to integrate](https://developer.atlassian.com/platform/teamwork-graph/ways-to-integrate/)
- [Forge MCP Server](https://developer.atlassian.com/platform/forge/forge-mcp/)
