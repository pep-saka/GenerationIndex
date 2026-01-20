;; title: GenerationIndex
;; version: 1.0.0
;; summary: Generational wealth transfer tracking system
;; description: Creates tokenized exposure to demographic transition events,
;;              age-stratified economic activity, and intergenerational capital flow patterns.

;; ============================================
;; TRAITS
;; ============================================

;; ============================================
;; TOKEN DEFINITIONS
;; ============================================

;; Fungible token representing generational index shares
(define-fungible-token gen-index-token)

;; ============================================
;; CONSTANTS
;; ============================================

;; Contract owner
(define-constant CONTRACT_OWNER tx-sender)

;; Error codes
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_AMOUNT (err u101))
(define-constant ERR_INVALID_GENERATION (err u102))
(define-constant ERR_INSUFFICIENT_BALANCE (err u103))
(define-constant ERR_TRANSFER_ALREADY_EXISTS (err u104))
(define-constant ERR_TRANSFER_NOT_FOUND (err u105))
(define-constant ERR_INVALID_AGE_BRACKET (err u106))
(define-constant ERR_ORACLE_NOT_SET (err u107))
(define-constant ERR_INVALID_RECIPIENT (err u108))

;; Generation codes (birth year ranges)
(define-constant GEN_SILENT u1)        ;; 1928-1945
(define-constant GEN_BOOMER u2)        ;; 1946-1964
(define-constant GEN_X u3)             ;; 1965-1980
(define-constant GEN_MILLENNIAL u4)    ;; 1981-1996
(define-constant GEN_Z u5)             ;; 1997-2012
(define-constant GEN_ALPHA u6)         ;; 2013-present

;; Age brackets for economic activity stratification
(define-constant AGE_BRACKET_YOUTH u1)       ;; 0-17
(define-constant AGE_BRACKET_YOUNG_ADULT u2) ;; 18-34
(define-constant AGE_BRACKET_MIDDLE u3)      ;; 35-54
(define-constant AGE_BRACKET_MATURE u4)      ;; 55-74
(define-constant AGE_BRACKET_SENIOR u5)      ;; 75+

;; ============================================
;; DATA VARIABLES
;; ============================================

;; Total transfer count for unique IDs
(define-data-var transfer-counter uint u0)

;; Total capital tracked across all generations
(define-data-var total-tracked-capital uint u0)

;; Oracle address for external data feeds
(define-data-var oracle-address (optional principal) none)

;; Contract paused state
(define-data-var contract-paused bool false)

;; ============================================
;; DATA MAPS
;; ============================================

;; User profiles with generational classification
(define-map user-profiles
    principal
    {
        generation: uint,
        birth-year: uint,
        registered-at: uint,
        total-received: uint,
        total-transferred: uint
    }
)

;; Intergenerational capital transfers
(define-map capital-transfers
    uint  ;; transfer-id
    {
        from-generation: uint,
        to-generation: uint,
        sender: principal,
        recipient: principal,
        amount: uint,
        transfer-type: (string-ascii 32),
        timestamp: uint,
        confirmed: bool
    }
)

;; Generation-level aggregate statistics
(define-map generation-stats
    uint  ;; generation code
    {
        total-members: uint,
        total-wealth-held: uint,
        total-received: uint,
        total-transferred-out: uint,
        economic-activity-score: uint
    }
)

;; Age-stratified economic activity tracking
(define-map age-bracket-activity
    uint  ;; age bracket code
    {
        transaction-count: uint,
        total-volume: uint,
        average-transaction: uint,
        last-updated: uint
    }
)

;; Demographic transition events
(define-map transition-events
    uint  ;; event-id
    {
        event-type: (string-ascii 64),
        from-generation: uint,
        to-generation: uint,
        magnitude: uint,
        timestamp: uint,
        data-hash: (buff 32)
    }
)

;; Token holdings per user
(define-map token-balances
    principal
    uint
)

;; Authorized operators for transfer management
(define-map authorized-operators
    principal
    bool
)

;; ============================================
;; PRIVATE FUNCTIONS
;; ============================================

