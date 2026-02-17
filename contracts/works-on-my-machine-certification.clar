;; title: works-on-my-machine-certification
;; version:
;; summary:
;; description:
;; Works On My Machine Certification Contract
;; Issues official badges for code that passes laptop testing but fails in other environments

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u200))
(define-constant err-badge-revoked (err u201))
(define-constant err-badge-expired (err u202))
(define-constant err-insufficient-tests (err u203))
(define-constant err-unauthorized (err u300))
(define-constant err-invalid-environment (err u301))

;; Data Variables
(define-data-var badge-counter uint u0)
(define-data-var total-certifications uint u0)
(define-data-var total-revocations uint u0)
(define-data-var certification-fee uint u1000000) ;; 1 STX in microSTX

;; Data Maps
(define-map badges
  { badge-id: uint }
  {
    developer: principal,
    test-description: (string-ascii 256),
    local-test-timestamp: uint,
    production-failed: bool,
    revoked: bool,
    issue-date: uint,
    expiry-date: uint,
    environment: (string-ascii 50),
    test-count: uint
  }
)

(define-map developer-stats
  { developer: principal }
  {
    total-badges: uint,
    active-badges: uint,
    revoked-badges: uint,
    success-rate: uint,
    first-badge-date: uint,
    last-badge-date: uint
  }
)

(define-map badge-ownership
  { developer: principal, badge-id: uint }
  { owned: bool }
)

(define-map environment-compatibility
  { environment: (string-ascii 50) }
  {
    total-tests: uint,
    success-count: uint,
    failure-count: uint
  }
)

;; Read-only functions
(define-read-only (get-badge (badge-id uint))
  (map-get? badges { badge-id: badge-id })
)

(define-read-only (get-developer-stats (developer principal))
  (map-get? developer-stats { developer: developer })
)

(define-read-only (is-badge-valid (badge-id uint))
  (match (get-badge badge-id)
    badge-data
      (and
        (not (get revoked badge-data))
        (< stacks-block-height (get expiry-date badge-data))
      )
    false
  )
)

(define-read-only (get-badge-count)
  (var-get badge-counter)
)

(define-read-only (get-total-certifications)
  (var-get total-certifications)
)

(define-read-only (get-total-revocations)
  (var-get total-revocations)
)

(define-read-only (get-certification-fee)
  (var-get certification-fee)
)

(define-read-only (owns-badge (developer principal) (badge-id uint))
  (default-to false
    (get owned (map-get? badge-ownership { developer: developer, badge-id: badge-id }))
  )
)

(define-read-only (get-environment-stats (environment (string-ascii 50)))
  (map-get? environment-compatibility { environment: environment })
)

(define-read-only (calculate-success-rate (success uint) (total uint))
  (if (is-eq total u0)
    u0
    (/ (* success u100) total)
  )
)

;; Private functions
(define-private (increment-badge-counter)
  (let ((current-count (var-get badge-counter)))
    (var-set badge-counter (+ current-count u1))
    current-count
  )
)

(define-private (update-environment-stats (environment (string-ascii 50)) (failed bool))
  (let (
    (current-stats (default-to
      { total-tests: u0, success-count: u0, failure-count: u0 }
      (get-environment-stats environment)
    ))
  )
    (map-set environment-compatibility
      { environment: environment }
      {
        total-tests: (+ (get total-tests current-stats) u1),
        success-count: (if failed (get success-count current-stats) (+ (get success-count current-stats) u1)),
        failure-count: (if failed (+ (get failure-count current-stats) u1) (get failure-count current-stats))
      }
    )
  )
)

