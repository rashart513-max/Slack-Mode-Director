;; intent-switcher.clar
;; Quick toggle notification modes with auto-expiring timers
;; Provides temporary mode switches with automatic restoration

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-mode (err u201))
(define-constant err-invalid-duration (err u202))
(define-constant err-timer-not-found (err u203))
(define-constant err-timer-expired (err u204))
(define-constant err-already-active (err u205))

;; Mode types matching mode-presets
(define-constant MODE-FOCUS u1)
(define-constant MODE-FLOW u2)
(define-constant MODE-COLLABORATE u3)
(define-constant MODE-DND u4) ;; Do Not Disturb

;; Default durations (in blocks, approximately 10 min per 100 blocks)
(define-constant DEFAULT-FOCUS-DURATION u600)
(define-constant DEFAULT-FLOW-DURATION u1200)
(define-constant DEFAULT-DND-DURATION u300)
(define-constant MAX-DURATION u10000)

;; Data Variables
(define-data-var current-mode uint MODE-FLOW)
(define-data-var previous-mode uint MODE-FLOW)
(define-data-var total-switches uint u0)
(define-data-var active-timers uint u0)

;; Data Maps

;; Active mode timers per user
(define-map mode-timers
  { user: principal }
  {
    mode: uint,
    start-block: uint,
    end-block: uint,
    duration: uint,
    previous-mode: uint,
    auto-restore: bool
  }
)

;; Mode switch history
(define-map switch-history
  { user: principal, switch-id: uint }
  {
    from-mode: uint,
    to-mode: uint,
    timestamp: uint,
    duration: uint,
    reason: (string-ascii 100)
  }
)

;; User intent preferences
(define-map user-intents
  { user: principal }
  {
    quick-switch-enabled: bool,
    default-duration: uint,
    auto-restore-enabled: bool,
    total-switches: uint
  }
)

;; Timer configurations
(define-map timer-configs
  { config-id: uint }
  {
    name: (string-ascii 50),
    mode: uint,
    duration: uint,
    created-by: principal
  }
)

;; Private Functions

(define-private (is-valid-mode (mode uint))
  (or (is-eq mode MODE-FOCUS)
      (or (is-eq mode MODE-FLOW)
          (or (is-eq mode MODE-COLLABORATE)
              (is-eq mode MODE-DND))))
)

(define-private (is-valid-duration (duration uint))
  (and (> duration u0) (<= duration MAX-DURATION))
)

(define-private (calculate-end-block (duration uint))
  (+ stacks-block-height duration)
)

(define-private (increment-switch-count)
  (begin
    (var-set total-switches (+ (var-get total-switches) u1))
    (var-get total-switches)
  )
)

;; Public Functions

;; Quick switch to a mode with auto-expiring timer
(define-public (quick-switch (mode uint) (duration uint))
  (begin
    (asserts! (is-valid-mode mode) err-invalid-mode)
    (asserts! (is-valid-duration duration) err-invalid-duration)
    (asserts! (not (is-eq mode (var-get current-mode))) err-already-active)
    
    (let
      (
        (switch-id (increment-switch-count))
        (end-block (calculate-end-block duration))
      )
      ;; Save timer
      (map-set mode-timers
        { user: tx-sender }
        {
          mode: mode,
          start-block: stacks-block-height,
          end-block: end-block,
          duration: duration,
          previous-mode: (var-get current-mode),
          auto-restore: true
        }
      )
      
      ;; Record history
      (map-set switch-history
        { user: tx-sender, switch-id: switch-id }
        {
          from-mode: (var-get current-mode),
          to-mode: mode,
          timestamp: stacks-block-height,
          duration: duration,
          reason: "quick-switch"
        }
      )
      
      ;; Update state
      (var-set previous-mode (var-get current-mode))
      (var-set current-mode mode)
      (var-set active-timers (+ (var-get active-timers) u1))
      
      (ok switch-id)
    )
  )
)

;; Manual mode switch without timer
(define-public (switch-mode (mode uint))
  (begin
    (asserts! (is-valid-mode mode) err-invalid-mode)
    (asserts! (not (is-eq mode (var-get current-mode))) err-already-active)
    
    (let
      (
        (switch-id (increment-switch-count))
      )
      (map-set switch-history
        { user: tx-sender, switch-id: switch-id }
        {
          from-mode: (var-get current-mode),
          to-mode: mode,
          timestamp: stacks-block-height,
          duration: u0,
          reason: "manual"
        }
      )
      
      (var-set previous-mode (var-get current-mode))
      (var-set current-mode mode)
      
      (ok true)
    )
  )
)