;; Check if caller is contract owner
(define-private (is-owner)
    (is-eq tx-sender CONTRACT_OWNER)
)

;; Check if caller is authorized operator
(define-private (is-authorized)
    (or (is-owner) (default-to false (map-get? authorized-operators tx-sender)))
)

;; Validate generation code
(define-private (is-valid-generation (gen uint))
    (and (>= gen GEN_SILENT) (<= gen GEN_ALPHA))
)

;; Validate age bracket
(define-private (is-valid-age-bracket (bracket uint))
    (and (>= bracket AGE_BRACKET_YOUTH) (<= bracket AGE_BRACKET_SENIOR))
)

;; Calculate generation from birth year
(define-private (get-generation-from-year (birth-year uint))
    (if (<= birth-year u1945)
        GEN_SILENT
        (if (<= birth-year u1964)
            GEN_BOOMER
            (if (<= birth-year u1980)
                GEN_X
                (if (<= birth-year u1996)
                    GEN_MILLENNIAL
                    (if (<= birth-year u2012)
                        GEN_Z
                        GEN_ALPHA
                    )
                )
            )
        )
    )
)

;; Update generation statistics after a transfer
(define-private (update-gen-stats-for-transfer (from-gen uint) (to-gen uint) (amount uint))
    (let
        (
            (from-stats (default-to
                { total-members: u0, total-wealth-held: u0, total-received: u0, total-transferred-out: u0, economic-activity-score: u0 }
                (map-get? generation-stats from-gen)))
            (to-stats (default-to
                { total-members: u0, total-wealth-held: u0, total-received: u0, total-transferred-out: u0, economic-activity-score: u0 }
                (map-get? generation-stats to-gen)))
        )
        ;; Update sender's generation stats
        (map-set generation-stats from-gen
            (merge from-stats {
                total-transferred-out: (+ (get total-transferred-out from-stats) amount),
                total-wealth-held: (if (>= (get total-wealth-held from-stats) amount)
                    (- (get total-wealth-held from-stats) amount)
                    u0)
            })
        )
        ;; Update recipient's generation stats
        (map-set generation-stats to-gen
            (merge to-stats {
                total-received: (+ (get total-received to-stats) amount),
                total-wealth-held: (+ (get total-wealth-held to-stats) amount)
            })
        )
    )
)

;; ============================================
;; PUBLIC FUNCTIONS
;; ============================================

;; Register a user with their birth year
(define-public (register-user (birth-year uint))
    (let
        (
            (generation (get-generation-from-year birth-year))
            (current-stats (default-to
                { total-members: u0, total-wealth-held: u0, total-received: u0, total-transferred-out: u0, economic-activity-score: u0 }
                (map-get? generation-stats generation)))
        )
        ;; Validate birth year is reasonable (1900-2025)
        (asserts! (and (>= birth-year u1900) (<= birth-year u2025)) ERR_INVALID_GENERATION)

        ;; Create user profile
        (map-set user-profiles tx-sender
            {
                generation: generation,
                birth-year: birth-year,
                registered-at: stacks-block-height,
                total-received: u0,
                total-transferred: u0
            }
        )

        ;; Update generation member count
        (map-set generation-stats generation
            (merge current-stats {
                total-members: (+ (get total-members current-stats) u1)
            })
        )

        (ok generation)
    )
)

