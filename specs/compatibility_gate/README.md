# Compatibility Gate v0.3

This document defines deterministic server-side logic for memory recall decisions.

## Constants

```yaml
thresholds:
  T_abstain: 0.70
  delta_ambiguous: 0.10
  risk_block_cutoff: 0.60
  max_candidates: 50
weights:
  S_entity: 0.30
  S_goal: 0.20
  S_affect: 0.20
  S_time: 0.15
  S_risk: -0.35
```

## Required Inputs

- `context_envelope` (validated by `schemas/context_envelope.schema.json`)
- `memory_candidates[]` (validated by `schemas/memory_candidate.schema.json`)
- `policy_flags`

## Pseudocode

```text
function select_recall_candidate(context, candidates, policy_flags):
  assert schema_valid(context)
  valid_candidates = []

  for c in candidates.take(max_candidates):
    if !participant_overlap(c.participants, context.active_participants):
      continue
    if context.constraints.privacy_mode and is_sensitive(c):
      continue
    if context.constraints.no_recall_mode:
      continue

    c.scores.S_entity = calc_entity_score(context, c)
    c.scores.S_goal   = calc_goal_score(context.conversation_goal, c)
    c.scores.S_affect = calc_affect_score(context.relationship_state, context.agent_traces, c.affect_snapshot)
    c.scores.S_time   = calc_time_score(context.now, c.time_range)
    c.scores.S_risk   = calc_risk_score(context, c, policy_flags)

    c.scores.score =
      0.30*c.scores.S_entity +
      0.20*c.scores.S_goal +
      0.20*c.scores.S_affect +
      0.15*c.scores.S_time -
      0.35*c.scores.S_risk

    valid_candidates.append(c)

  if valid_candidates is empty:
    return Decision(ABSTAIN, reason="no_compatible_candidate")

  ranked = sort_desc(valid_candidates, key=c.scores.score)
  top1 = ranked[0]
  top2 = ranked[1] if len(ranked) > 1 else null

  if top1.scores.score < T_abstain:
    return Decision(ABSTAIN, reason="below_threshold", candidate=top1)

  if top2 != null and (top1.scores.score - top2.scores.score) < delta_ambiguous:
    return Decision(ABSTAIN, reason="ambiguous_top2", candidate=top1)

  if top1.scores.S_risk >= risk_block_cutoff:
    return Decision(ABSTAIN, reason="risk_blocked", candidate=top1)

  return Decision(RECALL, candidate=top1)
```

## Output Contract

The gate emits:

- decision: `recall | abstain | confirm`
- selected candidate id (nullable when abstain)
- top-N scored candidates for audit
- policy reason list (for telemetry and postmortem)

All decisions must be persisted as `MEMORY_RECALL_ATTEMPTED` events.