;; Check and restore mode if timer expired
(define-public (check-timer-expiration)
  (let
    (
      (timer (map-get? mode-timers { user: tx-sender }))
    )
    (asserts! (is-some timer) err-timer-not-found)
    
    (let
      (
        (timer-data (unwrap-panic timer))
        (end-block (get end-block timer-data))
        (previous (get previous-mode timer-data))
        (auto-restore (get auto-restore timer-data))
      )
      (if (and (>= stacks-block-height end-block) auto-restore)
        (begin
          ;; Restore previous mode
          (var-set current-mode previous)
          (map-delete mode-timers { user: tx-sender })
          (var-set active-timers (- (var-get active-timers) u1))
          (ok true)
        )
        (ok false)
      )
    )
  )
)

;; Cancel active timer
(define-public (cancel-timer)
  (let
    (
      (timer (map-get? mode-timers { user: tx-sender }))
    )
    (asserts! (is-some timer) err-timer-not-found)
    (map-delete mode-timers { user: tx-sender })
    (var-set active-timers (- (var-get active-timers) u1))
    (ok true)
  )
)

;; Configure user intent preferences
(define-public (configure-intent (quick-switch-enabled bool) (default-duration uint) (auto-restore-enabled bool))
  (begin
    (asserts! (is-valid-duration default-duration) err-invalid-duration)
    (ok (map-set user-intents
      { user: tx-sender }
      {
        quick-switch-enabled: quick-switch-enabled,
        default-duration: default-duration,
        auto-restore-enabled: auto-restore-enabled,
        total-switches: u0
      }
    ))
  )
)

;; Create a timer configuration preset
(define-public (create-timer-config (config-id uint) (name (string-ascii 50)) (mode uint) (duration uint))
  (begin
    (asserts! (is-valid-mode mode) err-invalid-mode)
    (asserts! (is-valid-duration duration) err-invalid-duration)
    (ok (map-set timer-configs
      { config-id: config-id }
      {
        name: name,
        mode: mode,
        duration: duration,
        created-by: tx-sender
      }
    ))
  )
)

;; Quick switch using preset config
(define-public (quick-switch-preset (config-id uint))
  (let
    (
      (config (map-get? timer-configs { config-id: config-id }))
    )
    (asserts! (is-some config) err-timer-not-found)
    (let
      (
        (mode (get mode (unwrap-panic config)))
        (duration (get duration (unwrap-panic config)))
      )
      (quick-switch mode duration)
    )
  )
)

;; Read-only Functions

;; Get current mode
(define-read-only (get-current-mode)
  (ok (var-get current-mode))
)

;; Get previous mode
(define-read-only (get-previous-mode)
  (ok (var-get previous-mode))
)

;; Get active timer for user
(define-read-only (get-timer (user principal))
  (ok (map-get? mode-timers { user: user }))
)

;; Check if timer is expired
(define-read-only (is-timer-expired (user principal))
  (let
    (
      (timer (map-get? mode-timers { user: user }))
    )
    (if (is-some timer)
      (let
        (
          (end-block (get end-block (unwrap-panic timer)))
        )
        (ok (>= stacks-block-height end-block))
      )
      (ok false)
    )
  )
)

;; Get switch history
(define-read-only (get-switch-history (user principal) (switch-id uint))
  (ok (map-get? switch-history { user: user, switch-id: switch-id }))
)

;; Get user intent configuration
(define-read-only (get-user-intent (user principal))
  (ok (map-get? user-intents { user: user }))
)

;; Get timer config
(define-read-only (get-timer-config (config-id uint))
  (ok (map-get? timer-configs { config-id: config-id }))
)

;; Get total switches
(define-read-only (get-total-switches)
  (ok (var-get total-switches))
)

;; Get active timer count
(define-read-only (get-active-timers)
  (ok (var-get active-timers))
)

;; Calculate remaining blocks
(define-read-only (get-remaining-blocks (user principal))
  (let
    (
      (timer (map-get? mode-timers { user: user }))
    )
    (if (is-some timer)
      (let
        (
          (end-block (get end-block (unwrap-panic timer)))
        )
        (if (> end-block stacks-block-height)
          (ok (- end-block stacks-block-height))
          (ok u0)
        )
      )
      (ok u0)
    )
  )
)

;; title: intent-switcher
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

