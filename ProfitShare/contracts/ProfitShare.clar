;; ProfitShare - On-Chain Earnings Distribution Framework
;; A decentralized platform for transparent profit allocation and partner payouts

;; Constants
(define-constant platform-controller tx-sender)
(define-constant err-controller-only (err u100))
(define-constant err-entity-not-found (err u101))
(define-constant err-access-denied (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-entity-exists (err u104))
(define-constant err-invalid-distribution (err u105))
(define-constant err-payment-error (err u106))

;; Data Variables
(define-data-var platform-fee uint u250) ;; 2.5% platform fee (in basis points)

;; Data Maps
;; Store partner profiles
(define-map partner-profiles
    principal
    {
        cumulative-earnings: uint,
        distribution-events: uint,
        profile-active: bool
    }
)

;; Store profit share configurations per entity
(define-map profit-entities
    principal ;; Entity contract address
    {
        partner: principal,
        share-rate: uint, ;; in basis points (e.g., 1000 = 10%)
        entity-revenue: uint,
        entity-distributions: uint
    }
)

;; Store multi-partner allocation configurations
(define-map allocation-schemes
    {entity-id: principal, scheme-id: uint}
    {
        partners: (list 10 principal),
        share-rates: (list 10 uint), ;; in basis points
        scheme-active: bool
    }
)

;; Counter for allocation schemes
(define-map scheme-counters principal uint)

;; Distribution history ledger
(define-map distribution-records
    {entity-id: principal, record-id: uint}
    {
        originator: principal,
        destination: principal,
        gross-earnings: uint,
        net-distribution: uint,
        block-timestamp: uint
    }
)

(define-map record-counters principal uint)

;; Read-only functions

(define-read-only (get-partner-profile (partner principal))
    (map-get? partner-profiles partner)
)

(define-read-only (get-profit-entity-config (entity-id principal))
    (map-get? profit-entities entity-id)
)

(define-read-only (get-allocation-scheme-config (entity-id principal) (scheme-id uint))
    (map-get? allocation-schemes {entity-id: entity-id, scheme-id: scheme-id})
)

(define-read-only (get-platform-fee)
    (ok (var-get platform-fee))
)

(define-read-only (calculate-share (gross-earnings uint) (share-rate uint))
    (ok (/ (* gross-earnings share-rate) u10000))
)

(define-read-only (get-distribution-record (entity-id principal) (record-id uint))
    (map-get? distribution-records {entity-id: entity-id, record-id: record-id})
)

(define-read-only (get-distribution-count (entity-id principal))
    (ok (default-to u0 (map-get? record-counters entity-id)))
)

;; Public functions

;; Register as a partner
(define-public (register-partner)
    (let ((existing-profile (map-get? partner-profiles tx-sender)))
        (if (is-some existing-profile)
            err-entity-exists
            (begin
                (map-set partner-profiles tx-sender {
                    cumulative-earnings: u0,
                    distribution-events: u0,
                    profile-active: true
                })
                (ok true)
            )
        )
    )
)

;; Setup profit entity configuration
(define-public (setup-profit-entity (entity-id principal) (share-rate uint))
    (begin
        (asserts! (> share-rate u0) err-invalid-input)
        (asserts! (<= share-rate u5000) err-invalid-input) ;; Max 50%
        
        (map-set profit-entities entity-id {
            partner: tx-sender,
            share-rate: share-rate,
            entity-revenue: u0,
            entity-distributions: u0
        })
        (ok true)
    )
)

;; Update share rate (only by entity partner)
(define-public (update-share-rate (entity-id principal) (new-rate uint))
    (let (
        (entity-config (unwrap! (map-get? profit-entities entity-id) err-entity-not-found))
    )
        (asserts! (is-eq tx-sender (get partner entity-config)) err-access-denied)
        (asserts! (> new-rate u0) err-invalid-input)
        (asserts! (<= new-rate u5000) err-invalid-input)
        
        (map-set profit-entities entity-id
            (merge entity-config { share-rate: new-rate })
        )
        (ok true)
    )
)

;; Create allocation scheme configuration
(define-public (create-allocation-scheme (entity-id principal) (partners (list 10 principal)) (share-rates (list 10 uint)))
    (let (
        (scheme-id (default-to u0 (map-get? scheme-counters entity-id)))
        (rates-total (fold + share-rates u0))
    )
        (asserts! (is-eq rates-total u10000) err-invalid-distribution) ;; Must total 100%
        (asserts! (is-eq (len partners) (len share-rates)) err-invalid-distribution)
        (asserts! (> (len partners) u0) err-invalid-distribution)
        
        (map-set allocation-schemes 
            {entity-id: entity-id, scheme-id: scheme-id}
            {
                partners: partners,
                share-rates: share-rates,
                scheme-active: true
            }
        )
        (map-set scheme-counters entity-id (+ scheme-id u1))
        (ok scheme-id)
    )
)

;; Process distribution and allocate profit share
(define-public (process-entity-distribution (entity-id principal) (gross-earnings uint) (destination principal))
    (let (
        (entity-config (unwrap! (map-get? profit-entities entity-id) err-entity-not-found))
        (partner-share (/ (* gross-earnings (get share-rate entity-config)) u10000))
        (fee-amount (/ (* gross-earnings (var-get platform-fee)) u10000))
        (record-id (default-to u0 (map-get? record-counters entity-id)))
        (current-block stacks-block-height)
    )
        ;; Validate gross earnings is greater than zero
        (asserts! (> gross-earnings u0) err-invalid-input)
        
        ;; Transfer share to partner
        (try! (stx-transfer? partner-share tx-sender (get partner entity-config)))
        
        ;; Transfer platform fee
        (try! (stx-transfer? fee-amount tx-sender platform-controller))
        
        ;; Update profit entity statistics
        (map-set profit-entities entity-id
            (merge entity-config {
                entity-revenue: (+ (get entity-revenue entity-config) gross-earnings),
                entity-distributions: (+ (get entity-distributions entity-config) partner-share)
            })
        )
        
        ;; Update partner profile
        (match (map-get? partner-profiles (get partner entity-config))
            profile-data (map-set partner-profiles (get partner entity-config)
                (merge profile-data {
                    cumulative-earnings: (+ (get cumulative-earnings profile-data) partner-share),
                    distribution-events: (+ (get distribution-events profile-data) u1)
                })
            )
            false
        )
        
        ;; Record distribution
        (map-set distribution-records
            {entity-id: entity-id, record-id: record-id}
            {
                originator: tx-sender,
                destination: destination,
                gross-earnings: gross-earnings,
                net-distribution: partner-share,
                block-timestamp: current-block
            }
        )
        (map-set record-counters entity-id (+ record-id u1))
        
        (ok partner-share)
    )
)

;; Process distribution with allocation scheme
(define-public (process-scheme-distribution (entity-id principal) (scheme-id uint) (gross-earnings uint) (destination principal))
    (let (
        (scheme-config (unwrap! (map-get? allocation-schemes {entity-id: entity-id, scheme-id: scheme-id}) err-entity-not-found))
        (fee-amount (/ (* gross-earnings (var-get platform-fee)) u10000))
        (record-id (default-to u0 (map-get? record-counters entity-id)))
        (current-block stacks-block-height)
        (partners (get partners scheme-config))
        (share-rates (get share-rates scheme-config))
    )
        ;; Validate scheme is active
        (asserts! (get scheme-active scheme-config) err-access-denied)
        (asserts! (> gross-earnings u0) err-invalid-input)
        
        ;; Transfer platform fee
        (try! (stx-transfer? fee-amount tx-sender platform-controller))
        
        ;; Distribute to partners
        (try! (distribute-scheme-shares tx-sender partners share-rates gross-earnings))
        
        ;; Record distribution
        (map-set distribution-records
            {entity-id: entity-id, record-id: record-id}
            {
                originator: tx-sender,
                destination: destination,
                gross-earnings: gross-earnings,
                net-distribution: (- gross-earnings fee-amount),
                block-timestamp: current-block
            }
        )
        (map-set record-counters entity-id (+ record-id u1))
        
        (ok true)
    )
)

;; Helper function to distribute scheme shares
(define-private (distribute-scheme-shares (payer principal) (partners (list 10 principal)) (share-rates (list 10 uint)) (total-earnings uint))
    (let (
        (share-items (map build-share-item partners share-rates))
    )
        (fold process-scheme-transfer share-items (ok payer))
    )
)

;; Helper to build share item tuple
(define-private (build-share-item (partner principal) (share-rate uint))
    { partner: partner, share-rate: share-rate }
)

;; Helper to process individual scheme transfer
(define-private (process-scheme-transfer (item { partner: principal, share-rate: uint }) (payer-response (response principal uint)))
    (match payer-response
        payer (let (
            (transfer-amount (/ (* u1000000 (get share-rate item)) u10000))
        )
            (match (stx-transfer? transfer-amount payer (get partner item))
                success (ok payer)
                error (err error)
            )
        )
        error (err error)
    )
)

;; Admin function to update platform fee
(define-public (update-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender platform-controller) err-controller-only)
        (asserts! (<= new-fee u1000) err-invalid-input) ;; Max 10%
        (var-set platform-fee new-fee)
        (ok true)
    )
)

;; Disable allocation scheme configuration
(define-public (disable-allocation-scheme (entity-id principal) (scheme-id uint))
    (let (
        (scheme-config (unwrap! (map-get? allocation-schemes {entity-id: entity-id, scheme-id: scheme-id}) err-entity-not-found))
    )
        (map-set allocation-schemes
            {entity-id: entity-id, scheme-id: scheme-id}
            (merge scheme-config { scheme-active: false })
        )
        (ok true)
    )
)

;; Initialize contract
(begin
    (map-set partner-profiles platform-controller {
        cumulative-earnings: u0,
        distribution-events: u0,
        profile-active: true
    })
)