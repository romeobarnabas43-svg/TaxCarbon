;; TaxCarbon - Blockchain Carbon Taxation System
;; A transparent, automated carbon taxation and offset payment system

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-registered (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-report-not-found (err u105))
(define-constant err-already-paid (err u106))
(define-constant err-invalid-tier (err u107))
(define-constant err-invalid-dates (err u108))
(define-constant err-insufficient-credits (err u109))
(define-constant err-transfer-failed (err u110))

;; Data Variables
(define-data-var admin-address principal contract-owner)
(define-data-var total-emissions-reported uint u0)
(define-data-var total-tax-collected uint u0)
(define-data-var total-credits-issued uint u0)
(define-data-var total-credits-retired uint u0)
(define-data-var credit-price uint u100) ;; Price per credit in microSTX
(define-data-var next-entity-id uint u1)
(define-data-var next-report-id uint u1)

;; Data Maps

;; Entity registration: tracks organizations and individuals in the system
(define-map entities
  { entity-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    entity-type: (string-ascii 50),
    registered-at: uint,
    total-emissions: uint,
    total-tax-paid: uint,
    active: bool
  }
)

;; Principal to entity ID mapping
(define-map principal-to-entity
  { owner: principal }
  { entity-id: uint }
)

;; Emissions reports: tracks periodic emissions reporting
(define-map emissions-reports
  { report-id: uint }
  {
    entity-id: uint,
    emissions-amount: uint,
    report-period-start: uint,
    report-period-end: uint,
    reported-at: uint,
    tax-due: uint,
    tax-paid: bool,
    paid-at: uint
  }
)

;; Entity reports: maps entity to their report IDs
(define-map entity-reports
  { entity-id: uint, report-index: uint }
  { report-id: uint }
)

;; Entity report counts
(define-map entity-report-count
  { entity-id: uint }
  { count: uint }
)

;; Tax rates by emission tier (in microSTX per ton)
(define-map tax-rates
  { tier: uint }
  { rate: uint }
)

;; Carbon credit balances
(define-map credit-balances
  { owner: principal }
  { balance: uint }
)

;; Credit retirement records
(define-map credit-retirements
  { owner: principal, retirement-id: uint }
  {
    amount: uint,
    report-id: uint,
    retired-at: uint
  }
)

;; Retirement count per owner
(define-map retirement-counts
  { owner: principal }
  { count: uint }
)

;; Initialize tax rates
;; Tier 1: 0-1000 tons = 10 STX per ton
;; Tier 2: 1001-5000 tons = 15 STX per ton
;; Tier 3: 5001-10000 tons = 25 STX per ton
;; Tier 4: 10001+ tons = 40 STX per ton
(map-set tax-rates { tier: u1 } { rate: u10000000 })
(map-set tax-rates { tier: u2 } { rate: u15000000 })
(map-set tax-rates { tier: u3 } { rate: u25000000 })
(map-set tax-rates { tier: u4 } { rate: u40000000 })

;; Private Functions

;; Check if caller is admin
(define-private (is-admin)
  (is-eq tx-sender (var-get admin-address))
)

;; Get entity ID for a principal
(define-private (get-entity-id-by-principal (owner principal))
  (match (map-get? principal-to-entity { owner: owner })
    entry (some (get entity-id entry))
    none
  )
)

;; Calculate tax tier based on emissions
(define-private (get-tax-tier (emissions uint))
  (if (<= emissions u1000)
    u1
    (if (<= emissions u5000)
      u2
      (if (<= emissions u10000)
        u3
        u4
      )
    )
  )
)

;; Calculate tax due for emissions amount
(define-private (calculate-tax-amount (emissions uint))
  (let
    (
      (tier (get-tax-tier emissions))
      (rate-data (unwrap-panic (map-get? tax-rates { tier: tier })))
      (rate (get rate rate-data))
    )
    (* emissions rate)
  )
)

;; Public Functions

;; Register a new entity in the carbon tax system
(define-public (register-entity (name (string-ascii 100)) (entity-type (string-ascii 50)))
  (let
    (
      (caller tx-sender)
      (entity-id (var-get next-entity-id))
    )
    ;; Check if already registered
    (asserts! (is-none (get-entity-id-by-principal caller)) err-already-registered)
    
    ;; Create entity record
    (map-set entities
      { entity-id: entity-id }
      {
        owner: caller,
        name: name,
        entity-type: entity-type,
        registered-at: stacks-block-height,
        total-emissions: u0,
        total-tax-paid: u0,
        active: true
      }
    )
    
    ;; Map principal to entity ID
    (map-set principal-to-entity
      { owner: caller }
      { entity-id: entity-id }
    )
    
    ;; Initialize report count
    (map-set entity-report-count
      { entity-id: entity-id }
      { count: u0 }
    )
    
    ;; Increment entity ID
    (var-set next-entity-id (+ entity-id u1))
    
    (ok entity-id)
  )
)

