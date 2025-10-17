;; title: container-investment-waste-calculator
;; version: 1.0.0
;; summary: Quantifies the cost-per-use of glass meal prep containers currently serving as leftover storage
;; description: A comprehensive tracking system for meal prep container investments and their actual ROI

;; traits
;;

;; token definitions
;;

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-insufficient-balance (err u104))

;; Maximum containers per user
(define-constant max-containers-per-user u50)

;; Container status constants
(define-constant status-active u1)
(define-constant status-stored u2)
(define-constant status-lost u3)
(define-constant status-broken u4)

;; data vars
(define-data-var next-container-id uint u1)
(define-data-var total-containers uint u0)
(define-data-var total-investment uint u0)
(define-data-var total-usage-events uint u0)

;; data maps
;; Container registry with comprehensive tracking
(define-map containers
  { container-id: uint }
  {
    owner: principal,
    purchase-date: uint,
    purchase-cost: uint,
    description: (string-ascii 100),
    usage-count: uint,
    last-used: uint,
    status: uint,
    current-contents: (optional (string-ascii 50)),
    estimated-lifespan: uint,
    maintenance-cost: uint
  }
)

;; User container ownership tracking
(define-map user-containers
  { owner: principal }
  { container-count: uint, total-invested: uint, total-uses: uint }
)

;; Container usage history
(define-map usage-history
  { container-id: uint, usage-id: uint }
  {
    usage-date: uint,
    usage-type: (string-ascii 30),
    contents: (string-ascii 50),
    success: bool
  }
)

;; Next usage ID for each container
(define-map container-usage-counter
  { container-id: uint }
  { next-usage-id: uint }
)

;; Container categories for analysis
(define-map container-categories
  { category: (string-ascii 20) }
  { container-count: uint, total-cost: uint, avg-usage: uint }
)

;; public functions

;; Register a new meal prep container
(define-public (register-container (cost uint) (description (string-ascii 100)) (estimated-lifespan uint))
  (let (
    (container-id (var-get next-container-id))
    (caller tx-sender)
    (current-user-data (default-to { container-count: u0, total-invested: u0, total-uses: u0 }
                                   (map-get? user-containers { owner: caller })))
  )
    (asserts! (> cost u0) err-invalid-input)
    (asserts! (> estimated-lifespan u0) err-invalid-input)
    (asserts! (< (get container-count current-user-data) max-containers-per-user) err-invalid-input)
    (asserts! (<= (len description) u100) err-invalid-input)
    
    ;; Create container record
    (map-set containers
      { container-id: container-id }
      {
        owner: caller,
        purchase-date: stacks-block-height,
        purchase-cost: cost,
        description: description,
        usage-count: u0,
        last-used: u0,
        status: status-active,
        current-contents: none,
        estimated-lifespan: estimated-lifespan,
        maintenance-cost: u0
      }
    )
    
    ;; Initialize usage counter
    (map-set container-usage-counter
      { container-id: container-id }
      { next-usage-id: u1 }
    )
    
    ;; Update user data
    (map-set user-containers
      { owner: caller }
      {
        container-count: (+ (get container-count current-user-data) u1),
        total-invested: (+ (get total-invested current-user-data) cost),
        total-uses: (get total-uses current-user-data)
      }
    )
    
    ;; Update global counters
    (var-set next-container-id (+ container-id u1))
    (var-set total-containers (+ (var-get total-containers) u1))
    (var-set total-investment (+ (var-get total-investment) cost))
    
    (ok container-id)
  )
)

;; Log container usage
(define-public (log-usage (container-id uint) (usage-type (string-ascii 30)) (contents (string-ascii 50)) (success bool))
  (let (
    (container-data (unwrap! (map-get? containers { container-id: container-id }) err-not-found))
    (usage-counter (default-to { next-usage-id: u1 }
                               (map-get? container-usage-counter { container-id: container-id })))
    (usage-id (get next-usage-id usage-counter))
    (caller tx-sender)
    (current-user-data (unwrap! (map-get? user-containers { owner: caller }) err-not-found))
  )
    (asserts! (is-eq (get owner container-data) caller) err-owner-only)
    (asserts! (<= (len usage-type) u30) err-invalid-input)
    (asserts! (<= (len contents) u50) err-invalid-input)
    
    ;; Record usage event
    (map-set usage-history
      { container-id: container-id, usage-id: usage-id }
      {
        usage-date: stacks-block-height,
        usage-type: usage-type,
        contents: contents,
        success: success
      }
    )
    
    ;; Update container data
    (map-set containers
      { container-id: container-id }
      (merge container-data {
        usage-count: (+ (get usage-count container-data) u1),
        last-used: stacks-block-height,
        current-contents: (some contents)
      })
    )
    
    ;; Update usage counter
    (map-set container-usage-counter
      { container-id: container-id }
      { next-usage-id: (+ usage-id u1) }
    )
    
    ;; Update user usage count
    (map-set user-containers
      { owner: caller }
      (merge current-user-data {
        total-uses: (+ (get total-uses current-user-data) u1)
      })
    )
    
    ;; Update global usage events
    (var-set total-usage-events (+ (var-get total-usage-events) u1))
    
    (ok usage-id)
  )
)

