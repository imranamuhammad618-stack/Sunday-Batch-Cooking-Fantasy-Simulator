;; title: recipe-bookmark-to-actual-cooking-ratio
;; version: 1.0.0
;; summary: Measures the exponential growth of saved 'quick healthy meals' versus the steady diet of cereal for dinner
;; description: A reality-check system that tracks recipe bookmarking behavior against actual cooking frequency

;; traits
;;

;; token definitions
;;

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-already-exists (err u203))
(define-constant err-insufficient-data (err u204))

;; Recipe complexity levels
(define-constant complexity-simple u1)
(define-constant complexity-medium u2)
(define-constant complexity-hard u3)
(define-constant complexity-expert u4)

;; Cooking outcome types
(define-constant outcome-success u1)
(define-constant outcome-partial u2)
(define-constant outcome-failure u3)
(define-constant outcome-abandoned u4)

;; Alternative meal constants
(define-constant alt-meal-cereal u1)
(define-constant alt-meal-delivery u2)
(define-constant alt-meal-frozen u3)
(define-constant alt-meal-snacks u4)
(define-constant alt-meal-leftovers u5)

;; data vars
(define-data-var next-recipe-id uint u1)
(define-data-var total-bookmarks uint u0)
(define-data-var total-cooking-attempts uint u0)
(define-data-var total-successful-cooks uint u0)
(define-data-var total-alternative-meals uint u0)
(define-data-var total-users uint u0)

;; Weekly tracking
(define-data-var current-week uint u0)

;; data maps
;; Recipe bookmark registry
(define-map recipes
  { recipe-id: uint }
  {
    owner: principal,
    title: (string-ascii 100),
    bookmark-date: uint,
    complexity: uint,
    estimated-time: uint,
    cooking-attempts: uint,
    successful-attempts: uint,
    last-attempted: uint,
    tags: (string-ascii 100),
    source-url: (optional (string-ascii 200))
  }
)

;; User cooking statistics
(define-map user-stats
  { owner: principal }
  {
    total-bookmarks: uint,
    total-attempts: uint,
    successful-cooks: uint,
    alternative-meals: uint,
    weekly-bookmarks: uint,
    weekly-attempts: uint,
    last-activity: uint,
    cooking-streak: uint,
    bookmark-streak: uint
  }
)

;; Cooking attempt history
(define-map cooking-attempts
  { recipe-id: uint, attempt-id: uint }
  {
    attempt-date: uint,
    outcome: uint,
    actual-time: uint,
    difficulty-rating: uint,
    notes: (string-ascii 200),
    would-make-again: bool
  }
)

;; Alternative meal tracking (when not cooking bookmarked recipes)
(define-map alternative-meals
  { owner: principal, meal-id: uint }
  {
    meal-date: uint,
    meal-type: uint,
    cost: uint,
    satisfaction: uint,
    reason: (string-ascii 100)
  }
)

;; Weekly cooking goals and reality
(define-map weekly-goals
  { owner: principal, week: uint }
  {
    planned-recipes: uint,
    actual-attempts: uint,
    bookmarks-added: uint,
    alternative-meals: uint,
    goal-achievement: uint
  }
)

;; Recipe complexity analytics
(define-map complexity-stats
  { complexity: uint }
  {
    total-bookmarks: uint,
    total-attempts: uint,
    success-rate: uint,
    avg-abandon-time: uint
  }
)

;; Next attempt ID for each recipe
(define-map recipe-attempt-counter
  { recipe-id: uint }
  { next-attempt-id: uint }
)

;; Next alternative meal ID for each user
(define-map user-meal-counter
  { owner: principal }
  { next-meal-id: uint }
)

;; public functions

