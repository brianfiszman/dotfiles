# ADR 0004 — Bounded Codex team orchestration

- **Status:** Accepted
- **Date:** 2026-12-22
- **Scope:** Repository work coordinated through Orca

## Context

The repository already defines Scrum responsibilities and quality gates,
mandatory execution preflight, diagnostic stop rules, memory ownership, and
Orca's command mechanics. Multi-agent tasks still need a repository-level
contract for splitting work: unclear ownership can create overlapping edits,
workers can act on incomplete context, and results can be reported without the
exact artifact and evidence needed to integrate them. Copying the full Orca
command guide or the existing specialist procedures would create competing
sources of truth.

## Decision

- Add a focused team-orchestration skill for team structure, task briefs,
  disjoint ownership, dependency order, and exact-artifact handoffs. Link it
  from `AGENTS.md`.
- Keep the coordinator accountable for scope, preflight, integration, final
  verification, authorization, and reporting. Use coordinator/PM, investigator,
  implementer, QA, reviewer, and memory steward responsibilities; roles may be
  combined when risk gates permit.
- Cap the active team at four agents total, counting the coordinator. Permit
  parallel execution only for ready DAG nodes with disjoint write sets. Serialize
  overlapping work and block descendants when a dependency fails.
- Require self-contained task briefs and report exact repository, branch,
  base/result SHA, changed paths, validation command, outcome, and remaining
  uncertainty at each handoff. Applicable skills remain discoverable and
  binding for every worker.
- Use Codex agents only for Brian's work. Do not create persistent agents or
  save conversation transcripts as memory.
- Route role gates to `scrum-team`, recovery and artifact identity to
  `execution-continuity`, experiments to `diagnostic-experiments`, durable
  record placement to `agent-memory-hygiene`, and Orca commands to the installed
  version-matched `orchestration` and `orca-cli` guides.

## Consequences

- Parallelism is bounded by ownership and evidence, rather than by the number of
  tasks that can be dispatched.
- The coordinator remains responsible for reconciling shared-worktree changes
  and rerunning affected checks on the integrated final SHA.
- QA and reviewer passes are evidence-based but do not imply independent human
  review. Risk-based gates continue to come from the Scrum skill.
- Durable lessons update their existing canonical owner. No transcript archive,
  standing agent, or competing memory system is introduced.

## Validation expectations

For documentation changes, check internal paths, the skill line budget,
consistency with linked specialist skills, scope, and the complete diff. For
tasks that use the model, verify DAG ownership and evidence against the exact
integrated SHA; do not treat a dispatch completion as proof of acceptance.
