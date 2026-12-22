---
name: team-orchestration
description: Coordinate bounded Codex-only Orca teams with clear roles, disjoint ownership, dependency-aware tasks, and exact-SHA evidence handoffs.
---

# Team orchestration

Use this skill when a repository task benefits from multiple Orca workers or
when the coordinator must supervise parallel investigation, implementation,
QA, review, or memory maintenance. The architecture and rationale are in
[`docs/decisions/0004-multi-agent-orchestration.md`](../../../docs/decisions/0004-multi-agent-orchestration.md).

This skill defines team structure and work contracts. It does not replace:

- [`scrum-team`](../scrum-team/SKILL.md) for prioritization, estimates, sprint
  ceremonies, decision rights, and risk-based QA/reviewer gates;
- [`execution-continuity`](../execution-continuity/SKILL.md) for preflight,
  live GitHub state, checkpoints, and exact artifact recovery;
- [`diagnostic-experiments`](../diagnostic-experiments/SKILL.md) for bounded
  hypotheses, reproductions, and stop rules;
- [`agent-memory-hygiene`](../agent-memory-hygiene/SKILL.md) for deciding where
  durable knowledge belongs and maintaining memory artifacts;
- the installed Orca `orchestration` and `orca-cli` guides for CLI syntax,
  dispatch lifecycle, worker messaging, worktree/terminal operations, and
  platform-specific recovery. Load the matching guide with the Orca executable
  used in the session; do not copy its command reference here.

## Defaults and limits

- The coordinator remains accountable for the complete user request, scope,
  integration, final diff, validation, and report. Delegation does not transfer
  the coordinator's repository preflight or authorization duties.
- Use Codex workers only for Brian's work. Do not start Claude workers. If a
  suitable Codex worker is unavailable, do the work sequentially or ask Brian
  about the constraint; do not silently switch agent families.
- Allow at most **four active agents total**, including the coordinator. Count
  every active worker against the same limit, including workers on different
  worktrees or hosts.
- Delegate only work with a bounded deliverable, named owner, and useful
  handoff. Keep dependent stages sequential; run independent branches in
  parallel only when their write sets do not overlap.
- Do not create persistent agents or store conversation transcripts as project
  memory. Use the current task/dispatch for ephemeral work and repository
  artifacts for durable results.
- Follow the repository's one-functional-PR limit, branch and state ownership,
  safety rules, and authorization policy. Delegation never authorizes a second
  functional PR, a merge, or another external mutation.

## Roles and accountability

These roles describe responsibilities, not independent human review. One
coordinator may fill several roles. A worker's role must be explicit in its
brief. See [`references/roles-and-task-brief.md`](references/roles-and-task-brief.md)
for role boundaries and the required brief fields.

| Role | Owns | Must hand off |
|---|---|---|
| Coordinator / PM | User intent, priority, scope, DAG, assignments, decisions, integration, and final status. Confirms authority and exact base/head. | Task map, decision log, integrated diff, unresolved questions, and final evidence. |
| Investigator | Read-only discovery, prior-art search, candidate root causes/options, and smallest discriminating reproduction proposal. | Sources and exact SHAs, observed facts versus hypotheses, recommendation, risks, and next experiment. |
| Implementer | The assigned disjoint write set and acceptance criteria. | Changed paths, rationale, exact resulting SHA/tree, validation actually run, and remaining gaps. |
| QA | Observable acceptance criteria and risk-appropriate validation, independently of the implementer's summary. | PASS, FAIL, or BLOCKED, with commands, fixtures, exact SHA, run/event, actual results, and unverified items. |
| Reviewer | Independent review of the complete current diff against scope, conventions, architecture, and evidence. | APPROVE or REQUEST CHANGES, with severity, file/line references, and exact reviewed SHA. |
| Memory steward | Placement and concise persistence of reusable lessons after the owning task is settled. | Updated owning skill, ADR, incident, or monthly log reference and a check for stale/conflicting guidance. |

