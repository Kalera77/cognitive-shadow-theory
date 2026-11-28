# TLC log summary (sanitized)

Raw TLC logs were moved to the private operations archive because their
banner lines contained absolute local paths and machine metadata.

Publicly citable summaries:

- `ShadowEthicsInvariants`: 225,000 distinct states, depth 22, no error.
- `CognitiveShadow_Model_Small`: 28,800 distinct states, depth 21,
  collision estimate 1.3E-13.
- Full `CognitiveShadow_Model`: historical log had 18,992,160 distinct
  states and collision 1.8E-5 — a bounded check, not a proof.

These are bounded model-checking results, not TLA-level proofs.
