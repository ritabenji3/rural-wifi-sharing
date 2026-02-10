;; Rural Internet Service Sharing Platform
;; A decentralized system for managing shared Wi-Fi networks with usage-based billing

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-hotspot-inactive (err u106))
(define-constant err-invalid-price (err u107))
(define-constant err-contract-paused (err u108))
(define-constant err-invalid-percentage (err u109))
(define-constant err-no-balance (err u110))

;; Data Variables
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee
(define-data-var contract-paused bool false)
(define-data-var total-hotspots uint u0)
(define-data-var total-users uint u0)
(define-data-var total-data-served uint u0)
(define-data-var platform-revenue uint u0)

;; Data Maps

;; Hotspot information
(define-map hotspots
  { hotspot-id: uint }
  {
    provider: principal,
    hotspot-name: (string-ascii 50),
    location: (string-ascii 100),
    price-per-mb: uint,
    is-active: bool,
    total-data-served: uint,
    revenue-earned: uint,
    registered-at: uint
  }
)

;; User data balances per hotspot
(define-map user-balances
  { user: principal, hotspot-id: uint }
  {
    data-balance-mb: uint,
    total-purchased: uint,
    total-consumed: uint,
    last-activity: uint
  }
)

;; User profiles
(define-map user-profiles
  { user: principal }
  {
    total-spent: uint,
    total-data-consumed: uint,
    active-hotspots: uint,
    registered-at: uint
  }
)

;; Provider profiles
(define-map provider-profiles
  { provider: principal }
  {
    total-hotspots: uint,
    total-revenue: uint,
    withdrawable-balance: uint,
    total-withdrawn: uint
  }
)

;; Usage sessions
(define-map usage-sessions
  { session-id: (string-ascii 64) }
  {
    user: principal,
    hotspot-id: uint,
    data-consumed-mb: uint,
    cost: uint,
    timestamp: uint,
    verified: bool
  }
)

;; Read-only functions

(define-read-only (get-hotspot-info (hotspot-id uint))
  (map-get? hotspots { hotspot-id: hotspot-id })
)

(define-read-only (get-user-balance (user principal) (hotspot-id uint))
  (map-get? user-balances { user: user, hotspot-id: hotspot-id })
)

(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles { user: user })
)

(define-read-only (get-provider-profile (provider principal))
  (map-get? provider-profiles { provider: provider })
)

(define-read-only (get-session-info (session-id (string-ascii 64)))
  (map-get? usage-sessions { session-id: session-id })
)

(define-read-only (get-platform-fee-percentage)
  (ok (var-get platform-fee-percentage))
)

(define-read-only (get-contract-stats)
  (ok {
    total-hotspots: (var-get total-hotspots),
    total-users: (var-get total-users),
    total-data-served: (var-get total-data-served),
    platform-revenue: (var-get platform-revenue),
    is-paused: (var-get contract-paused)
  })
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (calculate-cost (data-mb uint) (price-per-mb uint))
  (ok (* data-mb price-per-mb))
)

(define-read-only (calculate-platform-fee (amount uint))
  (ok (/ (* amount (var-get platform-fee-percentage)) u100))
)

;; Private functions

(define-private (check-paused)
  (if (var-get contract-paused)
    err-contract-paused
    (ok true)
  )
)

;; Public functions

;; Register a new Wi-Fi hotspot
(define-public (register-hotspot (hotspot-name (string-ascii 50)) (location (string-ascii 100)) (price-per-mb uint))
  (let
    (
      (new-hotspot-id (+ (var-get total-hotspots) u1))
      (provider-data (default-to
        { total-hotspots: u0, total-revenue: u0, withdrawable-balance: u0, total-withdrawn: u0 }
        (map-get? provider-profiles { provider: tx-sender })
      ))
    )
    (try! (check-paused))
    (asserts! (> price-per-mb u0) err-invalid-price)
    
    (map-set hotspots
      { hotspot-id: new-hotspot-id }
      {
        provider: tx-sender,
        hotspot-name: hotspot-name,
        location: location,
        price-per-mb: price-per-mb,
        is-active: true,
        total-data-served: u0,
        revenue-earned: u0,
        registered-at: stacks-block-height
      }
    )
    
    (map-set provider-profiles
      { provider: tx-sender }
      (merge provider-data { total-hotspots: (+ (get total-hotspots provider-data) u1) })
    )
    
    (var-set total-hotspots new-hotspot-id)
    (ok new-hotspot-id)
  )
)

