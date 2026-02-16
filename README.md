# ValidationRank

A Stacks blockchain smart contract for measuring and managing identity validation provider reputation scores. ValidationRank tracks verification accuracy, regulatory compliance, and false positive rates with audited baseline comparisons and score locking mechanisms.

## Overview

ValidationRank provides a transparent, on-chain reputation system for identity validation providers. The contract enables providers to register, track verification metrics, and establish audited performance baselines. Audit authorities can lock scores during investigations and set industry-standard benchmarks for comparison.

## Features

- **Provider Registration**: Identity validation providers can register with unique identifiers and tracking information
- **Multi-Dimensional Scoring**: Tracks three key metrics:
  - Verification Accuracy (0-100%)
  - Regulatory Compliance (0-100%)
  - False Positive Rate (0-100%)
- **Verification Event Recording**: Providers can record successful and failed verification attempts
- **Audited Baseline Comparisons**: Audit authorities establish baseline performance standards for comparison
- **Score Locking**: Time-based locks prevent score manipulation during audits or investigations
- **Weighted Reputation Calculation**: Composite reputation score calculated from weighted metrics
- **Access Control**: Multi-level authorization system for providers, audit authorities, and contract owner
- **Performance Tracking**: Comprehensive verification statistics including total, successful, and failed verifications

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Score Precision**: 0-10000 (representing 0.00% to 100.00% with two decimal places)
- **Reputation Weights**:
  - Verification Accuracy: 40%
  - Regulatory Compliance: 35%
  - False Positive Rate: 25% (inverted)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (optional, for TypeScript testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ValidationRank
```

2. Navigate to the contract directory:
```bash
cd ValidationRank_contract
```

3. Install dependencies (optional):
```bash
npm install
```

4. Run Clarinet checks:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Registering a Provider

```clarity
;; Register as a validation provider
(contract-call? .ValidationRank register-provider "Acme Validation Services")
;; Returns: (ok u1) - provider ID
```

### Recording Verifications

```clarity
;; Record a successful verification
(contract-call? .ValidationRank record-verification u1 true)

;; Record a failed verification
(contract-call? .ValidationRank record-verification u1 false)
```

### Updating Provider Scores

```clarity
;; Update scores (provider or audit authority only)
;; Scores are in basis points: 9500 = 95.00%
(contract-call? .ValidationRank update-scores
    u1          ;; provider-id
    u9500       ;; verification-accuracy: 95.00%
    u9800       ;; regulatory-compliance: 98.00%
    u250        ;; false-positive-rate: 2.50%
)
```

### Setting Audited Baselines

```clarity
;; Audit authority sets baseline standards
(contract-call? .ValidationRank set-audited-baseline
    u1          ;; provider-id
    u9000       ;; baseline-accuracy: 90.00%
    u9500       ;; baseline-compliance: 95.00%
    u500        ;; baseline-false-positive: 5.00%
    "Q1 2026 industry audit - meets standards"
)
```

### Locking Scores

```clarity
;; Lock scores for 144 blocks (approximately 1 day)
(contract-call? .ValidationRank lock-scores
    u1          ;; provider-id
    "Under regulatory investigation"
    u144        ;; lock-duration in blocks
)

;; Unlock scores after investigation
(contract-call? .ValidationRank unlock-scores u1)
```

### Querying Provider Information

```clarity
;; Get provider details
(contract-call? .ValidationRank get-provider u1)

;; Get provider ID by address
(contract-call? .ValidationRank get-provider-id 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get current scores
(contract-call? .ValidationRank get-provider-scores u1)

;; Get overall reputation score (weighted)
(contract-call? .ValidationRank get-reputation-score u1)

;; Compare to baseline
(contract-call? .ValidationRank get-baseline-comparison u1)

;; Check lock status
(contract-call? .ValidationRank is-provider-locked u1)
```

## Contract Functions Documentation

### Public Functions

#### register-provider
Registers a new identity validation provider.

**Parameters:**
- `name` (string-ascii 50): Provider name

**Returns:** `(ok uint)` - Provider ID

**Access:** Any principal (self-registration)

---

#### update-scores
Updates verification metrics for a provider.

**Parameters:**
- `provider-id` (uint): Provider identifier
- `verification-accuracy` (uint): Accuracy score (0-10000)
- `regulatory-compliance` (uint): Compliance score (0-10000)
- `false-positive-rate` (uint): False positive rate (0-10000)

**Returns:** `(ok bool)`

**Access:** Provider owner or audit authority

**Errors:**
- `err-not-found`: Provider does not exist
- `err-locked`: Scores are currently locked
- `err-unauthorized`: Caller is not authorized
- `err-invalid-score`: Score outside valid range

---

#### record-verification
Records a verification event and updates statistics.

**Parameters:**
- `provider-id` (uint): Provider identifier
- `success` (bool): Whether verification was successful

**Returns:** `(ok bool)`

**Access:** Provider owner only

**Errors:**
- `err-not-found`: Provider does not exist
- `err-locked`: Scores are currently locked
- `err-unauthorized`: Caller is not the provider

---

#### set-audited-baseline
Establishes audited baseline performance standards.

**Parameters:**
- `provider-id` (uint): Provider identifier
- `baseline-accuracy` (uint): Baseline accuracy (0-10000)
- `baseline-compliance` (uint): Baseline compliance (0-10000)
- `baseline-false-positive` (uint): Baseline false positive rate (0-10000)
- `audit-notes` (string-ascii 200): Audit description

**Returns:** `(ok bool)`

**Access:** Audit authority only

**Errors:**
- `err-not-found`: Provider does not exist
- `err-unauthorized`: Caller is not audit authority
- `err-invalid-score`: Baseline outside valid range

---

#### lock-scores
Locks provider scores to prevent updates.

**Parameters:**
- `provider-id` (uint): Provider identifier
- `lock-reason` (string-ascii 100): Reason for lock
- `lock-duration` (uint): Duration in blocks

**Returns:** `(ok bool)`

**Access:** Provider owner or audit authority

**Errors:**
- `err-not-found`: Provider does not exist
- `err-unauthorized`: Caller is not authorized

---

#### unlock-scores
Unlocks provider scores.

**Parameters:**
- `provider-id` (uint): Provider identifier

**Returns:** `(ok bool)`

**Access:** Audit authority or original locker (after unlock time)

**Errors:**
- `err-not-found`: Provider or lock does not exist
- `err-unauthorized`: Caller is not authorized or unlock time not reached

---

#### deactivate-provider
Deactivates a provider account.

**Parameters:**
- `provider-id` (uint): Provider identifier

**Returns:** `(ok bool)`

**Access:** Contract owner or audit authority

**Errors:**
- `err-not-found`: Provider does not exist
- `err-unauthorized`: Caller is not authorized

---

#### set-audit-authority
Updates the audit authority address.

**Parameters:**
- `new-authority` (principal): New audit authority address

**Returns:** `(ok bool)`

**Access:** Contract owner only

**Errors:**
- `err-owner-only`: Caller is not contract owner

---

### Read-Only Functions

#### get-provider
Retrieves provider registration information.

**Parameters:**
- `provider-id` (uint): Provider identifier

**Returns:** `(optional {...})` - Provider details or none

---

#### get-provider-id
Gets provider ID from address.

**Parameters:**
- `provider-address` (principal): Provider address

**Returns:** `(optional {provider-id: uint})` - Provider ID or none

---

#### get-provider-scores
Retrieves current provider scores and statistics.

**Parameters:**
- `provider-id` (uint): Provider identifier

**Returns:** `(optional {...})` - Scores and statistics or none

---

#### get-audited-baseline
Retrieves audited baseline information.

**Parameters:**
- `provider-id` (uint): Provider identifier

**Returns:** `(optional {...})` - Baseline data or none

---

#### get-lock-info
Retrieves score lock information.

**Parameters:**
- `provider-id` (uint): Provider identifier

**Returns:** `(optional {...})` - Lock details or none

---

#### get-reputation-score
Calculates weighted overall reputation score.

**Parameters:**
- `provider-id` (uint): Provider identifier

**Returns:** `(ok uint)` - Weighted reputation score (0-10000)

**Formula:**
```
reputation = (accuracy * 0.40) + (compliance * 0.35) + ((10000 - false_positive) * 0.25)
```

---

#### get-baseline-comparison
Compares current scores to audited baseline.

**Parameters:**
- `provider-id` (uint): Provider identifier

**Returns:** `(ok {...})` - Comparison deltas and baseline compliance status

**Response Fields:**
- `accuracy-delta`: Improvement over baseline
- `compliance-delta`: Improvement over baseline
- `false-positive-delta`: Improvement over baseline
- `meets-baseline`: Boolean indicating if all metrics meet baseline

---

#### get-audit-authority
Returns current audit authority address.

**Returns:** `(ok principal)` - Audit authority address

---

#### is-provider-locked
Checks if provider scores are locked.

**Parameters:**
- `provider-id` (uint): Provider identifier

**Returns:** `(ok bool)` - Lock status

---

## Deployment Guide

### Local Deployment (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .ValidationRank register-provider "Test Provider")
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet contracts check
```

### Mainnet Deployment

1. Review and configure `settings/Mainnet.toml`

2. Ensure contract has been thoroughly tested on testnet

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract on [Stacks Explorer](https://explorer.stacks.co/)

## Security Notes

### Access Control

- **Contract Owner**: Can update audit authority and deactivate providers
- **Audit Authority**: Can set baselines, lock/unlock scores, update any provider's scores, and deactivate providers
- **Provider**: Can update own scores (when unlocked), record verifications, and lock own scores

### Score Locking

- Scores are locked during investigations or audits to prevent manipulation
- Locks have time-based expiration based on block height
- Only audit authority can unlock before expiration
- Original locker can unlock after duration expires

### Score Validation

- All scores must be between 0 and 10000 (0.00% - 100.00%)
- Scores cannot be updated when locked
- Provider must exist before scores can be modified

### Best Practices

1. **Regular Audits**: Audit authorities should regularly review and update baseline standards
2. **Lock Duration**: Use appropriate lock durations based on investigation scope (144 blocks ≈ 1 day)
3. **Score Updates**: Providers should update scores regularly to reflect current performance
4. **Verification Recording**: Record all verifications promptly for accurate statistics
5. **Baseline Comparison**: Regularly check baseline compliance to ensure service quality

### Known Limitations

- Provider names cannot be updated after registration
- Provider IDs are sequential and cannot be customized
- Score history is not maintained (only current values)
- No mechanism for provider self-deactivation
- Lock durations are absolute and cannot be extended

### Audit Considerations

- Review audit authority assignment and changes
- Monitor score lock frequency and duration
- Verify baseline standards align with industry requirements
- Check for unusual verification patterns
- Validate score update authorization

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner |
| u101 | err-not-found | Provider or resource not found |
| u102 | err-already-exists | Provider already registered |
| u103 | err-invalid-score | Score outside valid range (0-10000) |
| u104 | err-locked | Scores are locked and cannot be modified |
| u105 | err-unauthorized | Caller lacks required authorization |
| u106 | err-invalid-rate | Rate parameter outside valid range |

## License

This project is provided as-is for identity validation reputation management on the Stacks blockchain.

## Contributing

Contributions are welcome. Please ensure all tests pass and follow Clarity best practices when submitting changes.

## Support

For issues, questions, or contributions, please open an issue in the repository.
