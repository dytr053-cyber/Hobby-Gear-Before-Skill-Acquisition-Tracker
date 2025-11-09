;; title: youtube-tutorial-loop-detector
;; version: 1.0.0
;; summary: Detects infinite tutorial consumption without actual practice
;; description: A smart contract that tracks tutorial watching versus hands-on practice time,
;;              identifying users stuck in "tutorial hell" and calculating engagement metrics

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-duration (err u202))
(define-constant err-invalid-session (err u203))
(define-constant err-tutorial-exists (err u204))

;; Tutorial hell thresholds
(define-constant healthy-ratio u100)           ;; 1:1 watch to practice ratio
(define-constant warning-ratio u300)           ;; 3:1 watch to practice ratio
(define-constant danger-ratio u500)            ;; 5:1 watch to practice ratio
(define-constant critical-ratio u1000)         ;; 10:1 watch to practice ratio

;; Session duration limits (in minutes)
(define-constant max-session-duration u600)    ;; 10 hours
(define-constant min-session-duration u1)      ;; 1 minute

;; Data Variables
(define-data-var total-sessions-tracked uint u0)
(define-data-var total-tutorial-minutes uint u0)
(define-data-var total-practice-minutes uint u0)
(define-data-var users-in-tutorial-hell uint u0)

;; Data Maps
(define-map tutorial-sessions
  { user: principal, session-id: uint }
  {
    tutorial-title: (string-ascii 200),
    watch-duration: uint,
    timestamp: uint,
    topic: (string-ascii 100),
    platform: (string-ascii 50),
    is-rewatched: bool
  }
)

(define-map practice-sessions
  { user: principal, session-id: uint }
  {
    activity-description: (string-ascii 200),
    practice-duration: uint,
    timestamp: uint,
    topic: (string-ascii 100),
    was-successful: bool
  }
)

(define-map user-analytics
  { user: principal }
  {
    total-tutorial-time: uint,
    total-practice-time: uint,
    tutorial-count: uint,
    practice-count: uint,
    watch-to-practice-ratio: uint,
    status: (string-ascii 50),
    consecutive-tutorials: uint,
    last-activity-type: (string-ascii 20)
  }
)

(define-map user-session-counters
  { user: principal, session-type: (string-ascii 20) }
  { count: uint }
)

(define-map tutorial-loop-flags
  { user: principal }
  {
    is-in-loop: bool,
    loop-detected-at: uint,
    tutorials-since-practice: uint,
    warning-level: (string-ascii 20)
  }
)

;; Private Functions
(define-private (calculate-ratio (tutorial-time uint) (practice-time uint))
  (if (is-eq practice-time u0)
    u9999  ;; Maximum ratio if no practice
    (/ (* tutorial-time u100) practice-time)
  )
)

(define-private (determine-status (ratio uint))
  (if (<= ratio healthy-ratio)
    "Healthy Learner"
    (if (<= ratio warning-ratio)
      "Tutorial Tourist"
      (if (<= ratio danger-ratio)
        "Tutorial Trapped"
        (if (<= ratio critical-ratio)
          "Tutorial Hell"
          "Tutorial Abyss"
        )
      )
    )
  )
)

(define-private (get-session-count (user principal) (session-type (string-ascii 20)))
  (default-to u0
    (get count (map-get? user-session-counters { user: user, session-type: session-type }))
  )
)

(define-private (increment-session-counter (user principal) (session-type (string-ascii 20)))
  (let
    ((current-count (get-session-count user session-type)))
    (map-set user-session-counters
      { user: user, session-type: session-type }
      { count: (+ current-count u1) }
    )
    (+ current-count u1)
  )
)

