> **Example artifact** — fictional; in a real project this lives at the same path under the workspace.

# T02 — Password hashing service

- **Plan section:** §Services
- **Dependencies:** none
- **Files:** `src/auth/password_hasher.*`
- **Model:** `opus`, a mistake in hashing is a security hole
- **Effort:** `medium`, the plan settles the interface and the rules

## Acceptance Criteria
Hash/verify round-trip works; verification is constant-time; passwords under 10 chars rejected before hashing.

## Testing
Unit tests for round-trip, wrong-password rejection, and length rejection.

## Completion notes
Done 2026-07-30 — implemented per plan; 6 unit tests pass.