;; Public functions
(define-public (mint-badge
  (test-description (string-ascii 256))
  (local-test-timestamp uint)
  (environment (string-ascii 50))
  (test-count uint)
)
  (let (
    (new-badge-id (+ (var-get badge-counter) u1))
    (developer tx-sender)
    (current-height stacks-block-height)
    (expiry (+ current-height u52560)) ;; ~1 year in blocks
  )
    ;; Validate inputs
    (asserts! (> (len test-description) u0) err-invalid-input)
    (asserts! (> test-count u0) err-invalid-input)
    (asserts! (>= test-count u3) err-insufficient-tests)
    (asserts! (> (len environment) u0) err-invalid-environment)
    
    ;; Create badge
    (map-set badges
      { badge-id: new-badge-id }
      {
        developer: developer,
        test-description: test-description,
        local-test-timestamp: local-test-timestamp,
        production-failed: false,
        revoked: false,
        issue-date: current-height,
        expiry-date: expiry,
        environment: environment,
        test-count: test-count
      }
    )
    
    ;; Set ownership
    (map-set badge-ownership
      { developer: developer, badge-id: new-badge-id }
      { owned: true }
    )
    
    ;; Update developer stats
    (let (
      (current-stats (default-to
        { total-badges: u0, active-badges: u0, revoked-badges: u0, success-rate: u100, first-badge-date: current-height, last-badge-date: current-height }
        (get-developer-stats developer)
      ))
    )
      (map-set developer-stats
        { developer: developer }
        {
          total-badges: (+ (get total-badges current-stats) u1),
          active-badges: (+ (get active-badges current-stats) u1),
          revoked-badges: (get revoked-badges current-stats),
          success-rate: (get success-rate current-stats),
          first-badge-date: (if (is-eq (get total-badges current-stats) u0) current-height (get first-badge-date current-stats)),
          last-badge-date: current-height
        }
      )
    )
    
    ;; Update counters
    (var-set badge-counter new-badge-id)
    (var-set total-certifications (+ (var-get total-certifications) u1))
    
    ;; Update environment stats
    (update-environment-stats environment false)
    
    (ok new-badge-id)
  )
)

(define-public (revoke-badge (badge-id uint) (reason (string-ascii 256)))
  (let (
    (badge-data (unwrap! (get-badge badge-id) err-not-found))
    (developer (get developer badge-data))
  )
    ;; Only owner or badge holder can revoke
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender developer)) err-unauthorized)
    (asserts! (not (get revoked badge-data)) err-badge-revoked)
    
    ;; Revoke badge
    (map-set badges
      { badge-id: badge-id }
      (merge badge-data { revoked: true })
    )
    
    ;; Update developer stats
    (match (get-developer-stats developer)
      stats
        (map-set developer-stats
          { developer: developer }
          {
            total-badges: (get total-badges stats),
            active-badges: (- (get active-badges stats) u1),
            revoked-badges: (+ (get revoked-badges stats) u1),
            success-rate: (calculate-success-rate
              (- (get active-badges stats) u1)
              (get total-badges stats)
            ),
            first-badge-date: (get first-badge-date stats),
            last-badge-date: (get last-badge-date stats)
          }
        )
      true
    )
    
    ;; Update counters
    (var-set total-revocations (+ (var-get total-revocations) u1))
    
    ;; Update environment stats
    (update-environment-stats (get environment badge-data) true)
    
    (ok true)
  )
)

(define-public (mark-production-failure (badge-id uint))
  (let (
    (badge-data (unwrap! (get-badge badge-id) err-not-found))
  )
    ;; Only contract owner can mark production failures
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get revoked badge-data)) err-badge-revoked)
    
    ;; Mark as failed
    (map-set badges
      { badge-id: badge-id }
      (merge badge-data { production-failed: true })
    )
    
    (ok true)
  )
)

(define-public (set-certification-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-fee u0) err-invalid-input)
    (var-set certification-fee new-fee)
    (ok true)
  )
)

(define-public (transfer-badge (badge-id uint) (recipient principal))
  (let (
    (badge-data (unwrap! (get-badge badge-id) err-not-found))
    (current-owner (get developer badge-data))
  )
    ;; Only current owner can transfer
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    (asserts! (not (get revoked badge-data)) err-badge-revoked)
    (asserts! (is-badge-valid badge-id) err-badge-expired)
    
    ;; Update badge ownership
    (map-set badges
      { badge-id: badge-id }
      (merge badge-data { developer: recipient })
    )
    
    ;; Remove from old owner
    (map-set badge-ownership
      { developer: current-owner, badge-id: badge-id }
      { owned: false }
    )
    
    ;; Add to new owner
    (map-set badge-ownership
      { developer: recipient, badge-id: badge-id }
      { owned: true }
    )
    
    (ok true)
  )
)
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

