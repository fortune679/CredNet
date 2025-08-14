;; CredNet: Decentralized Trust Infrastructure Protocol
;; A comprehensive system for managing participant credibility with economic incentives

;; Error Definitions
;; Governance and access control errors (1xx range)
(define-constant ERR-ACCESS-DENIED (err u100))
(define-constant ERR-GOVERNANCE-DISABLED (err u101))
(define-constant ERR-PROPOSAL-EXISTS (err u102))

;; Validation and bounds errors (2xx range)
(define-constant ERR-VALIDATION-FAILED (err u200))
(define-constant ERR-BOUNDS-VIOLATION (err u201))
(define-constant ERR-THRESHOLD-UNMET (err u202))

;; Entity state errors (3xx range)
(define-constant ERR-ENTITY-NOT-FOUND (err u300))
(define-constant ERR-ENTITY-EXISTS (err u301))
(define-constant ERR-INVALID-STATE (err u302))

;; Economic constraints errors (4xx range)
(define-constant ERR-INSUFFICIENT-FUNDS (err u400))
(define-constant ERR-ECONOMIC-CONSTRAINT (err u401))

;; CredNet Protocol Constants
;; Trust score boundaries
(define-constant TRUST-FLOOR u0)
(define-constant TRUST-CEILING u100)

;; Economic parameters
(define-constant MINIMUM-BOND-REQUIREMENT u1000)
(define-constant BOND-MULTIPLIER u2)
(define-constant PENALTY-RATE u10)

;; Time-based constants
(define-constant CYCLE-LENGTH u144)  ;; Approximately 1 day in blocks
(define-constant DECAY-INTERVAL u10000)
(define-constant DECAY-RATE u5)

;; Governance parameters
(define-constant PROPOSAL-THRESHOLD u75)
(define-constant VOTING-PERIOD u1008)  ;; ~1 week in blocks

;; Protocol State Variables
;; Administrative state
(define-data-var network-controller principal tx-sender)
(define-data-var governance-enabled bool true)
(define-data-var protocol-configuration
    {
        min-trust: uint,
        max-trust: uint,
        bond-requirement: uint,
        cycle-length: uint
    }
    {
        min-trust: TRUST-FLOOR,
        max-trust: TRUST-CEILING,
        bond-requirement: MINIMUM-BOND-REQUIREMENT,
        cycle-length: CYCLE-LENGTH
    }
)

;; Network metrics
(define-data-var crednet-metrics
    {
        node-count: uint,
        total-bonds: uint,
        total-attestations: uint,
        current-cycle: uint
    }
    {
        node-count: u0,
        total-bonds: u0,
        total-attestations: u0,
        current-cycle: u0
    }
)

;; Data Maps
;; Node core data
(define-map trust-registry
    principal
    {
        trust-score: uint,
        last-active-cycle: uint,
        attestation-count: uint,
        bond-balance: uint,
        node-status: (string-ascii 20)  ;; "ACTIVE", "SUSPENDED", "PROBATION"
    }
)

;; Attestation and history tracking
(define-map attestation-ledger
    { node: principal, cycle: uint }
    {
        base-score: uint,
        weighted-score: uint,
        attestor: principal,
        timestamp: uint,
        metadata: (optional (string-utf8 100))
    }
)

;; Attestor authorization and credibility
(define-map attestor-credentials
    principal
    {
        authorization-status: bool,
        attestation-count: uint,
        accuracy-score: uint,
        last-attestation: uint
    }
)

;; Governance proposals and voting
(define-map governance-proposals
    uint  ;; proposal-id
    {
        proposer: principal,
        description: (string-utf8 500),
        start-block: uint,
        end-block: uint,
        status: (string-ascii 10),  ;; "ACTIVE", "PASSED", "FAILED", "EXECUTED"
        votes-for: uint,
        votes-against: uint,
        execution-payload: (optional (buff 1024))
    }
)

;; Private Functions
;; Validation functions
(define-private (validate-trust-bounds (score uint))
    (let
        (
            (config (var-get protocol-configuration))
        )
        (and 
            (>= score (get min-trust config))
            (<= score (get max-trust config))
        )
    )
)

(define-private (validate-protocol-configuration 
    (config {
        min-trust: uint,
        max-trust: uint,
        bond-requirement: uint,
        cycle-length: uint
    }))
    (if (and 
        ;; Ensure min trust is less than max
        (< (get min-trust config) (get max-trust config))
        ;; Ensure bond requirement is reasonable
        (>= (get bond-requirement config) MINIMUM-BOND-REQUIREMENT)
        ;; Ensure cycle length is within bounds
        (and (>= (get cycle-length config) u1) (<= (get cycle-length config) u10000))
    )
    (ok config)  ;; Return validated config
    ERR-VALIDATION-FAILED)
)

(define-private (validate-node-data (node-data {
        trust-score: uint,
        last-active-cycle: uint,
        attestation-count: uint,
        bond-balance: uint,
        node-status: (string-ascii 20)
    }))
    (if (and
        (validate-trust-bounds (get trust-score node-data))
        (>= (get bond-balance node-data) MINIMUM-BOND-REQUIREMENT)
        (or 
            (is-eq (get node-status node-data) "ACTIVE")
            (is-eq (get node-status node-data) "SUSPENDED")
            (is-eq (get node-status node-data) "PROBATION")
        )
    )
    (ok node-data)  ;; Return validated data
    ERR-VALIDATION-FAILED)
)