QA and Reviewer are separate gates when required by `scrum-team`; separate
dispatches do not imply separate people or human independence. For substantial
multi-agent work, assign each gate to a different Codex agent when capacity and
the risk gate allow it. The reviewer must inspect the complete final diff, not
just another agent's summary. Do not require a separate role dispatch for
trivial work when the Scrum risk table permits self-review.

## Plan a dependency graph

1. Complete the mandatory preflight in `AGENTS.md` and execution continuity
   before dispatch. Resolve the base branch and exact base SHA, current worktree,
   live issue/PR state, and allowed paths. Give all agents the relevant sources.
2. Break the outcome into small deliverables with acceptance checks. Create a
   directed acyclic graph (DAG): each node names its owner, inputs, output,
   acceptance check, and dependencies. Keep discovery before dependent design;
   implementation before QA/review; and integration before final verification.
3. Assign disjoint write sets. Two agents may read the same files, but only one
   may edit a given path at a time. If paths overlap, serialize the work or have
   one owner integrate the edits. Do not ask agents to independently solve the
   same implementation as parallel throughput work.
4. Keep the active roster within four agents including the coordinator. Start
   only nodes whose dependencies are complete. Reuse a settled dispatch for a
   legitimate follow-up in the same work when the Orca guide permits; do not
   keep idle agents counted as active or create standing agents.
5. Track each node as blocked, ready, active, or complete with its artifact and
   evidence pointer. A failed dependency blocks its descendants. Replan after
   changed scope or new evidence instead of letting workers continue against a
   stale brief.

For tiny tasks, skip the DAG and use one owner. For medium or high-risk work,
retain the DAG in the task/PR description so ownership and dependencies are
reviewable.

## Self-contained task briefs and handoffs

Every assignment must stand on its own; a worker cannot see coordinator chat
unless it is copied into the brief. Use the template in
[`references/roles-and-task-brief.md`](references/roles-and-task-brief.md).
Include the user's outcome, role, exact repository/branch/base SHA, relevant
findings and links, allowed and forbidden paths, dependencies, acceptance
criteria, expected artifact, and evidence format. State whether the assignment
is read-only or permits edits. Never imply write permission outside its named
paths.

Workers must discover and read `AGENTS.md` plus applicable skills themselves
before acting. Point to likely skills in the brief, but do not make the brief
the sole source of policy. Workers report which skills they applied and use
their procedures. They follow repository preflight, safety, testing, and
authorization rules even if the coordinator omitted a reminder.

Each handoff names the exact artifact identity: repository, branch/worktree,
base SHA, resulting commit SHA if one exists, and changed paths. Report the
actual evidence status as passed, failed, pending, unavailable, not run,
mocked, or unverified. Include exact commands and test/run IDs and event when
available. A worker's green result applies only to the SHA it actually tested.
Do not infer that another worker's later edits are covered; rerun affected
checks after integration.

The coordinator checks the handoff against the shared worktree and live state,
resolves conflicts, re-reads the final full diff, and validates the integrated
head. A completion message without artifact identity and evidence is not a
completed handoff. Use the installed Orca guides for asking, steering,
receiving, and closing dispatches; do not poll with ad hoc scripts.

## Durable discoveries

If work reveals a reusable process, root cause, or constraint, the memory
steward first finds its owning skill or canonical record under
`agent-memory-hygiene`. Update that owner in a separately reviewable change
when required by state ownership; do not create a competing skill or preserve a
transcript. Link the source issue, PR, run, or exact commit where useful, label
uncertainty, and keep state/worklog changes in their required docs-only PR.
Routine findings and task status belong in the task/PR, not permanent memory.

## Completion

The coordinator reports the outcome, changed paths, exact final base/head,
validation statuses, unresolved blockers, and any follow-up owner. Finish only
when every required DAG node and repository gate is complete or explicitly
blocked; never represent a worker's partial result as the team's final result.