;; Record an intergenerational capital transfer
(define-public (record-transfer
    (recipient principal)
    (amount uint)
    (transfer-type (string-ascii 32))
)
    (let
        (
            (sender-profile (map-get? user-profiles tx-sender))
            (recipient-profile (map-get? user-profiles recipient))
            (transfer-id (var-get transfer-counter))
        )
        ;; Validate sender is registered
        (asserts! (is-some sender-profile) ERR_UNAUTHORIZED)
        ;; Validate recipient is registered
        (asserts! (is-some recipient-profile) ERR_INVALID_RECIPIENT)
        ;; Validate amount
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)

        (let
            (
                (sender-data (unwrap-panic sender-profile))
                (recipient-data (unwrap-panic recipient-profile))
                (from-gen (get generation sender-data))
                (to-gen (get generation recipient-data))
            )
            ;; Record the transfer
            (map-set capital-transfers transfer-id
                {
                    from-generation: from-gen,
                    to-generation: to-gen,
                    sender: tx-sender,
                    recipient: recipient,
                    amount: amount,
                    transfer-type: transfer-type,
                    timestamp: stacks-block-height,
                    confirmed: true
                }
            )

            ;; Update user profiles
            (map-set user-profiles tx-sender
                (merge sender-data {
                    total-transferred: (+ (get total-transferred sender-data) amount)
                })
            )
            (map-set user-profiles recipient
                (merge recipient-data {
                    total-received: (+ (get total-received recipient-data) amount)
                })
            )

            ;; Update generation statistics
            (update-gen-stats-for-transfer from-gen to-gen amount)

            ;; Update total tracked capital
            (var-set total-tracked-capital (+ (var-get total-tracked-capital) amount))

            ;; Increment counter
            (var-set transfer-counter (+ transfer-id u1))

            (ok transfer-id)
        )
    )
)

;; Mint index tokens based on participation
(define-public (mint-index-tokens (amount uint))
    (let
        (
            (user-profile (map-get? user-profiles tx-sender))
        )
        ;; Must be registered
        (asserts! (is-some user-profile) ERR_UNAUTHORIZED)
        ;; Valid amount
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)

        ;; Mint tokens
        (try! (ft-mint? gen-index-token amount tx-sender))

        ;; Update balance map
        (map-set token-balances tx-sender
            (+ (default-to u0 (map-get? token-balances tx-sender)) amount)
        )

        (ok amount)
    )
)

;; Transfer index tokens
(define-public (transfer-tokens (amount uint) (recipient principal))
    (let
        (
            (sender-balance (default-to u0 (map-get? token-balances tx-sender)))
        )
        ;; Check sufficient balance
        (asserts! (>= sender-balance amount) ERR_INSUFFICIENT_BALANCE)
        ;; Valid amount
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)

        ;; Perform transfer
        (try! (ft-transfer? gen-index-token amount tx-sender recipient))

        ;; Update balance maps
        (map-set token-balances tx-sender (- sender-balance amount))
        (map-set token-balances recipient
            (+ (default-to u0 (map-get? token-balances recipient)) amount)
        )

        (ok true)
    )
)

;; Record age-stratified economic activity
(define-public (record-economic-activity (age-bracket uint) (volume uint))
    (begin
        ;; Only authorized can record
        (asserts! (is-authorized) ERR_UNAUTHORIZED)
        ;; Valid age bracket
        (asserts! (is-valid-age-bracket age-bracket) ERR_INVALID_AGE_BRACKET)

        (let
            (
                (current-activity (default-to
                    { transaction-count: u0, total-volume: u0, average-transaction: u0, last-updated: u0 }
                    (map-get? age-bracket-activity age-bracket)))
                (new-count (+ (get transaction-count current-activity) u1))
                (new-volume (+ (get total-volume current-activity) volume))
            )
            (map-set age-bracket-activity age-bracket
                {
                    transaction-count: new-count,
                    total-volume: new-volume,
                    average-transaction: (/ new-volume new-count),
                    last-updated: stacks-block-height
                }
            )
            (ok true)
        )
    )
)

;; Record a demographic transition event
(define-public (record-transition-event
    (event-id uint)
    (event-type (string-ascii 64))
    (from-gen uint)
    (to-gen uint)
    (magnitude uint)
    (data-hash (buff 32))
)
    (begin
        ;; Only authorized can record
        (asserts! (is-authorized) ERR_UNAUTHORIZED)
        ;; Valid generations
        (asserts! (is-valid-generation from-gen) ERR_INVALID_GENERATION)
        (asserts! (is-valid-generation to-gen) ERR_INVALID_GENERATION)

        (map-set transition-events event-id
            {
                event-type: event-type,
                from-generation: from-gen,
                to-generation: to-gen,
                magnitude: magnitude,
                timestamp: stacks-block-height,
                data-hash: data-hash
            }
        )
        (ok event-id)
    )
)