(define-private (validate-metadata (metadata (optional (string-utf8 100))))
    (match metadata
        meta (if (< (len meta) u100)
            (ok metadata)  ;; Return validated metadata
            ERR-VALIDATION-FAILED)
        (ok none)  ;; None is always valid
    )
)

(define-private (calculate-weighted-trust 
    (current-score uint) 
    (new-score uint) 
    (attestation-count uint)
    (attestor-accuracy uint)
    )
    (let
        (
            (base-weight (/ (* current-score attestation-count) (+ attestation-count u1)))
            (new-weight (/ (* new-score attestor-accuracy) (* u100 (+ attestation-count u1))))
        )
        (+ base-weight new-weight)
    )
)

(define-private (apply-temporal-decay (score uint) (last-cycle uint))
    (let
        (
            (cycles-passed (- (get current-cycle (var-get crednet-metrics)) last-cycle))
            (decay-factor (* (/ cycles-passed DECAY-INTERVAL) DECAY-RATE))
        )
        (if (> score decay-factor)
            (- score decay-factor)
            TRUST-FLOOR
        )
    )
)

;; Public Functions
;; Protocol administration
(define-public (update-protocol-configuration 
    (new-config {
        min-trust: uint,
        max-trust: uint,
        bond-requirement: uint,
        cycle-length: uint
    }))
    (begin
        (asserts! (is-network-controller) ERR-ACCESS-DENIED)
        (let
            ((validated-config (try! (validate-protocol-configuration new-config))))
            (var-set protocol-configuration validated-config)
            (ok true)
        )
    )
)

;; Node management
(define-public (register-node (initial-bond uint))
    (let
        (
            (config (var-get protocol-configuration))
        )
        (asserts! (>= initial-bond (get bond-requirement config)) ERR-ECONOMIC-CONSTRAINT)
        (asserts! (is-none (map-get? trust-registry tx-sender)) ERR-ENTITY-EXISTS)
        
        (try! (stx-transfer? initial-bond tx-sender (as-contract tx-sender)))
        
        (let
            (
                (new-node-data {
                    trust-score: TRUST-CEILING,
                    last-active-cycle: (get current-cycle (var-get crednet-metrics)),
                    attestation-count: u0,
                    bond-balance: initial-bond,
                    node-status: "ACTIVE"
                })
                (validated-data (try! (validate-node-data new-node-data)))
            )
            (map-set trust-registry tx-sender validated-data)
        )
        
        (var-set crednet-metrics
            (merge (var-get crednet-metrics)
                {
                    node-count: (+ (get node-count (var-get crednet-metrics)) u1),
                    total-bonds: (+ (get total-bonds (var-get crednet-metrics)) initial-bond)
                }
            )
        )
        (ok true)
    )
)

;; Attestation system
(define-public (submit-node-attestation 
    (node principal) 
    (trust-score uint)
    (metadata (optional (string-utf8 100))))
    (let
        (
            (attestor-data (unwrap! (map-get? attestor-credentials tx-sender) ERR-ACCESS-DENIED))
            (node-data (unwrap! (map-get? trust-registry node) ERR-ENTITY-NOT-FOUND))
            (current-cycle (get current-cycle (var-get crednet-metrics)))
            (validated-metadata (try! (validate-metadata metadata)))
        )
        ;; Add validation checks
        (asserts! (get authorization-status attestor-data) ERR-ACCESS-DENIED)
        (asserts! (validate-trust-bounds trust-score) ERR-BOUNDS-VIOLATION)
        
        (let
            (
                (weighted-score (calculate-weighted-trust 
                    (get trust-score node-data)
                    trust-score
                    (get attestation-count node-data)
                    (get accuracy-score attestor-data)
                ))
                (new-node-data (merge node-data
                    {
                        trust-score: weighted-score,
                        last-active-cycle: current-cycle,
                        attestation-count: (+ (get attestation-count node-data) u1)
                    }
                ))
                (validated-node-data (try! (validate-node-data new-node-data)))
            )
            (asserts! (validate-trust-bounds weighted-score) ERR-BOUNDS-VIOLATION)
            
            ;; Update attestation ledger with validated data
            (map-set attestation-ledger 
                { node: node, cycle: current-cycle }
                {
                    base-score: trust-score,
                    weighted-score: weighted-score,
                    attestor: tx-sender,
                    timestamp: block-height,
                    metadata: validated-metadata
                }
            )
            
            ;; Update trust registry with validated data
            (map-set trust-registry node validated-node-data)
            
            ;; Update network metrics
            (var-set crednet-metrics
                (merge (var-get crednet-metrics)
                    {
                        total-attestations: (+ (get total-attestations (var-get crednet-metrics)) u1)
                    }
                )
            )
            
            (ok weighted-score)
        )
    )
)

;; Read-Only Functions
(define-read-only (get-node-profile (node principal))
    (let
        (
            (node-data (unwrap! (map-get? trust-registry node) ERR-ENTITY-NOT-FOUND))
        )
        (ok {
            current-score: (apply-temporal-decay 
                (get trust-score node-data)
                (get last-active-cycle node-data)
            ),
            attestations: (get attestation-count node-data),
            bond: (get bond-balance node-data),
            status: (get node-status node-data)
        })
    )
)

(define-read-only (get-crednet-metrics)
    (ok (var-get crednet-metrics))
)

(define-read-only (is-network-controller)
    (is-eq tx-sender (var-get network-controller))
)

(define-read-only (get-attestation-history 
    (node principal) 
    (start-cycle uint)
    (end-cycle uint))
    (ok (map-get? attestation-ledger { node: node, cycle: start-cycle }))
)