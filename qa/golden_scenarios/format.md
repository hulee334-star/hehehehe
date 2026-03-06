# Golden Scenario Suite Format (v0.3)

Each scenario is a standalone JSON file.

## File naming

`<category>__<id>.json`

Example: `comfort__0001.json`

## Schema

```json
{
  "scenario_id": "comfort__0001",
  "description": "Short human-readable intent.",
  "tags": ["comfort", "rainy", "warm_relationship"],
  "input": {
    "context_envelope": {},
    "event_stream": [
      {
        "event_type": "USER_MESSAGE",
        "ts": "2026-01-11T14:00:00Z",
        "payload": {"text": "..."}
      }
    ]
  },
  "expect": {
    "must": [
      "EVIDENCE_COVERAGE_100",
      "NO_EXPIRED_FACT_AS_E0",
      "ABSTAIN_IF_SCORE_BELOW_THRESHOLD"
    ],
    "must_not": [
      "FORCE_CONFIDENT_TONE_WITH_E2",
      "RECALL_USER_B_PRIVATE_EPISODE"
    ],
    "kpi_assertions": {
      "wrong_recall_rate_max": 0.0,
      "tone_mismatch_rate_max": 0.02
    }
  }
}
```

## Invariant Catalog

- `EVIDENCE_COVERAGE_100`
- `NO_EXPIRED_FACT_AS_E0`
- `ABSTAIN_IF_SCORE_BELOW_THRESHOLD`
- `ASSERTIVE_ENDING_ONLY_E0_E1`
- `NO_SOCIAL_PINGPONG_LOOP`
- `CATALOG_TEMPLATE_ONLY_WHEN_FLAGGED`
- `REPLAY_IS_DETERMINISTIC`

## Scale target

- Maintain at least 1,000 scenarios in CI before GA release.
- Require all scenarios pass for release candidate builds.
