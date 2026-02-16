;; title: ValidationRank
;; version: 1.0.0
;; summary: Identity validation provider reputation contract
;; description: Measures verification accuracy, regulatory compliance, and false positive rates
;;              with audited baseline comparisons and score locking.

;; traits

;; token definitions

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-score (err u103))
(define-constant err-locked (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-rate (err u106))

;; Score must be between 0 and 10000 (representing 0.00% to 100.00%)
(define-constant max-score u10000)
(define-constant min-score u0)

;; data vars
(define-data-var next-provider-id uint u1)
(define-data-var audit-authority principal contract-owner)

;; data maps

;; Provider registration and basic info
(define-map providers
    { provider-id: uint }
    {
        provider-address: principal,
        name: (string-ascii 50),
        registered-at: uint,
        is-active: bool
    }
)

;; Provider lookup by address
(define-map provider-ids
    { provider-address: principal }
    { provider-id: uint }
)

;; Provider reputation scores
(define-map provider-scores
    { provider-id: uint }
    {
        verification-accuracy: uint,    ;; 0-10000 (0.00% - 100.00%)
        regulatory-compliance: uint,     ;; 0-10000 (0.00% - 100.00%)
        false-positive-rate: uint,       ;; 0-10000 (0.00% - 100.00%)
        total-verifications: uint,
        successful-verifications: uint,
        failed-verifications: uint,
        last-updated: uint,
        is-locked: bool
    }
)

;; Audited baseline scores for comparison
(define-map audited-baselines
    { provider-id: uint }
    {
        baseline-accuracy: uint,
        baseline-compliance: uint,
        baseline-false-positive: uint,
        audited-at: uint,
        audited-by: principal,
        audit-notes: (string-ascii 200)
    }
)

;; Score lock management
(define-map score-locks
    { provider-id: uint }
    {
        locked-by: principal,
        locked-at: uint,
        lock-reason: (string-ascii 100),
        unlock-at: uint
    }
)

;; public functions

;; Register a new validation provider
(define-public (register-provider (name (string-ascii 50)))
    (let
        (
            (provider-id (var-get next-provider-id))
            (caller tx-sender)
        )
        ;; Check if provider already registered
        (asserts! (is-none (map-get? provider-ids { provider-address: caller })) err-already-exists)

        ;; Register provider
        (map-set providers
            { provider-id: provider-id }
            {
                provider-address: caller,
                name: name,
                registered-at: stacks-block-height,
                is-active: true
            }
        )

        ;; Set provider ID lookup
        (map-set provider-ids
            { provider-address: caller }
            { provider-id: provider-id }
        )

        ;; Initialize scores
        (map-set provider-scores
            { provider-id: provider-id }
            {
                verification-accuracy: u0,
                regulatory-compliance: u0,
                false-positive-rate: u0,
                total-verifications: u0,
                successful-verifications: u0,
                failed-verifications: u0,
                last-updated: stacks-block-height,
                is-locked: false
            }
        )

        ;; Increment next provider ID
        (var-set next-provider-id (+ provider-id u1))

        (ok provider-id)
    )
)

;; Update provider scores (only by provider or audit authority)
(define-public (update-scores
    (provider-id uint)
    (verification-accuracy uint)
    (regulatory-compliance uint)
    (false-positive-rate uint))
    (let
        (
            (provider (unwrap! (map-get? providers { provider-id: provider-id }) err-not-found))
            (scores (unwrap! (map-get? provider-scores { provider-id: provider-id }) err-not-found))
            (caller tx-sender)
        )
        ;; Validate caller is provider owner or audit authority
        (asserts! (or
            (is-eq caller (get provider-address provider))
            (is-eq caller (var-get audit-authority))
        ) err-unauthorized)

        ;; Check if scores are locked
        (asserts! (not (get is-locked scores)) err-locked)

        ;; Validate score ranges
        (asserts! (and
            (<= verification-accuracy max-score)
            (<= regulatory-compliance max-score)
            (<= false-positive-rate max-score)
        ) err-invalid-score)

        ;; Update scores
        (map-set provider-scores
            { provider-id: provider-id }
            (merge scores {
                verification-accuracy: verification-accuracy,
                regulatory-compliance: regulatory-compliance,
                false-positive-rate: false-positive-rate,
                last-updated: stacks-block-height
            })
        )

        (ok true)
    )
)

;; Record a verification event
(define-public (record-verification (provider-id uint) (success bool))
    (let
        (
            (provider (unwrap! (map-get? providers { provider-id: provider-id }) err-not-found))
            (scores (unwrap! (map-get? provider-scores { provider-id: provider-id }) err-not-found))
            (caller tx-sender)
        )
        ;; Only provider can record their own verifications
        (asserts! (is-eq caller (get provider-address provider)) err-unauthorized)

        ;; Check if scores are locked
        (asserts! (not (get is-locked scores)) err-locked)

        ;; Update verification counts
        (map-set provider-scores
            { provider-id: provider-id }
            (merge scores {
                total-verifications: (+ (get total-verifications scores) u1),
                successful-verifications: (if success
                    (+ (get successful-verifications scores) u1)
                    (get successful-verifications scores)
                ),
                failed-verifications: (if (not success)
                    (+ (get failed-verifications scores) u1)
                    (get failed-verifications scores)
                ),
                last-updated: stacks-block-height
            })
        )

        (ok true)
    )
)

;; Set audited baseline (only by audit authority)
(define-public (set-audited-baseline
    (provider-id uint)
    (baseline-accuracy uint)
    (baseline-compliance uint)
    (baseline-false-positive uint)
    (audit-notes (string-ascii 200)))
    (let
        (
            (caller tx-sender)
        )
        ;; Only audit authority can set baselines
        (asserts! (is-eq caller (var-get audit-authority)) err-unauthorized)

        ;; Validate provider exists
        (asserts! (is-some (map-get? providers { provider-id: provider-id })) err-not-found)

        ;; Validate baseline ranges
        (asserts! (and
            (<= baseline-accuracy max-score)
            (<= baseline-compliance max-score)
            (<= baseline-false-positive max-score)
        ) err-invalid-score)

        ;; Set baseline
        (map-set audited-baselines
            { provider-id: provider-id }
            {
                baseline-accuracy: baseline-accuracy,
                baseline-compliance: baseline-compliance,
                baseline-false-positive: baseline-false-positive,
                audited-at: stacks-block-height,
                audited-by: caller,
                audit-notes: audit-notes
            }
        )

        (ok true)
    )
)

;; Lock provider scores (by audit authority or provider)
(define-public (lock-scores
    (provider-id uint)
    (lock-reason (string-ascii 100))
    (lock-duration uint))
    (let
        (
            (provider (unwrap! (map-get? providers { provider-id: provider-id }) err-not-found))
            (scores (unwrap! (map-get? provider-scores { provider-id: provider-id }) err-not-found))
            (caller tx-sender)
        )
        ;; Only audit authority or provider can lock
        (asserts! (or
            (is-eq caller (var-get audit-authority))
            (is-eq caller (get provider-address provider))
        ) err-unauthorized)

        ;; Set lock
        (map-set score-locks
            { provider-id: provider-id }
            {
                locked-by: caller,
                locked-at: stacks-block-height,
                lock-reason: lock-reason,
                unlock-at: (+ stacks-block-height lock-duration)
            }
        )

        ;; Update lock status
        (map-set provider-scores
            { provider-id: provider-id }
            (merge scores { is-locked: true })
        )

        (ok true)
    )
)

;; Unlock provider scores (by audit authority or original locker after duration)
(define-public (unlock-scores (provider-id uint))
    (let
        (
            (provider (unwrap! (map-get? providers { provider-id: provider-id }) err-not-found))
            (scores (unwrap! (map-get? provider-scores { provider-id: provider-id }) err-not-found))
            (lock-info (unwrap! (map-get? score-locks { provider-id: provider-id }) err-not-found))
            (caller tx-sender)
        )
        ;; Check authorization: audit authority OR original locker after unlock time
        (asserts! (or
            (is-eq caller (var-get audit-authority))
            (and
                (is-eq caller (get locked-by lock-info))
                (>= stacks-block-height (get unlock-at lock-info))
            )
        ) err-unauthorized)

        ;; Remove lock
        (map-delete score-locks { provider-id: provider-id })

        ;; Update lock status
        (map-set provider-scores
            { provider-id: provider-id }
            (merge scores { is-locked: false })
        )

        (ok true)
    )
)

;; Deactivate provider (only by owner or audit authority)
(define-public (deactivate-provider (provider-id uint))
    (let
        (
            (provider (unwrap! (map-get? providers { provider-id: provider-id }) err-not-found))
            (caller tx-sender)
        )
        ;; Check authorization
        (asserts! (or
            (is-eq caller contract-owner)
            (is-eq caller (var-get audit-authority))
        ) err-unauthorized)

        ;; Deactivate provider
        (map-set providers
            { provider-id: provider-id }
            (merge provider { is-active: false })
        )

        (ok true)
    )
)

;; Update audit authority (only by contract owner)
(define-public (set-audit-authority (new-authority principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set audit-authority new-authority)
        (ok true)
    )
)

;; read only functions

;; Get provider info by ID
(define-read-only (get-provider (provider-id uint))
    (map-get? providers { provider-id: provider-id })
)

;; Get provider ID by address
(define-read-only (get-provider-id (provider-address principal))
    (map-get? provider-ids { provider-address: provider-address })
)

;; Get provider scores
(define-read-only (get-provider-scores (provider-id uint))
    (map-get? provider-scores { provider-id: provider-id })
)

;; Get audited baseline
(define-read-only (get-audited-baseline (provider-id uint))
    (map-get? audited-baselines { provider-id: provider-id })
)

;; Get lock info
(define-read-only (get-lock-info (provider-id uint))
    (map-get? score-locks { provider-id: provider-id })
)

;; Calculate overall reputation score (weighted average)
(define-read-only (get-reputation-score (provider-id uint))
    (match (map-get? provider-scores { provider-id: provider-id })
        scores
        (ok (/
            (+
                (* (get verification-accuracy scores) u40)    ;; 40% weight
                (* (get regulatory-compliance scores) u35)     ;; 35% weight
                (* (- max-score (get false-positive-rate scores)) u25)  ;; 25% weight (inverted)
            )
            u100
        ))
        err-not-found
    )
)

;; Compare current scores to audited baseline
(define-read-only (get-baseline-comparison (provider-id uint))
    (let
        (
            (scores (unwrap! (map-get? provider-scores { provider-id: provider-id }) err-not-found))
            (baseline (unwrap! (map-get? audited-baselines { provider-id: provider-id }) err-not-found))
        )
        (ok {
            accuracy-delta: (if (>= (get verification-accuracy scores) (get baseline-accuracy baseline))
                (- (get verification-accuracy scores) (get baseline-accuracy baseline))
                u0
            ),
            compliance-delta: (if (>= (get regulatory-compliance scores) (get baseline-compliance baseline))
                (- (get regulatory-compliance scores) (get baseline-compliance baseline))
                u0
            ),
            false-positive-delta: (if (<= (get false-positive-rate scores) (get baseline-false-positive baseline))
                (- (get baseline-false-positive baseline) (get false-positive-rate scores))
                u0
            ),
            meets-baseline: (and
                (>= (get verification-accuracy scores) (get baseline-accuracy baseline))
                (>= (get regulatory-compliance scores) (get baseline-compliance baseline))
                (<= (get false-positive-rate scores) (get baseline-false-positive baseline))
            )
        })
    )
)

;; Get current audit authority
(define-read-only (get-audit-authority)
    (ok (var-get audit-authority))
)

;; Check if provider is locked
(define-read-only (is-provider-locked (provider-id uint))
    (match (map-get? provider-scores { provider-id: provider-id })
        scores (ok (get is-locked scores))
        err-not-found
    )
)

;; private functions
