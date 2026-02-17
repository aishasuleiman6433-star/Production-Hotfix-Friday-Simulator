;; title: rollback-speedrun-leaderboard
;; version:
;; summary:
;; description:
;; Rollback Speedrun Leaderboard Contract
;; Competitive rankings for fastest git revert operations after detecting error spikes

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u200))
(define-constant err-invalid-time (err u201))
(define-constant err-time-too-slow (err u202))
(define-constant err-unauthorized (err u300))
(define-constant err-leaderboard-full (err u301))
(define-constant err-duplicate-entry (err u302))
(define-constant max-leaderboard-size u100)
(define-constant min-speedrun-time u1) ;; Minimum 1 second
(define-constant max-speedrun-time u3600) ;; Maximum 1 hour

;; Data Variables
(define-data-var speedrun-counter uint u0)
(define-data-var total-speedruns uint u0)
(define-data-var total-participants uint u0)
(define-data-var world-record uint u999999)
(define-data-var world-record-holder (optional principal) none)

;; Data Maps
(define-map speedruns
  { speedrun-id: uint }
  {
    developer: principal,
    completion-time: uint,
    description: (string-ascii 256),
    timestamp: uint,
    error-count: uint,
    commit-count: uint,
    verified: bool,
    rank: uint
  }
)

(define-map developer-records
  { developer: principal }
  {
    best-time: uint,
    total-runs: uint,
    average-time: uint,
    first-run-date: uint,
    last-run-date: uint,
    total-reverts: uint,
    current-streak: uint
  }
)

(define-map leaderboard-entries
  { rank: uint }
  {
    developer: principal,
    speedrun-id: uint,
    completion-time: uint
  }
)

(define-map speedrun-participants
  { developer: principal, speedrun-id: uint }
  { participated: bool }
)

(define-map daily-records
  { date: uint }
  {
    fastest-time: uint,
    fastest-developer: principal,
    total-runs: uint
  }
)

;; Read-only functions
(define-read-only (get-speedrun (speedrun-id uint))
  (map-get? speedruns { speedrun-id: speedrun-id })
)

(define-read-only (get-developer-record (developer principal))
  (map-get? developer-records { developer: developer })
)

(define-read-only (get-leaderboard-entry (rank uint))
  (map-get? leaderboard-entries { rank: rank })
)

(define-read-only (get-world-record)
  (ok {
    time: (var-get world-record),
    holder: (var-get world-record-holder)
  })
)

(define-read-only (get-total-speedruns)
  (var-get total-speedruns)
)

(define-read-only (get-total-participants)
  (var-get total-participants)
)

(define-read-only (get-daily-record (date uint))
  (map-get? daily-records { date: date })
)

(define-read-only (has-participated (developer principal) (speedrun-id uint))
  (default-to false
    (get participated (map-get? speedrun-participants { developer: developer, speedrun-id: speedrun-id }))
  )
)

(define-read-only (calculate-average (total uint) (count uint))
  (if (is-eq count u0)
    u0
    (/ total count)
  )
)

(define-read-only (is-time-valid (time uint))
  (and (>= time min-speedrun-time) (<= time max-speedrun-time))
)

(define-read-only (get-developer-rank (developer principal))
  (let (
    (record (get-developer-record developer))
  )
    (match record
      dev-record
        (ok (get best-time dev-record))
      err-not-found
    )
  )
)

;; Private functions
(define-private (increment-speedrun-counter)
  (let ((current-count (var-get speedrun-counter)))
    (var-set speedrun-counter (+ current-count u1))
    current-count
  )
)

(define-private (update-world-record (time uint) (developer principal))
  (begin
    (if (< time (var-get world-record))
      (begin
        (var-set world-record time)
        (var-set world-record-holder (some developer))
        true
      )
      false
    )
  )
)

(define-private (update-daily-record (date uint) (time uint) (developer principal))
  (let (
    (current-record (default-to
      { fastest-time: u999999, fastest-developer: developer, total-runs: u0 }
      (get-daily-record date)
    ))
  )
    (map-set daily-records
      { date: date }
      {
        fastest-time: (if (< time (get fastest-time current-record)) time (get fastest-time current-record)),
        fastest-developer: (if (< time (get fastest-time current-record)) developer (get fastest-developer current-record)),
        total-runs: (+ (get total-runs current-record) u1)
      }
    )
  )
)

(define-private (calculate-rank (time uint))
  (let (
    (total (var-get total-speedruns))
  )
    ;; Simplified ranking: faster time = better rank
    (if (< time u30)
      u1 ;; Under 30 seconds: Rank 1
      (if (< time u60)
        u2 ;; Under 1 minute: Rank 2
        (if (< time u120)
          u3 ;; Under 2 minutes: Rank 3
          (if (< time u300)
            u4 ;; Under 5 minutes: Rank 4
            u5 ;; 5+ minutes: Rank 5
          )
        )
      )
    )
  )
)

