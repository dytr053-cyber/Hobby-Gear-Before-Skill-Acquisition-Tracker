;; title: unboxing-to-practice-latency
;; version: 1.0.0
;; summary: Tracks the time between unboxing gear and actually using it
;; description: A smart contract that measures procrastination by tracking purchase timestamps
;;              and first practice attempts, calculating latency periods and awarding badges

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-practiced (err u102))
(define-constant err-invalid-timestamp (err u103))
(define-constant err-gear-exists (err u104))
(define-constant err-unauthorized (err u105))

;; Badge thresholds (in blocks, ~10 min per block)
(define-constant quick-starter-threshold u144)    ;; 1 day
(define-constant procrastinator-threshold u1008)  ;; 1 week
(define-constant collector-threshold u4320)       ;; 1 month
(define-constant hoarder-threshold u25920)        ;; 6 months

;; Data Variables
(define-data-var total-gear-tracked uint u0)
(define-data-var total-users uint u0)
(define-data-var average-latency uint u0)

;; Data Maps
(define-map gear-entries
  { owner: principal, gear-id: uint }
  {
    gear-name: (string-ascii 100),
    purchase-block: uint,
    first-practice-block: (optional uint),
    latency-blocks: (optional uint),
    badge-earned: (string-ascii 50),
    hobby-category: (string-ascii 50)
  }
)

(define-map user-stats
  { user: principal }
  {
    total-gear: uint,
    practiced-gear: uint,
    average-latency: uint,
    quick-starts: uint,
    procrastinations: uint
  }
)

(define-map user-gear-count
  { user: principal }
  { count: uint }
)

;; Private Functions
(define-private (calculate-badge (latency uint))
  (if (<= latency quick-starter-threshold)
    "Quick Starter"
    (if (<= latency procrastinator-threshold)
      "Weekend Warrior"
      (if (<= latency collector-threshold)
        "Gear Collector"
        (if (<= latency hoarder-threshold)
          "Shelf Decorator"
          "Museum Curator"
        )
      )
    )
  )
)

(define-private (update-average-latency (new-latency uint))
  (let
    (
      (current-avg (var-get average-latency))
      (total-practiced (var-get total-gear-tracked))
    )
    (if (> total-practiced u0)
      (var-set average-latency (/ (+ (* current-avg (- total-practiced u1)) new-latency) total-practiced))
      (var-set average-latency new-latency)
    )
  )
)

(define-private (get-next-gear-id (user principal))
  (match (map-get? user-gear-count { user: user })
    entry (get count entry)
    u0
  )
)

;; Public Functions
(define-public (register-gear-purchase (gear-name (string-ascii 100)) (hobby-category (string-ascii 50)))
  (let
    (
      (caller tx-sender)
      (gear-id (get-next-gear-id caller))
      (current-block stacks-block-height)
    )
    (asserts! (> (len gear-name) u0) err-invalid-timestamp)
    (asserts! (> (len hobby-category) u0) err-invalid-timestamp)
    
    ;; Store gear entry
    (map-set gear-entries
      { owner: caller, gear-id: gear-id }
      {
        gear-name: gear-name,
        purchase-block: current-block,
        first-practice-block: none,
        latency-blocks: none,
        badge-earned: "Unboxed",
        hobby-category: hobby-category
      }
    )
    
    ;; Update user gear count
    (map-set user-gear-count
      { user: caller }
      { count: (+ gear-id u1) }
    )
    
    ;; Update or initialize user stats
    (match (map-get? user-stats { user: caller })
      stats (map-set user-stats
              { user: caller }
              (merge stats { total-gear: (+ (get total-gear stats) u1) })
            )
      (begin
        (map-set user-stats
          { user: caller }
          {
            total-gear: u1,
            practiced-gear: u0,
            average-latency: u0,
            quick-starts: u0,
            procrastinations: u0
          }
        )
        (var-set total-users (+ (var-get total-users) u1))
      )
    )
    
    ;; Update global stats
    (var-set total-gear-tracked (+ (var-get total-gear-tracked) u1))
    
    (ok gear-id)
  )
)

(define-public (record-first-practice (gear-id uint))
  (let
    (
      (caller tx-sender)
      (gear-data (unwrap! (map-get? gear-entries { owner: caller, gear-id: gear-id }) err-not-found))
      (current-block stacks-block-height)
      (purchase-block (get purchase-block gear-data))
    )
    ;; Ensure practice hasn't been recorded yet
    (asserts! (is-none (get first-practice-block gear-data)) err-already-practiced)
    (asserts! (>= current-block purchase-block) err-invalid-timestamp)
    
    (let
      (
        (latency (- current-block purchase-block))
        (badge (calculate-badge latency))
        (user-data (unwrap! (map-get? user-stats { user: caller }) err-not-found))
      )
      ;; Update gear entry
      (map-set gear-entries
        { owner: caller, gear-id: gear-id }
        (merge gear-data {
          first-practice-block: (some current-block),
          latency-blocks: (some latency),
          badge-earned: badge
        })
      )
      
      ;; Update user stats
      (let
        (
          (is-quick (if (<= latency quick-starter-threshold) u1 u0))
          (is-procrastinator (if (> latency procrastinator-threshold) u1 u0))
          (new-total (+ (get practiced-gear user-data) u1))
          (new-avg (/ (+ (* (get average-latency user-data) (get practiced-gear user-data)) latency) new-total))
        )
        (map-set user-stats
          { user: caller }
          {
            total-gear: (get total-gear user-data),
            practiced-gear: new-total,
            average-latency: new-avg,
            quick-starts: (+ (get quick-starts user-data) is-quick),
            procrastinations: (+ (get procrastinations user-data) is-procrastinator)
          }
        )
      )
      
      ;; Update global average
      (update-average-latency latency)
      
      (ok { latency: latency, badge: badge })
    )
  )
)

;; Read-only Functions
(define-read-only (get-gear-info (owner principal) (gear-id uint))
  (ok (map-get? gear-entries { owner: owner, gear-id: gear-id }))
)

(define-read-only (get-user-statistics (user principal))
  (ok (map-get? user-stats { user: user }))
)

(define-read-only (get-global-stats)
  (ok {
    total-gear: (var-get total-gear-tracked),
    total-users: (var-get total-users),
    average-latency: (var-get average-latency)
  })
)

(define-read-only (get-latency-status (owner principal) (gear-id uint))
  (match (map-get? gear-entries { owner: owner, gear-id: gear-id })
    gear-data
      (ok {
        has-practiced: (is-some (get first-practice-block gear-data)),
        latency: (get latency-blocks gear-data),
        badge: (get badge-earned gear-data),
        current-wait: (match (get first-practice-block gear-data)
                        practiced-block u0
                        (- stacks-block-height (get purchase-block gear-data))
                      )
      })
    err-not-found
  )
)

(define-read-only (calculate-procrastination-score (user principal))
  (match (map-get? user-stats { user: user })
    stats
      (let
        (
          (total (get total-gear stats))
          (practiced (get practiced-gear stats))
        )
        (if (> total u0)
          (ok {
            unpracticed-count: (- total practiced),
            practice-rate: (/ (* practiced u100) total),
            average-wait: (get average-latency stats)
          })
          err-not-found
        )
      )
    err-not-found
  )
)

(define-read-only (get-user-gear-count (user principal))
  (ok (default-to u0 (get count (map-get? user-gear-count { user: user }))))
)