;; Update hotspot pricing
(define-public (update-hotspot-price (hotspot-id uint) (new-price-per-mb uint))
  (let
    (
      (hotspot-data (unwrap! (map-get? hotspots { hotspot-id: hotspot-id }) err-not-found))
    )
    (try! (check-paused))
    (asserts! (is-eq tx-sender (get provider hotspot-data)) err-unauthorized)
    (asserts! (> new-price-per-mb u0) err-invalid-price)
    
    (map-set hotspots
      { hotspot-id: hotspot-id }
      (merge hotspot-data { price-per-mb: new-price-per-mb })
    )
    (ok true)
  )
)

;; Toggle hotspot active status
(define-public (toggle-hotspot-status (hotspot-id uint))
  (let
    (
      (hotspot-data (unwrap! (map-get? hotspots { hotspot-id: hotspot-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get provider hotspot-data)) err-unauthorized)
    
    (map-set hotspots
      { hotspot-id: hotspot-id }
      (merge hotspot-data { is-active: (not (get is-active hotspot-data)) })
    )
    (ok (not (get is-active hotspot-data)))
  )
)

;; Purchase data from a hotspot
(define-public (purchase-data (hotspot-id uint) (data-mb uint))
  (let
    (
      (hotspot-data (unwrap! (map-get? hotspots { hotspot-id: hotspot-id }) err-not-found))
      (cost (* data-mb (get price-per-mb hotspot-data)))
      (platform-fee (/ (* cost (var-get platform-fee-percentage)) u100))
      (provider-payment (- cost platform-fee))
      (user-balance-data (default-to
        { data-balance-mb: u0, total-purchased: u0, total-consumed: u0, last-activity: stacks-block-height }
        (map-get? user-balances { user: tx-sender, hotspot-id: hotspot-id })
      ))
      (user-profile-data (default-to
        { total-spent: u0, total-data-consumed: u0, active-hotspots: u0, registered-at: stacks-block-height }
        (map-get? user-profiles { user: tx-sender })
      ))
      (provider-profile-data (unwrap! (map-get? provider-profiles { provider: (get provider hotspot-data) }) err-not-found))
    )
    (try! (check-paused))
    (asserts! (get is-active hotspot-data) err-hotspot-inactive)
    (asserts! (> data-mb u0) err-invalid-amount)
    (asserts! (> cost u0) err-invalid-amount)
    
    ;; Transfer payment
    (try! (stx-transfer? cost tx-sender (as-contract tx-sender)))
    
    ;; Update user balance
    (map-set user-balances
      { user: tx-sender, hotspot-id: hotspot-id }
      {
        data-balance-mb: (+ (get data-balance-mb user-balance-data) data-mb),
        total-purchased: (+ (get total-purchased user-balance-data) data-mb),
        total-consumed: (get total-consumed user-balance-data),
        last-activity: stacks-block-height
      }
    )
    
    ;; Update user profile
    (map-set user-profiles
      { user: tx-sender }
      (merge user-profile-data { total-spent: (+ (get total-spent user-profile-data) cost) })
    )
    
    ;; Update provider profile
    (map-set provider-profiles
      { provider: (get provider hotspot-data) }
      (merge provider-profile-data {
        withdrawable-balance: (+ (get withdrawable-balance provider-profile-data) provider-payment)
      })
    )
    
    ;; Update platform revenue
    (var-set platform-revenue (+ (var-get platform-revenue) platform-fee))
    
    ;; Increment user count if new user
    (if (is-eq (get total-purchased user-balance-data) u0)
      (var-set total-users (+ (var-get total-users) u1))
      true
    )
    
    (ok { data-purchased: data-mb, cost: cost, platform-fee: platform-fee })
  )
)

;; Record data usage (called by IoT devices or oracles)
(define-public (record-usage (hotspot-id uint) (session-id (string-ascii 64)) (data-consumed-mb uint) (timestamp uint))
  (let
    (
      (hotspot-data (unwrap! (map-get? hotspots { hotspot-id: hotspot-id }) err-not-found))
      (user-balance-data (unwrap! (map-get? user-balances { user: tx-sender, hotspot-id: hotspot-id }) err-not-found))
      (cost (* data-consumed-mb (get price-per-mb hotspot-data)))
      (user-profile-data (unwrap! (map-get? user-profiles { user: tx-sender }) err-not-found))
      (provider-profile-data (unwrap! (map-get? provider-profiles { provider: (get provider hotspot-data) }) err-not-found))
    )
    (try! (check-paused))
    (asserts! (get is-active hotspot-data) err-hotspot-inactive)
    (asserts! (>= (get data-balance-mb user-balance-data) data-consumed-mb) err-insufficient-balance)
    (asserts! (> data-consumed-mb u0) err-invalid-amount)
    
    ;; Update user balance
    (map-set user-balances
      { user: tx-sender, hotspot-id: hotspot-id }
      {
        data-balance-mb: (- (get data-balance-mb user-balance-data) data-consumed-mb),
        total-purchased: (get total-purchased user-balance-data),
        total-consumed: (+ (get total-consumed user-balance-data) data-consumed-mb),
        last-activity: stacks-block-height
      }
    )
    
    ;; Update hotspot data
    (map-set hotspots
      { hotspot-id: hotspot-id }
      (merge hotspot-data {
        total-data-served: (+ (get total-data-served hotspot-data) data-consumed-mb),
        revenue-earned: (+ (get revenue-earned hotspot-data) cost)
      })
    )
    
    ;; Update user profile
    (map-set user-profiles
      { user: tx-sender }
      (merge user-profile-data {
        total-data-consumed: (+ (get total-data-consumed user-profile-data) data-consumed-mb)
      })
    )
    
    ;; Update provider profile revenue
    (map-set provider-profiles
      { provider: (get provider hotspot-data) }
      (merge provider-profile-data {
        total-revenue: (+ (get total-revenue provider-profile-data) cost)
      })
    )
    
    ;; Record session
    (map-set usage-sessions
      { session-id: session-id }
      {
        user: tx-sender,
        hotspot-id: hotspot-id,
        data-consumed-mb: data-consumed-mb,
        cost: cost,
        timestamp: timestamp,
        verified: true
      }
    )
    
    ;; Update global stats
    (var-set total-data-served (+ (var-get total-data-served) data-consumed-mb))
    
    (ok { data-consumed: data-consumed-mb, cost: cost, remaining-balance: (- (get data-balance-mb user-balance-data) data-consumed-mb) })
  )
)

;; Provider withdraws earnings
(define-public (withdraw-earnings)
  (let
    (
      (provider-data (unwrap! (map-get? provider-profiles { provider: tx-sender }) err-not-found))
      (withdrawable (get withdrawable-balance provider-data))
    )
    (try! (check-paused))
    (asserts! (> withdrawable u0) err-no-balance)
    
    ;; Transfer funds to provider
    (try! (as-contract (stx-transfer? withdrawable tx-sender tx-sender)))
    
    ;; Update provider profile
    (map-set provider-profiles
      { provider: tx-sender }
      (merge provider-data {
        withdrawable-balance: u0,
        total-withdrawn: (+ (get total-withdrawn provider-data) withdrawable)
      })
    )
    
    (ok withdrawable)
  )
)

;; Refund unused data balance
(define-public (refund-data-balance (hotspot-id uint))
  (let
    (
      (hotspot-data (unwrap! (map-get? hotspots { hotspot-id: hotspot-id }) err-not-found))
      (user-balance-data (unwrap! (map-get? user-balances { user: tx-sender, hotspot-id: hotspot-id }) err-not-found))
      (data-balance (get data-balance-mb user-balance-data))
      (refund-amount (* data-balance (get price-per-mb hotspot-data)))
      (platform-fee (/ (* refund-amount (var-get platform-fee-percentage)) u100))
      (net-refund (- refund-amount platform-fee))
    )
    (try! (check-paused))
    (asserts! (> data-balance u0) err-no-balance)
    
    ;; Transfer refund
    (try! (as-contract (stx-transfer? net-refund tx-sender tx-sender)))
    
    ;; Clear user balance
    (map-set user-balances
      { user: tx-sender, hotspot-id: hotspot-id }
      (merge user-balance-data { data-balance-mb: u0 })
    )
    
    (ok { refunded-data: data-balance, refund-amount: net-refund, fee: platform-fee })
  )
)

;; Admin functions

(define-public (set-platform-fee (new-percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-percentage u20) err-invalid-percentage)
    (var-set platform-fee-percentage new-percentage)
    (ok true)
  )
)

(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

(define-public (withdraw-platform-revenue)
  (let
    (
      (revenue (var-get platform-revenue))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> revenue u0) err-no-balance)
    
    (try! (as-contract (stx-transfer? revenue tx-sender contract-owner)))
    (var-set platform-revenue u0)
    (ok revenue)
  )
)

;; title: rural-wifi-network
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