;; Bookmark a new recipe with detailed information
(define-public (bookmark-recipe (title (string-ascii 100)) (complexity uint) (estimated-time uint) (tags (string-ascii 100)) (source-url (optional (string-ascii 200))))
  (let (
    (recipe-id (var-get next-recipe-id))
    (caller tx-sender)
    (current-user-stats (default-to {
      total-bookmarks: u0,
      total-attempts: u0,
      successful-cooks: u0,
      alternative-meals: u0,
      weekly-bookmarks: u0,
      weekly-attempts: u0,
      last-activity: u0,
      cooking-streak: u0,
      bookmark-streak: u0
    } (map-get? user-stats { owner: caller })))
  )
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (<= (len title) u100) err-invalid-input)
    (asserts! (and (>= complexity complexity-simple) (<= complexity complexity-expert)) err-invalid-input)
    (asserts! (> estimated-time u0) err-invalid-input)
    (asserts! (<= (len tags) u100) err-invalid-input)
    
    ;; Create recipe record
    (map-set recipes
      { recipe-id: recipe-id }
      {
        owner: caller,
        title: title,
        bookmark-date: stacks-block-height,
        complexity: complexity,
        estimated-time: estimated-time,
        cooking-attempts: u0,
        successful-attempts: u0,
        last-attempted: u0,
        tags: tags,
        source-url: source-url
      }
    )
    
    ;; Initialize attempt counter
    (map-set recipe-attempt-counter
      { recipe-id: recipe-id }
      { next-attempt-id: u1 }
    )
    
    ;; Initialize meal counter for new users
    (if (is-eq (get total-bookmarks current-user-stats) u0)
      (map-set user-meal-counter
        { owner: caller }
        { next-meal-id: u1 }
      )
      true
    )
    
    ;; Update user statistics
    (map-set user-stats
      { owner: caller }
      (merge current-user-stats {
        total-bookmarks: (+ (get total-bookmarks current-user-stats) u1),
        weekly-bookmarks: (+ (get weekly-bookmarks current-user-stats) u1),
        last-activity: stacks-block-height,
        bookmark-streak: (+ (get bookmark-streak current-user-stats) u1)
      })
    )
    
    ;; Update global counters
    (var-set next-recipe-id (+ recipe-id u1))
    (var-set total-bookmarks (+ (var-get total-bookmarks) u1))
    
    ;; Update complexity stats
    (let (
      (complexity-data (default-to {
        total-bookmarks: u0,
        total-attempts: u0,
        success-rate: u0,
        avg-abandon-time: u0
      } (map-get? complexity-stats { complexity: complexity })))
    )
      (map-set complexity-stats
        { complexity: complexity }
        (merge complexity-data {
          total-bookmarks: (+ (get total-bookmarks complexity-data) u1)
        })
      )
    )
    
    (ok recipe-id)
  )
)

;; Log a cooking attempt for a bookmarked recipe
(define-public (log-cooking-attempt (recipe-id uint) (outcome uint) (actual-time uint) (difficulty-rating uint) (notes (string-ascii 200)) (would-make-again bool))
  (let (
    (recipe-data (unwrap! (map-get? recipes { recipe-id: recipe-id }) err-not-found))
    (attempt-counter (default-to { next-attempt-id: u1 }
                                 (map-get? recipe-attempt-counter { recipe-id: recipe-id })))
    (attempt-id (get next-attempt-id attempt-counter))
    (caller tx-sender)
    (current-user-stats (unwrap! (map-get? user-stats { owner: caller }) err-not-found))
  )
    (asserts! (is-eq (get owner recipe-data) caller) err-owner-only)
    (asserts! (and (>= outcome outcome-success) (<= outcome outcome-abandoned)) err-invalid-input)
    (asserts! (and (>= difficulty-rating u1) (<= difficulty-rating u5)) err-invalid-input)
    (asserts! (<= (len notes) u200) err-invalid-input)
    
    ;; Record cooking attempt
    (map-set cooking-attempts
      { recipe-id: recipe-id, attempt-id: attempt-id }
      {
        attempt-date: stacks-block-height,
        outcome: outcome,
        actual-time: actual-time,
        difficulty-rating: difficulty-rating,
        notes: notes,
        would-make-again: would-make-again
      }
    )
    
    ;; Update recipe statistics
    (map-set recipes
      { recipe-id: recipe-id }
      (merge recipe-data {
        cooking-attempts: (+ (get cooking-attempts recipe-data) u1),
        successful-attempts: (if (is-eq outcome outcome-success)
                             (+ (get successful-attempts recipe-data) u1)
                             (get successful-attempts recipe-data)),
        last-attempted: stacks-block-height
      })
    )
    
    ;; Update attempt counter
    (map-set recipe-attempt-counter
      { recipe-id: recipe-id }
      { next-attempt-id: (+ attempt-id u1) }
    )
    
    ;; Update user statistics
    (map-set user-stats
      { owner: caller }
      (merge current-user-stats {
        total-attempts: (+ (get total-attempts current-user-stats) u1),
        successful-cooks: (if (is-eq outcome outcome-success)
                          (+ (get successful-cooks current-user-stats) u1)
                          (get successful-cooks current-user-stats)),
        weekly-attempts: (+ (get weekly-attempts current-user-stats) u1),
        last-activity: stacks-block-height,
        cooking-streak: (if (is-eq outcome outcome-success)
                        (+ (get cooking-streak current-user-stats) u1)
                        u0)
      })
    )
    
    ;; Update global counters
    (var-set total-cooking-attempts (+ (var-get total-cooking-attempts) u1))
    (if (is-eq outcome outcome-success)
      (var-set total-successful-cooks (+ (var-get total-successful-cooks) u1))
      true
    )
    
    (ok attempt-id)
  )
)