;; Report emissions for a period
(define-public (report-emissions (emissions-amount uint) (period-start uint) (period-end uint))
  (let
    (
      (caller tx-sender)
      (entity-id-opt (get-entity-id-by-principal caller))
      (report-id (var-get next-report-id))
    )
    ;; Validate registration
    (asserts! (is-some entity-id-opt) err-not-registered)
    (let
      (
        (entity-id (unwrap-panic entity-id-opt))
        (entity-data (unwrap-panic (map-get? entities { entity-id: entity-id })))
        (tax-due (calculate-tax-amount emissions-amount))
        (report-count-data (unwrap-panic (map-get? entity-report-count { entity-id: entity-id })))
        (report-count (get count report-count-data))
      )
      ;; Validate inputs
      (asserts! (> emissions-amount u0) err-invalid-amount)
      (asserts! (< period-start period-end) err-invalid-dates)
      
      ;; Create emissions report
      (map-set emissions-reports
        { report-id: report-id }
        {
          entity-id: entity-id,
          emissions-amount: emissions-amount,
          report-period-start: period-start,
          report-period-end: period-end,
          reported-at: stacks-block-height,
          tax-due: tax-due,
          tax-paid: false,
          paid-at: u0
        }
      )
      
      ;; Link report to entity
      (map-set entity-reports
        { entity-id: entity-id, report-index: report-count }
        { report-id: report-id }
      )
      
      ;; Update entity report count
      (map-set entity-report-count
        { entity-id: entity-id }
        { count: (+ report-count u1) }
      )
      
      ;; Update entity total emissions
      (map-set entities
        { entity-id: entity-id }
        (merge entity-data { total-emissions: (+ (get total-emissions entity-data) emissions-amount) })
      )
      
      ;; Update global stats
      (var-set total-emissions-reported (+ (var-get total-emissions-reported) emissions-amount))
      (var-set next-report-id (+ report-id u1))
      
      (ok report-id)
    )
  )
)

;; Pay carbon tax for a specific emissions report
(define-public (pay-carbon-tax (report-id uint))
  (let
    (
      (caller tx-sender)
      (report-data-opt (map-get? emissions-reports { report-id: report-id }))
    )
    ;; Validate report exists
    (asserts! (is-some report-data-opt) err-report-not-found)
    (let
      (
        (report-data (unwrap-panic report-data-opt))
        (entity-id (get entity-id report-data))
        (entity-data (unwrap-panic (map-get? entities { entity-id: entity-id })))
        (tax-due (get tax-due report-data))
      )
      ;; Validate caller owns this report
      (asserts! (is-eq caller (get owner entity-data)) err-owner-only)
      
      ;; Validate not already paid
      (asserts! (not (get tax-paid report-data)) err-already-paid)
      
      ;; Transfer tax payment to contract
      (try! (stx-transfer? tax-due caller (as-contract tx-sender)))
      
      ;; Update report as paid
      (map-set emissions-reports
        { report-id: report-id }
        (merge report-data {
          tax-paid: true,
          paid-at: stacks-block-height
        })
      )
      
      ;; Update entity total tax paid
      (map-set entities
        { entity-id: entity-id }
        (merge entity-data { total-tax-paid: (+ (get total-tax-paid entity-data) tax-due) })
      )
      
      ;; Update global tax collected
      (var-set total-tax-collected (+ (var-get total-tax-collected) tax-due))
      
      (ok true)
    )
  )
)

;; Purchase carbon credits
(define-public (purchase-credits (amount uint))
  (let
    (
      (caller tx-sender)
      (price (var-get credit-price))
      (total-cost (* amount price))
      (current-balance (default-to u0 (get balance (map-get? credit-balances { owner: caller }))))
    )
    ;; Validate amount
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer payment to contract
    (try! (stx-transfer? total-cost caller (as-contract tx-sender)))
    
    ;; Update credit balance
    (map-set credit-balances
      { owner: caller }
      { balance: (+ current-balance amount) }
    )
    
    ;; Update global credits issued
    (var-set total-credits-issued (+ (var-get total-credits-issued) amount))
    
    (ok amount)
  )
)

