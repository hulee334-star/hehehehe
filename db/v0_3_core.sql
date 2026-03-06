-- Minkyeong OS v0.3 core DDL
-- PostgreSQL 14+

BEGIN;

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Events with idempotency and partitioning-ready layout
CREATE TABLE IF NOT EXISTS events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  agent_id TEXT NOT NULL,
  event_type TEXT NOT NULL,
  ts TIMESTAMPTZ NOT NULL DEFAULT now(),
  payload JSONB NOT NULL,
  idempotency_key TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
) PARTITION BY RANGE (ts);

-- Example monthly partition bootstrap (automate with scheduler)
CREATE TABLE IF NOT EXISTS events_2026_01 PARTITION OF events
FOR VALUES FROM ('2026-01-01') TO ('2026-02-01');

ALTER TABLE events
  ADD CONSTRAINT events_idempotency_key_uniq UNIQUE (idempotency_key);

CREATE INDEX IF NOT EXISTS idx_events_agent_ts ON events (agent_id, ts DESC);
CREATE INDEX IF NOT EXISTS idx_events_type_ts ON events (event_type, ts DESC);

-- World facts with uniqueness by type/provider/query/time bucket
CREATE TABLE IF NOT EXISTS world_facts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  type TEXT NOT NULL,
  provider TEXT NOT NULL,
  query_hash TEXT NOT NULL,
  time_bucket TIMESTAMPTZ NOT NULL,
  grade TEXT NOT NULL CHECK (grade IN ('E0', 'E1', 'E2', 'E3')),
  value JSONB NOT NULL,
  expires_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (type, provider, query_hash, time_bucket)
);

CREATE INDEX IF NOT EXISTS idx_world_facts_lookup
ON world_facts (type, query_hash, time_bucket DESC);

-- Captured LLM calls for replay determinism
CREATE TABLE IF NOT EXISTS llm_runs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  run_mode TEXT NOT NULL CHECK (run_mode IN ('content_plan', 'style_render', 'tool_scoring')),
  model_name TEXT NOT NULL,
  prompt_hash TEXT NOT NULL,
  input JSONB NOT NULL,
  output JSONB NOT NULL,
  schema_valid BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_llm_runs_prompt_hash ON llm_runs (prompt_hash);
CREATE INDEX IF NOT EXISTS idx_llm_runs_created_at ON llm_runs (created_at DESC);

-- Claims table linked to events and LLM run
CREATE TABLE IF NOT EXISTS claims (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id UUID NOT NULL REFERENCES events(id) ON DELETE CASCADE,
  llm_run_id UUID REFERENCES llm_runs(id),
  text TEXT NOT NULL,
  grade TEXT NOT NULL CHECK (grade IN ('E0', 'E1', 'E2', 'E3')),
  compat_score NUMERIC(4,3) NOT NULL CHECK (compat_score >= 0 AND compat_score <= 1),
  recall_decision TEXT NOT NULL CHECK (recall_decision IN ('recall', 'abstain', 'confirm')),
  assertive_allowed BOOLEAN NOT NULL DEFAULT false,
  evidence JSONB NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_claims_event_id ON claims (event_id);
CREATE INDEX IF NOT EXISTS idx_claims_grade ON claims (grade);
CREATE INDEX IF NOT EXISTS idx_claims_recall_decision ON claims (recall_decision);

-- Daily quality metrics for KPI gating and release decisions
CREATE TABLE IF NOT EXISTS quality_metrics_daily (
  metric_date DATE NOT NULL,
  environment TEXT NOT NULL,
  wrong_recall_rate NUMERIC(7,6) NOT NULL CHECK (wrong_recall_rate >= 0 AND wrong_recall_rate <= 1),
  evidence_coverage_rate NUMERIC(7,6) NOT NULL CHECK (evidence_coverage_rate >= 0 AND evidence_coverage_rate <= 1),
  expired_fact_claim_rate NUMERIC(7,6) NOT NULL CHECK (expired_fact_claim_rate >= 0 AND expired_fact_claim_rate <= 1),
  abstain_correctness_rate NUMERIC(7,6) NOT NULL CHECK (abstain_correctness_rate >= 0 AND abstain_correctness_rate <= 1),
  tone_mismatch_rate NUMERIC(7,6) NOT NULL CHECK (tone_mismatch_rate >= 0 AND tone_mismatch_rate <= 1),
  sample_size INTEGER NOT NULL CHECK (sample_size >= 0),
  generated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (metric_date, environment)
);

-- Recall audit log for quality improvement loops
CREATE TABLE IF NOT EXISTS memory_recall_audit (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id UUID NOT NULL REFERENCES events(id) ON DELETE CASCADE,
  context_id UUID NOT NULL,
  decision TEXT NOT NULL CHECK (decision IN ('recall', 'abstain', 'confirm')),
  top_candidate_ids UUID[] NOT NULL,
  top_scores NUMERIC(4,3)[] NOT NULL,
  threshold NUMERIC(4,3) NOT NULL,
  delta NUMERIC(4,3) NOT NULL,
  risk_blocked BOOLEAN NOT NULL DEFAULT false,
  user_feedback TEXT CHECK (user_feedback IN ('positive', 'negative', 'none')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_recall_audit_created_at ON memory_recall_audit (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_recall_audit_decision ON memory_recall_audit (decision);

COMMIT;