;; Log alternative meal when not cooking bookmarked recipes
(define-public (log-alternative-meal (meal-type uint) (cost uint) (satisfaction uint) (reason (string-ascii 100)))
  (let (
    (caller tx-sender)
    (meal-counter (default-to { next-meal-id: u1 }
                              (map-get? user-meal-counter { owner: caller })))
    (meal-id (get next-meal-id meal-counter))
    (current-user-stats (unwrap! (map-get? user-stats { owner: caller }) err-not-found))
  )
    (asserts! (and (>= meal-type alt-meal-cereal) (<= meal-type alt-meal-leftovers)) err-invalid-input)
    (asserts! (and (>= satisfaction u1) (<= satisfaction u5)) err-invalid-input)
    (asserts! (<= (len reason) u100) err-invalid-input)
    
    ;; Record alternative meal
    (map-set alternative-meals
      { owner: caller, meal-id: meal-id }
      {
        meal-date: stacks-block-height,
        meal-type: meal-type,
        cost: cost,
        satisfaction: satisfaction,
        reason: reason
      }
    )
    
    ;; Update meal counter
    (map-set user-meal-counter
      { owner: caller }
      { next-meal-id: (+ meal-id u1) }
    )
    
    ;; Update user statistics
    (map-set user-stats
      { owner: caller }
      (merge current-user-stats {
        alternative-meals: (+ (get alternative-meals current-user-stats) u1),
        last-activity: stacks-block-height,
        cooking-streak: u0 ;; Reset cooking streak
      })
    )
    
    ;; Update global counter
    (var-set total-alternative-meals (+ (var-get total-alternative-meals) u1))
    
    (ok meal-id)
  )
)

;; Set weekly cooking goals
(define-public (set-weekly-goal (planned-recipes uint))
  (let (
    (caller tx-sender)
    (current-week-num (var-get current-week))
  )
    (asserts! (> planned-recipes u0) err-invalid-input)
    
    (map-set weekly-goals
      { owner: caller, week: current-week-num }
      {
        planned-recipes: planned-recipes,
        actual-attempts: u0,
        bookmarks-added: u0,
        alternative-meals: u0,
        goal-achievement: u0
      }
    )
    
    (ok current-week-num)
  )
)

;; Admin function to advance week (for demo purposes)
(define-public (advance-week)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set current-week (+ (var-get current-week) u1))
    (ok (var-get current-week))
  )
)

;; read only functions

;; Get recipe details
(define-read-only (get-recipe (recipe-id uint))
  (map-get? recipes { recipe-id: recipe-id })
)

;; Calculate cooking ratio for a user
(define-read-only (get-cooking-ratio (user principal))
  (match (map-get? user-stats { owner: user })
    user-data
    (let (
      (bookmarks (get total-bookmarks user-data))
      (attempts (get total-attempts user-data))
      (successes (get successful-cooks user-data))
      (alternatives (get alternative-meals user-data))
    )
      (ok {
        bookmark-to-attempt-ratio: (if (is-eq bookmarks u0) u0 (/ (* attempts u100) bookmarks)),
        attempt-success-rate: (if (is-eq attempts u0) u0 (/ (* successes u100) attempts)),
        cooking-to-alternative-ratio: (if (is-eq alternatives u0) u100 (/ (* attempts u100) (+ attempts alternatives))),
        reality-check-score: (if (and (is-eq bookmarks u0) (is-eq attempts u0)) u0
                             (/ (* attempts u100) (* bookmarks u10))), ;; Harsh reality multiplier
        total-bookmarks: bookmarks,
        total-attempts: attempts,
        successful-cooks: successes,
        alternative-meals: alternatives
      })
    )
    err-not-found
  )
)

;; Get user cooking statistics
(define-read-only (get-user-stats (user principal))
  (match (map-get? user-stats { owner: user })
    user-data
    (ok user-data)
    err-not-found
  )
)

;; Get cooking attempt details
(define-read-only (get-cooking-attempt (recipe-id uint) (attempt-id uint))
  (map-get? cooking-attempts { recipe-id: recipe-id, attempt-id: attempt-id })
)