;; Public functions
(define-public (submit-speedrun
  (completion-time uint)
  (description (string-ascii 256))
  (error-count uint)
  (commit-count uint)
)
  (let (
    (new-speedrun-id (+ (var-get speedrun-counter) u1))
    (developer tx-sender)
    (current-time stacks-block-height)
    (calculated-rank (calculate-rank completion-time))
  )
    ;; Validate inputs
    (asserts! (is-time-valid completion-time) err-invalid-time)
    (asserts! (> (len description) u0) err-invalid-input)
    (asserts! (> error-count u0) err-invalid-input)
    (asserts! (> commit-count u0) err-invalid-input)
    
    ;; Create speedrun entry
    (map-set speedruns
      { speedrun-id: new-speedrun-id }
      {
        developer: developer,
        completion-time: completion-time,
        description: description,
        timestamp: current-time,
        error-count: error-count,
        commit-count: commit-count,
        verified: false,
        rank: calculated-rank
      }
    )
    
    ;; Mark participation
    (map-set speedrun-participants
      { developer: developer, speedrun-id: new-speedrun-id }
      { participated: true }
    )
    
    ;; Update developer records
    (let (
      (current-record (default-to
        { best-time: u999999, total-runs: u0, average-time: u0, first-run-date: current-time, last-run-date: current-time, total-reverts: u0, current-streak: u0 }
        (get-developer-record developer)
      ))
      (is-new-best (< completion-time (get best-time current-record)))
      (new-total-runs (+ (get total-runs current-record) u1))
      (new-total-time (+ (* (get average-time current-record) (get total-runs current-record)) completion-time))
    )
      (map-set developer-records
        { developer: developer }
        {
          best-time: (if is-new-best completion-time (get best-time current-record)),
          total-runs: new-total-runs,
          average-time: (calculate-average new-total-time new-total-runs),
          first-run-date: (if (is-eq (get total-runs current-record) u0) current-time (get first-run-date current-record)),
          last-run-date: current-time,
          total-reverts: (+ (get total-reverts current-record) commit-count),
          current-streak: (+ (get current-streak current-record) u1)
        }
      )
      
      ;; Check if this is a new participant
      (if (is-eq (get total-runs current-record) u0)
        (var-set total-participants (+ (var-get total-participants) u1))
        false
      )
    )
    
    ;; Update counters
    (var-set speedrun-counter new-speedrun-id)
    (var-set total-speedruns (+ (var-get total-speedruns) u1))
    
    ;; Update world record
    (update-world-record completion-time developer)
    
    ;; Update daily record
    (update-daily-record current-time completion-time developer)
    
    (ok new-speedrun-id)
  )
)

(define-public (verify-speedrun (speedrun-id uint))
  (let (
    (speedrun-data (unwrap! (get-speedrun speedrun-id) err-not-found))
  )
    ;; Only contract owner can verify
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get verified speedrun-data)) err-already-exists)
    
    ;; Verify speedrun
    (map-set speedruns
      { speedrun-id: speedrun-id }
      (merge speedrun-data { verified: true })
    )
    
    (ok true)
  )
)

(define-public (update-leaderboard (rank uint) (speedrun-id uint))
  (let (
    (speedrun-data (unwrap! (get-speedrun speedrun-id) err-not-found))
  )
    ;; Only contract owner can update leaderboard
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= rank max-leaderboard-size) err-leaderboard-full)
    (asserts! (get verified speedrun-data) err-unauthorized)
    
    ;; Update leaderboard
    (map-set leaderboard-entries
      { rank: rank }
      {
        developer: (get developer speedrun-data),
        speedrun-id: speedrun-id,
        completion-time: (get completion-time speedrun-data)
      }
    )
    
    (ok true)
  )
)

(define-public (reset-developer-streak (developer principal))
  (let (
    (record (unwrap! (get-developer-record developer) err-not-found))
  )
    ;; Only contract owner can reset streaks
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set developer-records
      { developer: developer }
      (merge record { current-streak: u0 })
    )
    
    (ok true)
  )
)

(define-public (delete-speedrun (speedrun-id uint))
  (let (
    (speedrun-data (unwrap! (get-speedrun speedrun-id) err-not-found))
    (developer (get developer speedrun-data))
  )
    ;; Only owner or speedrun creator can delete
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender developer)) err-unauthorized)
    
    ;; Remove speedrun (in Clarity, we can't actually delete, so we mark it as invalid by setting verified to false)
    (map-set speedruns
      { speedrun-id: speedrun-id }
      (merge speedrun-data { verified: false, completion-time: u999999 })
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