;; Update container status
(define-public (update-container-status (container-id uint) (new-status uint))
  (let (
    (container-data (unwrap! (map-get? containers { container-id: container-id }) err-not-found))
    (caller tx-sender)
  )
    (asserts! (is-eq (get owner container-data) caller) err-owner-only)
    (asserts! (or (is-eq new-status status-active)
                  (is-eq new-status status-stored)
                  (is-eq new-status status-lost)
                  (is-eq new-status status-broken)) err-invalid-input)
    
    (map-set containers
      { container-id: container-id }
      (merge container-data { status: new-status })
    )
    
    (ok true)
  )
)

;; Add maintenance cost
(define-public (add-maintenance-cost (container-id uint) (cost uint))
  (let (
    (container-data (unwrap! (map-get? containers { container-id: container-id }) err-not-found))
    (caller tx-sender)
  )
    (asserts! (is-eq (get owner container-data) caller) err-owner-only)
    (asserts! (> cost u0) err-invalid-input)
    
    (map-set containers
      { container-id: container-id }
      (merge container-data {
        maintenance-cost: (+ (get maintenance-cost container-data) cost)
      })
    )
    
    (ok true)
  )
)

;; read only functions

;; Get container details
(define-read-only (get-container (container-id uint))
  (map-get? containers { container-id: container-id })
)

;; Calculate cost per use for a container
(define-read-only (get-cost-per-use (container-id uint))
  (match (map-get? containers { container-id: container-id })
    container-data
    (let (
      (total-cost (+ (get purchase-cost container-data) (get maintenance-cost container-data)))
      (usage-count (get usage-count container-data))
    )
      (if (is-eq usage-count u0)
        (ok { cost-per-use: total-cost, usage-count: u0, efficiency-rating: u0 })
        (ok {
          cost-per-use: (/ total-cost usage-count),
          usage-count: usage-count,
          efficiency-rating: (/ (* usage-count u100) (get estimated-lifespan container-data))
        })
      )
    )
    err-not-found
  )
)

;; Get user container statistics
(define-read-only (get-user-stats (user principal))
  (match (map-get? user-containers { owner: user })
    user-data
    (let (
      (container-count (get container-count user-data))
      (total-invested (get total-invested user-data))
      (total-uses (get total-uses user-data))
    )
      (ok {
        container-count: container-count,
        total-invested: total-invested,
        total-uses: total-uses,
        avg-cost-per-container: (if (is-eq container-count u0) u0 (/ total-invested container-count)),
        avg-uses-per-container: (if (is-eq container-count u0) u0 (/ total-uses container-count)),
        investment-efficiency: (if (is-eq total-invested u0) u0 (/ total-uses total-invested))
      })
    )
    err-not-found
  )
)

;; Get usage history for a container
(define-read-only (get-usage-history (container-id uint) (usage-id uint))
  (map-get? usage-history { container-id: container-id, usage-id: usage-id })
)

;; Get global statistics
(define-read-only (get-global-stats)
  (let (
    (containers-count (var-get total-containers))
    (investment-total (var-get total-investment))
    (usage-events-total (var-get total-usage-events))
  )
    (ok {
      total-containers: containers-count,
      total-investment: investment-total,
      total-usage-events: usage-events-total,
      avg-investment-per-container: (if (is-eq containers-count u0) u0 (/ investment-total containers-count)),
      avg-uses-per-container: (if (is-eq containers-count u0) u0 (/ usage-events-total containers-count)),
      global-efficiency: (if (is-eq investment-total u0) u0 (/ usage-events-total investment-total))
    })
  )
)

;; Check if container exists and is owned by user
(define-read-only (is-container-owner (container-id uint) (user principal))
  (match (map-get? containers { container-id: container-id })
    container-data
    (is-eq (get owner container-data) user)
    false
  )
)

;; Get container ROI analysis
(define-read-only (get-roi-analysis (container-id uint))
  (match (map-get? containers { container-id: container-id })
    container-data
    (let (
      (total-cost (+ (get purchase-cost container-data) (get maintenance-cost container-data)))
      (usage-count (get usage-count container-data))
      (days-owned (- stacks-block-height (get purchase-date container-data)))
      (estimated-lifespan (get estimated-lifespan container-data))
    )
      (ok {
        total-cost: total-cost,
        current-uses: usage-count,
        days-owned: days-owned,
        uses-per-day: (if (is-eq days-owned u0) u0 (/ usage-count days-owned)),
        projected-lifetime-uses: (if (is-eq days-owned u0) u0 (/ (* usage-count estimated-lifespan) days-owned)),
        break-even-uses: (/ total-cost u10), ;; Assuming $0.10 value per use
        roi-percentage: (if (is-eq total-cost u0) u0 (/ (* usage-count u1000) total-cost))
      })
    )
    err-not-found
  )
)

;; private functions

;; Helper function to calculate container age
(define-private (calculate-container-age (container-id uint))
  (match (map-get? containers { container-id: container-id })
    container-data
    (- stacks-block-height (get purchase-date container-data))
    u0
  )
)

;; Helper function to determine container efficiency tier
(define-private (get-efficiency-tier (usage-count uint) (estimated-lifespan uint))
  (let (
    (efficiency-ratio (/ (* usage-count u100) estimated-lifespan))
  )
    (if (>= efficiency-ratio u80)
      "excellent"
      (if (>= efficiency-ratio u60)
        "good"
        (if (>= efficiency-ratio u40)
          "average"
          (if (>= efficiency-ratio u20)
            "poor"
            "terrible"
          )
        )
      )
    )
  )
)