;; Get alternative meal details
(define-read-only (get-alternative-meal (user principal) (meal-id uint))
  (map-get? alternative-meals { owner: user, meal-id: meal-id })
)

;; Get weekly performance for a user
(define-read-only (get-weekly-performance (user principal) (week uint))
  (map-get? weekly-goals { owner: user, week: week })
)

;; Get global cooking statistics
(define-read-only (get-global-stats)
  (let (
    (bookmarks-count (var-get total-bookmarks))
    (attempts-count (var-get total-cooking-attempts))
    (successes-count (var-get total-successful-cooks))
    (alternatives-count (var-get total-alternative-meals))
  )
    (ok {
      total-bookmarks: bookmarks-count,
      total-attempts: attempts-count,
      total-successes: successes-count,
      total-alternatives: alternatives-count,
      global-bookmark-to-attempt-ratio: (if (is-eq bookmarks-count u0) u0 (/ (* attempts-count u100) bookmarks-count)),
      global-success-rate: (if (is-eq attempts-count u0) u0 (/ (* successes-count u100) attempts-count)),
      reality-gap: (if (is-eq attempts-count u0) bookmarks-count (- bookmarks-count attempts-count)),
      alternative-meal-dependency: (if (is-eq attempts-count u0) u100
                                   (/ (* alternatives-count u100) (+ attempts-count alternatives-count)))
    })
  )
)

;; Get complexity breakdown statistics
(define-read-only (get-complexity-stats (complexity uint))
  (map-get? complexity-stats { complexity: complexity })
)

;; Analyze recipe performance
(define-read-only (get-recipe-performance (recipe-id uint))
  (match (map-get? recipes { recipe-id: recipe-id })
    recipe-data
    (let (
      (attempts (get cooking-attempts recipe-data))
      (successes (get successful-attempts recipe-data))
      (days-since-bookmark (- stacks-block-height (get bookmark-date recipe-data)))
      (days-since-last-attempt (if (is-eq (get last-attempted recipe-data) u0)
                                u0
                                (- stacks-block-height (get last-attempted recipe-data))))
    )
      (ok {
        recipe-id: recipe-id,
        title: (get title recipe-data),
        attempts: attempts,
        successes: successes,
        success-rate: (if (is-eq attempts u0) u0 (/ (* successes u100) attempts)),
        days-since-bookmark: days-since-bookmark,
        days-since-last-attempt: days-since-last-attempt,
        bookmark-to-attempt-time: (if (is-eq attempts u0) days-since-bookmark
                                  (- (get last-attempted recipe-data) (get bookmark-date recipe-data))),
        neglect-score: (if (is-eq attempts u0) days-since-bookmark days-since-last-attempt),
        complexity: (get complexity recipe-data),
        estimated-vs-reality: "Check attempt details for time comparison"
      })
    )
    err-not-found
  )
)

;; private functions

;; Helper function to calculate user engagement score
(define-private (calculate-engagement-score (bookmarks uint) (attempts uint) (successes uint))
  (let (
    (bookmark-weight u30)
    (attempt-weight u50)
    (success-weight u20)
  )
    (+ (* (if (< bookmarks u10) bookmarks u10) bookmark-weight)
       (* (if (< attempts u10) attempts u10) attempt-weight)
       (* (if (< successes u10) successes u10) success-weight)
    )
  )
)

;; Helper function to determine cooking behavior category
(define-private (get-behavior-category (bookmark-to-attempt-ratio uint))
  (if (is-eq bookmark-to-attempt-ratio u0)
    "Fantasy Collector"
    (if (< bookmark-to-attempt-ratio u10)
      "Chronic Bookmarker"
      (if (< bookmark-to-attempt-ratio u30)
        "Occasional Cooker"
        (if (< bookmark-to-attempt-ratio u60)
          "Regular Cook"
          "Cooking Achiever"
        )
      )
    )
  )
)

;; Helper function to predict alternative meal likelihood
(define-private (predict-alternative-meal-risk (bookmarks uint) (attempts uint) (recent-attempts uint))
  (let (
    (bookmark-pressure (* bookmarks u5))
    (attempt-deficit (if (> bookmarks attempts) (- bookmarks attempts) u0))
    (recent-activity-bonus (if (> recent-attempts u0) u10 u0))
  )
    (+ bookmark-pressure attempt-deficit (- u50 recent-activity-bonus))
  )
)
