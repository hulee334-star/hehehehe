# hehehehe

Minkyeong OS v0.3 implementation artifacts for a production-grade AI chatbot architecture.

## Included v0.3 contracts

- JSON Schemas (`schemas/`)
  - `claims.schema.json`
  - `memory_candidate.schema.json`
  - `context_envelope.schema.json`
  - `llm_tool_output.schema.json`
- Database DDL (`db/v0_3_core.sql`)
  - Event idempotency key uniqueness
  - Range-partitioned events
  - World facts uniqueness by `(type, provider, query_hash, time_bucket)`
  - LLM run capture table for replay determinism
  - Daily quality metrics table
- Compatibility gate spec (`specs/compatibility_gate/README.md`)
  - Scoring equation
  - Abstain-first thresholding and ambiguity/risk blocks
- Golden scenario suite format (`qa/golden_scenarios/format.md`)
  - CI-ready scenario JSON contract
  - Example scenarios in `qa/golden_scenarios/examples/`

## Operational intent

This repository encodes the v0.3 principle:

> If accuracy is uncertain, abstain instead of guessing.

Design priorities:

1. Memory precision over aggressive recall.
2. Two-pass generation (content plan first, style render second).
3. Deterministic replay through captured LLM outputs.
4. Release gates based on quality KPIs (WrongRecallRate, EvidenceCoverageRate, etc.).

## Suggested next implementation steps

1. Wire schema validation in API and job workers.
2. Apply DDL migrations to Railway Postgres.
3. Connect Pinecone memory retrieval outputs to `memory_candidate` schema.
4. Build CI checks for invariant assertions from golden scenarios.
5. Ship high-risk recall features behind flags with canary rollout.