;; Retire carbon credits to offset emissions
(define-public (retire-credits (amount uint) (report-id uint))
  (let
    (
      (caller tx-sender)
      (current-balance (default-to u0 (get balance (map-get? credit-balances { owner: caller }))))
      (retirement-count (default-to u0 (get count (map-get? retirement-counts { owner: caller }))))
    )
    ;; Validate amount and balance
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= current-balance amount) err-insufficient-credits)
    
    ;; Validate report exists
    (asserts! (is-some (map-get? emissions-reports { report-id: report-id })) err-report-not-found)
    
    ;; Deduct credits from balance
    (map-set credit-balances
      { owner: caller }
      { balance: (- current-balance amount) }
    )
    
    ;; Record retirement
    (map-set credit-retirements
      { owner: caller, retirement-id: retirement-count }
      {
        amount: amount,
        report-id: report-id,
        retired-at: stacks-block-height
      }
    )
    
    ;; Update retirement count
    (map-set retirement-counts
      { owner: caller }
      { count: (+ retirement-count u1) }
    )
    
    ;; Update global retired credits
    (var-set total-credits-retired (+ (var-get total-credits-retired) amount))
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get entity information by entity ID
(define-read-only (get-entity-info (entity-id uint))
  (map-get? entities { entity-id: entity-id })
)

;; Get entity information by principal
(define-read-only (get-entity-by-principal (owner principal))
  (match (get-entity-id-by-principal owner)
    entity-id (map-get? entities { entity-id: entity-id })
    none
  )
)

;; Get emissions report details
(define-read-only (get-emissions-report (report-id uint))
  (map-get? emissions-reports { report-id: report-id })
)

;; Get tax rate for a specific tier
(define-read-only (get-tax-rate (tier uint))
  (map-get? tax-rates { tier: tier })
)

;; Get carbon credit balance
(define-read-only (get-credit-balance (owner principal))
  (default-to u0 (get balance (map-get? credit-balances { owner: owner })))
)

;; Calculate tax due for a given emissions amount
(define-read-only (calculate-tax-due (emissions uint))
  (ok (calculate-tax-amount emissions))
)

;; Get current credit price
(define-read-only (get-credit-price)
  (ok (var-get credit-price))
)

;; Get total system statistics
(define-read-only (get-total-stats)
  (ok {
    total-emissions: (var-get total-emissions-reported),
    total-tax-collected: (var-get total-tax-collected),
    total-credits-issued: (var-get total-credits-issued),
    total-credits-retired: (var-get total-credits-retired),
    credit-price: (var-get credit-price)
  })
)

;; Get entity's report by index
(define-read-only (get-entity-report-by-index (entity-id uint) (report-index uint))
  (match (map-get? entity-reports { entity-id: entity-id, report-index: report-index })
    entry (map-get? emissions-reports { report-id: (get report-id entry) })
    none
  )
)

;; Get entity report count
(define-read-only (get-entity-report-count (entity-id uint))
  (default-to u0 (get count (map-get? entity-report-count { entity-id: entity-id })))
)

;; Get retirement record
(define-read-only (get-retirement-record (owner principal) (retirement-id uint))
  (map-get? credit-retirements { owner: owner, retirement-id: retirement-id })
)

;; Get retirement count for owner
(define-read-only (get-retirement-count (owner principal))
  (default-to u0 (get count (map-get? retirement-counts { owner: owner })))
)

;; Admin Functions

;; Update tax rate for a specific tier
(define-public (set-tax-rate (tier uint) (rate uint))
  (begin
    (asserts! (is-admin) err-owner-only)
    (asserts! (and (>= tier u1) (<= tier u4)) err-invalid-tier)
    (asserts! (> rate u0) err-invalid-amount)
    (ok (map-set tax-rates { tier: tier } { rate: rate }))
  )
)

;; Update carbon credit price
(define-public (set-credit-price (new-price uint))
  (begin
    (asserts! (is-admin) err-owner-only)
    (asserts! (> new-price u0) err-invalid-amount)
    (ok (var-set credit-price new-price))
  )
)

;; Transfer admin privileges
(define-public (update-admin (new-admin principal))
  (begin
    (asserts! (is-admin) err-owner-only)
    (ok (var-set admin-address new-admin))
  )
)

;; Get current admin
(define-read-only (get-admin)
  (ok (var-get admin-address))
)

;; title: carbon-tax
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