(define-private (check-and-flag-loop (user principal) (consecutive-tutorials uint) (ratio uint))
  (let
    (
      (is-loop (or (>= consecutive-tutorials u5) (>= ratio danger-ratio)))
      (warning (if (>= ratio critical-ratio)
                 "CRITICAL"
                 (if (>= ratio danger-ratio)
                   "HIGH"
                   (if (>= ratio warning-ratio)
                     "MEDIUM"
                     "LOW"
                   )
                 )
              ))
    )
    (map-set tutorial-loop-flags
      { user: user }
      {
        is-in-loop: is-loop,
        loop-detected-at: stacks-block-height,
        tutorials-since-practice: consecutive-tutorials,
        warning-level: warning
      }
    )
    is-loop
  )
)

;; Public Functions
(define-public (log-tutorial-session 
    (tutorial-title (string-ascii 200))
    (watch-duration uint)
    (topic (string-ascii 100))
    (platform (string-ascii 50))
    (is-rewatched bool)
  )
  (let
    (
      (caller tx-sender)
      (session-id (increment-session-counter caller "tutorial"))
    )
    ;; Validate inputs
    (asserts! (and (>= watch-duration min-session-duration) (<= watch-duration max-session-duration)) err-invalid-duration)
    (asserts! (> (len tutorial-title) u0) err-invalid-session)
    (asserts! (> (len topic) u0) err-invalid-session)
    
    ;; Store tutorial session
    (map-set tutorial-sessions
      { user: caller, session-id: (- session-id u1) }
      {
        tutorial-title: tutorial-title,
        watch-duration: watch-duration,
        timestamp: stacks-block-height,
        topic: topic,
        platform: platform,
        is-rewatched: is-rewatched
      }
    )
    
    ;; Update or initialize user analytics
    (match (map-get? user-analytics { user: caller })
      analytics
        (let
          (
            (new-tutorial-time (+ (get total-tutorial-time analytics) watch-duration))
            (new-tutorial-count (+ (get tutorial-count analytics) u1))
            (practice-time (get total-practice-time analytics))
            (new-ratio (calculate-ratio new-tutorial-time practice-time))
            (new-status (determine-status new-ratio))
            (new-consecutive (+ (get consecutive-tutorials analytics) u1))
          )
          (map-set user-analytics
            { user: caller }
            {
              total-tutorial-time: new-tutorial-time,
              total-practice-time: practice-time,
              tutorial-count: new-tutorial-count,
              practice-count: (get practice-count analytics),
              watch-to-practice-ratio: new-ratio,
              status: new-status,
              consecutive-tutorials: new-consecutive,
              last-activity-type: "tutorial"
            }
          )
          (check-and-flag-loop caller new-consecutive new-ratio)
        )
      ;; Initialize new user
      (begin
        (map-set user-analytics
          { user: caller }
          {
            total-tutorial-time: watch-duration,
            total-practice-time: u0,
            tutorial-count: u1,
            practice-count: u0,
            watch-to-practice-ratio: u9999,
            status: "Tutorial Beginner",
            consecutive-tutorials: u1,
            last-activity-type: "tutorial"
          }
        )
        false
      )
    )
    
    ;; Update global stats
    (var-set total-sessions-tracked (+ (var-get total-sessions-tracked) u1))
    (var-set total-tutorial-minutes (+ (var-get total-tutorial-minutes) watch-duration))
    
    (ok session-id)
  )
)

