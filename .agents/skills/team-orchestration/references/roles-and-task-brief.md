# Role boundaries and task brief

This reference supports [`team-orchestration`](../SKILL.md). It defines
deliverables and a copyable assignment format; it does not replace Scrum
decision rights or Orca's dispatch commands.

## Role boundaries

| Role | In scope | Out of scope |
|---|---|---|
| Coordinator / PM | Convert the request into acceptance criteria; complete preflight; choose task boundaries, owners, and order; resolve cross-agent decisions; integrate and report. | Delegating final accountability, product authority, or repository safeguards. |
| Investigator | Search the exact code/docs/history and live artifacts assigned; distinguish confirmed facts from hypotheses; recommend the smallest useful next step. | Editing unless the brief explicitly grants a disjoint write set; presenting an untested theory as root cause. |
| Implementer | Make the smallest change within owned paths; follow local skills; run assigned validation; update the owning procedure when durable knowledge is part of scope. | Changing shared/unowned files, widening acceptance criteria, or declaring independent QA/review complete. |
| QA | Map acceptance criteria to observable checks; inspect fixtures and exact artifacts; run the agreed suite and report result with limits. | Treating syntax, mocks, or startup as proof of an unexercised user path; changing implementation to make a check pass without an agreed handoff. |
| Reviewer | Re-fetch and inspect the complete current diff and evidence; check correctness, scope, safety, maintainability, and policy interactions. | Approving a stale SHA or relying on implementer/QA conclusions without inspecting their evidence. |
| Memory steward | Identify the right existing skill, ADR, incident, or monthly log; make concise updates and check links/consistency. | Storing chat transcripts, duplicating canonical history, or editing `AGENT_STATE.md`/worklogs on a functional branch. |

One agent can own more than one role. Record the role combination. QA and
Reviewer remain distinct checks when the Scrum risk policy requires both; the
same model may perform them, but must make separate evidence-based passes and
must not claim human independence.

## Copyable task brief

```text
Outcome:
Role:
Repository and worktree:
Branch and exact base SHA:
Relevant issue/PR/source findings (links and exact SHAs):
Dependencies and upstream DAG nodes:
Allowed paths / write set:
Forbidden paths and other safety constraints:
Applicable skills to discover and read:
Acceptance criteria:
Expected artifact:
Validation to run (or read-only evidence to gather):
Handoff fields:
  - observed result and status (passed/failed/pending/unavailable/not run/mocked/unverified)
  - exact branch, base SHA, resulting SHA/tree, and changed paths
  - commands, fixtures, workflow IDs/events, and evidence links
  - unresolved questions, risks, and next owner
```

Keep all fields concrete. If a field does not apply, say why. Include enough
user intent and repository constraints that the worker can act without access
to coordinator chat. A read-only investigation must say so. An edit assignment
must name every owned path and explain how it depends on adjacent work.

## Handoff checkpoints

- **Investigator → coordinator:** cite sources, observed facts, hypotheses,
  rejected approaches, and the proposed discriminating action. No fix is
  authorized by an investigation result alone.
- **Implementer → QA/reviewer:** identify exact resulting SHA/tree and paths;
  list changes, validation run, failures, and known gaps. QA/reviewer start from
  that artifact, not from an assumed shared narrative.
- **QA → coordinator:** one explicit PASS, FAIL, or BLOCKED result per
  criterion, with exact-SHA evidence and any unverified requirement.
- **Reviewer → coordinator:** one explicit APPROVE or REQUEST CHANGES result
  against the full current diff SHA, with actionable findings and severity.
- **Memory steward → coordinator:** identify the canonical owner changed,
  explain why the discovery is reusable, and report link/budget/consistency
  checks. Keep durable memory separate from routine task status.