;; Set oracle address (owner only)
(define-public (set-oracle (oracle principal))
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (var-set oracle-address (some oracle))
        (ok true)
    )
)

;; Add authorized operator (owner only)
(define-public (add-operator (operator principal))
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (map-set authorized-operators operator true)
        (ok true)
    )
)

;; Remove authorized operator (owner only)
(define-public (remove-operator (operator principal))
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (map-set authorized-operators operator false)
        (ok true)
    )
)

;; Update generation economic activity score
(define-public (update-economic-score (generation uint) (score uint))
    (begin
        (asserts! (is-authorized) ERR_UNAUTHORIZED)
        (asserts! (is-valid-generation generation) ERR_INVALID_GENERATION)

        (let
            (
                (current-stats (default-to
                    { total-members: u0, total-wealth-held: u0, total-received: u0, total-transferred-out: u0, economic-activity-score: u0 }
                    (map-get? generation-stats generation)))
            )
            (map-set generation-stats generation
                (merge current-stats { economic-activity-score: score })
            )
            (ok true)
        )
    )
)

;; ============================================
;; READ-ONLY FUNCTIONS
;; ============================================

;; Get user profile
(define-read-only (get-user-profile (user principal))
    (map-get? user-profiles user)
)

;; Get transfer details
(define-read-only (get-transfer (transfer-id uint))
    (map-get? capital-transfers transfer-id)
)

;; Get generation statistics
(define-read-only (get-generation-stats (generation uint))
    (map-get? generation-stats generation)
)

;; Get age bracket activity
(define-read-only (get-age-bracket-activity (age-bracket uint))
    (map-get? age-bracket-activity age-bracket)
)

;; Get transition event
(define-read-only (get-transition-event (event-id uint))
    (map-get? transition-events event-id)
)

;; Get total tracked capital
(define-read-only (get-total-tracked-capital)
    (var-get total-tracked-capital)
)

;; Get transfer count
(define-read-only (get-transfer-count)
    (var-get transfer-counter)
)

;; Get token balance for user
(define-read-only (get-token-balance (user principal))
    (default-to u0 (map-get? token-balances user))
)

;; Get generation from birth year (public helper)
(define-read-only (calculate-generation (birth-year uint))
    (get-generation-from-year birth-year)
)

;; Check if user is registered
(define-read-only (is-registered (user principal))
    (is-some (map-get? user-profiles user))
)

;; Get oracle address
(define-read-only (get-oracle)
    (var-get oracle-address)
)

;; Check if principal is operator
(define-read-only (is-operator (addr principal))
    (default-to false (map-get? authorized-operators addr))
)

;; Calculate intergenerational flow ratio for a generation
;; Returns the ratio of received to transferred (scaled by 10000 for precision)
(define-read-only (get-flow-ratio (generation uint))
    (let
        (
            (stats (default-to
                { total-members: u0, total-wealth-held: u0, total-received: u0, total-transferred-out: u0, economic-activity-score: u0 }
                (map-get? generation-stats generation)))
            (received (get total-received stats))
            (transferred (get total-transferred-out stats))
        )
        (if (is-eq transferred u0)
            (if (is-eq received u0)
                u10000  ;; Neutral ratio if no activity
                u100000 ;; High ratio if only receiving
            )
            (/ (* received u10000) transferred)
        )
    )
)

;; Get generation name as string
(define-read-only (get-generation-name (generation uint))
    (if (is-eq generation GEN_SILENT)
        "Silent Generation"
        (if (is-eq generation GEN_BOOMER)
            "Baby Boomers"
            (if (is-eq generation GEN_X)
                "Generation X"
                (if (is-eq generation GEN_MILLENNIAL)
                    "Millennials"
                    (if (is-eq generation GEN_Z)
                        "Generation Z"
                        (if (is-eq generation GEN_ALPHA)
                            "Generation Alpha"
                            "Unknown"
                        )
                    )
                )
            )
        )
    )
)
