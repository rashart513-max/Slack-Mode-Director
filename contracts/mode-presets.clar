;; mode-presets.clar
;; Manages focus, flow, and collaborate notification presets
;; Tied to application focus context for intelligent mode switching

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-mode (err u101))
(define-constant err-invalid-app (err u102))
(define-constant err-preset-not-found (err u103))
(define-constant err-app-not-found (err u104))

;; Mode types
(define-constant MODE-FOCUS u1)
(define-constant MODE-FLOW u2)
(define-constant MODE-COLLABORATE u3)

;; Data Variables
(define-data-var active-mode uint MODE-FLOW)
(define-data-var preset-count uint u0)
(define-data-var app-count uint u0)

;; Data Maps
;; Store preset configurations
(define-map presets
  { preset-id: uint }
  {
    mode-type: uint,
    name: (string-ascii 50),
    notification-level: uint,
    allow-interrupts: bool,
    sound-enabled: bool,
    created-at: uint,
    owner: principal
  }
)

;; Map applications to preferred modes
(define-map app-modes
  { app-name: (string-ascii 100) }
  {
    preferred-mode: uint,
    preset-id: uint,
    auto-switch: bool,
    last-updated: uint
  }
)

;; Track user's mode preferences
(define-map user-preferences
  { user: principal }
  {
    default-mode: uint,
    auto-mode-enabled: bool,
    total-switches: uint
  }
)

;; Mode history for analytics
(define-map mode-history
  { user: principal, timestamp: uint }
  {
    previous-mode: uint,
    new-mode: uint,
    trigger: (string-ascii 100)
  }
)

;; Private Functions

(define-private (is-valid-mode (mode uint))
  (or (is-eq mode MODE-FOCUS)
      (or (is-eq mode MODE-FLOW)
          (is-eq mode MODE-COLLABORATE)))
)

(define-private (increment-preset-count)
  (begin
    (var-set preset-count (+ (var-get preset-count) u1))
    (var-get preset-count)
  )
)

(define-private (increment-app-count)
  (begin
    (var-set app-count (+ (var-get app-count) u1))
    (var-get app-count)
  )
)

;; Public Functions

;; Create a new notification preset
(define-public (create-preset (mode-type uint) (name (string-ascii 50)) (notification-level uint) (allow-interrupts bool) (sound-enabled bool))
  (let
    (
      (preset-id (increment-preset-count))
    )
    (asserts! (is-valid-mode mode-type) err-invalid-mode)
    (ok (map-set presets
      { preset-id: preset-id }
      {
        mode-type: mode-type,
        name: name,
        notification-level: notification-level,
        allow-interrupts: allow-interrupts,
        sound-enabled: sound-enabled,
        created-at: stacks-block-height,
        owner: tx-sender
      }
    ))
  )
)

;; Set active mode
(define-public (set-active-mode (mode uint))
  (begin
    (asserts! (is-valid-mode mode) err-invalid-mode)
    (map-set mode-history
      { user: tx-sender, timestamp: stacks-block-height }
      {
        previous-mode: (var-get active-mode),
        new-mode: mode,
        trigger: "manual"
      }
    )
    (var-set active-mode mode)
    (ok true)
  )
)

;; Configure application-specific mode
(define-public (configure-app-mode (app-name (string-ascii 100)) (preferred-mode uint) (preset-id uint) (auto-switch bool))
  (begin
    (asserts! (is-valid-mode preferred-mode) err-invalid-mode)
    (ok (map-set app-modes
      { app-name: app-name }
      {
        preferred-mode: preferred-mode,
        preset-id: preset-id,
        auto-switch: auto-switch,
        last-updated: stacks-block-height
      }
    ))
  )
)

;; Update user preferences
(define-public (update-user-preferences (default-mode uint) (auto-mode-enabled bool))
  (begin
    (asserts! (is-valid-mode default-mode) err-invalid-mode)
    (ok (map-set user-preferences
      { user: tx-sender }
      {
        default-mode: default-mode,
        auto-mode-enabled: auto-mode-enabled,
        total-switches: u0
      }
    ))
  )
)

;; Switch mode based on application context
(define-public (switch-mode-by-app (app-name (string-ascii 100)))
  (let
    (
      (app-config (map-get? app-modes { app-name: app-name }))
    )
    (asserts! (is-some app-config) err-app-not-found)
    (let
      (
        (preferred-mode (get preferred-mode (unwrap-panic app-config)))
        (auto-switch (get auto-switch (unwrap-panic app-config)))
      )
      (asserts! auto-switch err-invalid-mode)
      (map-set mode-history
        { user: tx-sender, timestamp: stacks-block-height }
        {
          previous-mode: (var-get active-mode),
          new-mode: preferred-mode,
          trigger: app-name
        }
      )
      (var-set active-mode preferred-mode)
      (ok true)
    )
  )
)

;; Delete a preset (owner only)
(define-public (delete-preset (preset-id uint))
  (let
    (
      (preset (map-get? presets { preset-id: preset-id }))
    )
    (asserts! (is-some preset) err-preset-not-found)
    (asserts! (is-eq (get owner (unwrap-panic preset)) tx-sender) err-owner-only)
    (ok (map-delete presets { preset-id: preset-id }))
  )
)

;; Read-only Functions

;; Get current active mode
(define-read-only (get-active-mode)
  (ok (var-get active-mode))
)

;; Get preset details
(define-read-only (get-preset (preset-id uint))
  (ok (map-get? presets { preset-id: preset-id }))
)

;; Get application mode configuration
(define-read-only (get-app-mode (app-name (string-ascii 100)))
  (ok (map-get? app-modes { app-name: app-name }))
)

;; Get user preferences
(define-read-only (get-user-preferences (user principal))
  (ok (map-get? user-preferences { user: user }))
)

;; Get mode history entry
(define-read-only (get-mode-history (user principal) (timestamp uint))
  (ok (map-get? mode-history { user: user, timestamp: timestamp }))
)

;; Get total preset count
(define-read-only (get-preset-count)
  (ok (var-get preset-count))
)

;; Get total app count
(define-read-only (get-app-count)
  (ok (var-get app-count))
)

;; Check if mode is valid
(define-read-only (validate-mode (mode uint))
  (ok (is-valid-mode mode))
)

;; title: mode-presets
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