(define-public (log-practice-session
    (activity-description (string-ascii 200))
    (practice-duration uint)
    (topic (string-ascii 100))
    (was-successful bool)
  )
  (let
    (
      (caller tx-sender)
      (session-id (increment-session-counter caller "practice"))
    )
    ;; Validate inputs
    (asserts! (and (>= practice-duration min-session-duration) (<= practice-duration max-session-duration)) err-invalid-duration)
    (asserts! (> (len activity-description) u0) err-invalid-session)
    (asserts! (> (len topic) u0) err-invalid-session)
    
    ;; Store practice session
    (map-set practice-sessions
      { user: caller, session-id: (- session-id u1) }
      {
        activity-description: activity-description,
        practice-duration: practice-duration,
        timestamp: stacks-block-height,
        topic: topic,
        was-successful: was-successful
      }
    )
    
    ;; Update user analytics
    (match (map-get? user-analytics { user: caller })
      analytics
        (let
          (
            (new-practice-time (+ (get total-practice-time analytics) practice-duration))
            (new-practice-count (+ (get practice-count analytics) u1))
            (tutorial-time (get total-tutorial-time analytics))
            (new-ratio (calculate-ratio tutorial-time new-practice-time))
            (new-status (determine-status new-ratio))
          )
          (map-set user-analytics
            { user: caller }
            {
              total-tutorial-time: tutorial-time,
              total-practice-time: new-practice-time,
              tutorial-count: (get tutorial-count analytics),
              practice-count: new-practice-count,
              watch-to-practice-ratio: new-ratio,
              status: new-status,
              consecutive-tutorials: u0,  ;; Reset consecutive tutorials
              last-activity-type: "practice"
            }
          )
          ;; Clear loop flag if practice improves ratio
          (if (<= new-ratio warning-ratio)
            (map-delete tutorial-loop-flags { user: caller })
            (check-and-flag-loop caller u0 new-ratio)
          )
        )
      ;; Initialize new user with practice first (rare but possible)
      (map-set user-analytics
        { user: caller }
        {
          total-tutorial-time: u0,
          total-practice-time: practice-duration,
          tutorial-count: u0,
          practice-count: u1,
          watch-to-practice-ratio: u0,
          status: "Natural Learner",
          consecutive-tutorials: u0,
          last-activity-type: "practice"
        }
      )
    )
    
    ;; Update global stats
    (var-set total-sessions-tracked (+ (var-get total-sessions-tracked) u1))
    (var-set total-practice-minutes (+ (var-get total-practice-minutes) practice-duration))
    
    (ok session-id)
  )
)

;; Read-only Functions
(define-read-only (get-user-analytics (user principal))
  (ok (map-get? user-analytics { user: user }))
)

(define-read-only (get-tutorial-session (user principal) (session-id uint))
  (ok (map-get? tutorial-sessions { user: user, session-id: session-id }))
)

(define-read-only (get-practice-session (user principal) (session-id uint))
  (ok (map-get? practice-sessions { user: user, session-id: session-id }))
)

(define-read-only (check-tutorial-loop-status (user principal))
  (ok (map-get? tutorial-loop-flags { user: user }))
)

(define-read-only (get-global-statistics)
  (let
    (
      (total-tutorial (var-get total-tutorial-minutes))
      (total-practice (var-get total-practice-minutes))
    )
    (ok {
      total-sessions: (var-get total-sessions-tracked),
      total-tutorial-minutes: total-tutorial,
      total-practice-minutes: total-practice,
      global-ratio: (if (> total-practice u0)
                      (calculate-ratio total-tutorial total-practice)
                      u0),
      users-flagged: (var-get users-in-tutorial-hell)
    })
  )
)

(define-read-only (calculate-improvement-needed (user principal))
  (match (map-get? user-analytics { user: user })
    analytics
      (let
        (
          (current-ratio (get watch-to-practice-ratio analytics))
          (tutorial-time (get total-tutorial-time analytics))
          (practice-time (get total-practice-time analytics))
          (needed-practice (if (> current-ratio healthy-ratio)
                             (- (/ (* tutorial-time u100) healthy-ratio) practice-time)
                             u0))
        )
        (ok {
          current-status: (get status analytics),
          current-ratio: current-ratio,
          practice-minutes-needed: needed-practice,
          is-healthy: (<= current-ratio healthy-ratio)
        })
      )
    err-not-found
  )
)

(define-read-only (get-user-session-counts (user principal))
  (ok {
    tutorial-sessions: (get-session-count user "tutorial"),
    practice-sessions: (get-session-count user "practice")
  })
)
