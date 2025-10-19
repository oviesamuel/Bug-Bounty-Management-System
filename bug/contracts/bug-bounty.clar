;; Bug Bounty Management System
;; A comprehensive system for managing bug bounty programs

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-invalid-severity (err u106))
(define-constant err-already-claimed (err u107))

;; Data Variables
(define-data-var bug-counter uint u0)
(define-data-var program-counter uint u0)

;; Data Maps
(define-map programs
  { program-id: uint }
  {
    name: (string-ascii 50),
    owner: principal,
    total-pool: uint,
    available-pool: uint,
    active: bool,
    min-bounty: uint,
    max-bounty: uint
  }
)

(define-map bugs
  { bug-id: uint }
  {
    program-id: uint,
    reporter: principal,
    title: (string-ascii 100),
    severity: (string-ascii 10),
    status: (string-ascii 20),
    bounty-amount: uint,
    submission-height: uint,
    reviewer: (optional principal)
  }
)

(define-map bug-reports
  { bug-id: uint }
  {
    description: (string-ascii 500),
    reproduction-steps: (string-ascii 500)
  }
)

(define-map bounty-claims
  { bug-id: uint }
  { claimed: bool, claim-height: uint }
)

(define-map program-admins
  { program-id: uint, admin: principal }
  { authorized: bool }
)

(define-map reporter-stats
  { reporter: principal }
  { total-bugs: uint, total-earned: uint, verified-bugs: uint }
)

;; Read-only Functions
(define-read-only (get-program (program-id uint))
  (map-get? programs { program-id: program-id })
)

(define-read-only (get-bug (bug-id uint))
  (map-get? bugs { bug-id: bug-id })
)

(define-read-only (get-bug-report (bug-id uint))
  (map-get? bug-reports { bug-id: bug-id })
)

(define-read-only (get-reporter-stats (reporter principal))
  (default-to 
    { total-bugs: u0, total-earned: u0, verified-bugs: u0 }
    (map-get? reporter-stats { reporter: reporter })
  )
)

(define-read-only (is-program-admin (program-id uint) (admin principal))
  (default-to false
    (get authorized (map-get? program-admins { program-id: program-id, admin: admin }))
  )
)

(define-read-only (get-bug-counter)
  (var-get bug-counter)
)

(define-read-only (get-program-counter)
  (var-get program-counter)
)

;; Private Functions
(define-private (is-valid-severity (severity (string-ascii 10)))
  (or (is-eq severity "critical")
      (or (is-eq severity "high")
          (or (is-eq severity "medium")
              (is-eq severity "low"))))
)

(define-private (calculate-bounty (severity (string-ascii 10)) (min-bounty uint) (max-bounty uint))
  (if (is-eq severity "critical")
    max-bounty
    (if (is-eq severity "high")
      (/ (* max-bounty u75) u100)
      (if (is-eq severity "medium")
        (/ (* max-bounty u50) u100)
        min-bounty)))
)

;; Public Functions
(define-public (create-program (name (string-ascii 50)) (initial-pool uint) (min-bounty uint) (max-bounty uint))
  (let
    (
      (new-program-id (+ (var-get program-counter) u1))
    )
    (asserts! (> initial-pool u0) err-insufficient-funds)
    (asserts! (and (> min-bounty u0) (<= min-bounty max-bounty)) err-invalid-severity)
    (try! (stx-transfer? initial-pool tx-sender (as-contract tx-sender)))
    (map-set programs
      { program-id: new-program-id }
      {
        name: name,
        owner: tx-sender,
        total-pool: initial-pool,
        available-pool: initial-pool,
        active: true,
        min-bounty: min-bounty,
        max-bounty: max-bounty
      }
    )
    (var-set program-counter new-program-id)
    (ok new-program-id)
  )
)

(define-public (add-program-admin (program-id uint) (admin principal))
  (let
    (
      (program (unwrap! (get-program program-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner program)) err-owner-only)
    (map-set program-admins
      { program-id: program-id, admin: admin }
      { authorized: true }
    )
    (ok true)
  )
)

(define-public (submit-bug 
  (program-id uint) 
  (title (string-ascii 100)) 
  (severity (string-ascii 10))
  (description (string-ascii 500))
  (reproduction-steps (string-ascii 500)))
  (let
    (
      (program (unwrap! (get-program program-id) err-not-found))
      (new-bug-id (+ (var-get bug-counter) u1))
      (bounty (calculate-bounty severity (get min-bounty program) (get max-bounty program)))
    )
    (asserts! (get active program) err-invalid-status)
    (asserts! (is-valid-severity severity) err-invalid-severity)
    (asserts! (<= bounty (get available-pool program)) err-insufficient-funds)
    (map-set bugs
      { bug-id: new-bug-id }
      {
        program-id: program-id,
        reporter: tx-sender,
        title: title,
        severity: severity,
        status: "pending",
        bounty-amount: bounty,
        submission-height: block-height,
        reviewer: none
      }
    )
    (map-set bug-reports
      { bug-id: new-bug-id }
      { description: description, reproduction-steps: reproduction-steps }
    )
    (let
      (
        (stats (get-reporter-stats tx-sender))
      )
      (map-set reporter-stats
        { reporter: tx-sender }
        {
          total-bugs: (+ (get total-bugs stats) u1),
          total-earned: (get total-earned stats),
          verified-bugs: (get verified-bugs stats)
        }
      )
    )
    (var-set bug-counter new-bug-id)
    (ok new-bug-id)
  )
)

(define-public (review-bug (bug-id uint) (approved bool))
  (let
    (
      (bug (unwrap! (get-bug bug-id) err-not-found))
      (program (unwrap! (get-program (get program-id bug)) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get owner program))
                  (is-program-admin (get program-id bug) tx-sender))
              err-unauthorized)
    (asserts! (is-eq (get status bug) "pending") err-invalid-status)
    (map-set bugs
      { bug-id: bug-id }
      (merge bug { 
        status: (if approved "verified" "rejected"),
        reviewer: (some tx-sender)
      })
    )
    (if approved
      (let
        (
          (stats (get-reporter-stats (get reporter bug)))
        )
        (map-set reporter-stats
          { reporter: (get reporter bug) }
          {
            total-bugs: (get total-bugs stats),
            total-earned: (get total-earned stats),
            verified-bugs: (+ (get verified-bugs stats) u1)
          }
        )
        (ok true)
      )
      (ok true)
    )
  )
)

(define-public (claim-bounty (bug-id uint))
  (let
    (
      (bug (unwrap! (get-bug bug-id) err-not-found))
      (program (unwrap! (get-program (get program-id bug)) err-not-found))
      (claimed (default-to { claimed: false, claim-height: u0 }
                (map-get? bounty-claims { bug-id: bug-id })))
    )
    (asserts! (is-eq tx-sender (get reporter bug)) err-unauthorized)
    (asserts! (is-eq (get status bug) "verified") err-invalid-status)
    (asserts! (not (get claimed claimed)) err-already-claimed)
    (asserts! (>= (get available-pool program) (get bounty-amount bug)) err-insufficient-funds)
    (try! (as-contract (stx-transfer? (get bounty-amount bug) tx-sender (get reporter bug))))
    (map-set programs
      { program-id: (get program-id bug) }
      (merge program { 
        available-pool: (- (get available-pool program) (get bounty-amount bug))
      })
    )
    (map-set bounty-claims
      { bug-id: bug-id }
      { claimed: true, claim-height: block-height }
    )
    (let
      (
        (stats (get-reporter-stats (get reporter bug)))
      )
      (map-set reporter-stats
        { reporter: (get reporter bug) }
        {
          total-bugs: (get total-bugs stats),
          total-earned: (+ (get total-earned stats) (get bounty-amount bug)),
          verified-bugs: (get verified-bugs stats)
        }
      )
    )
    (ok true)
  )
)

(define-public (fund-program (program-id uint) (amount uint))
  (let
    (
      (program (unwrap! (get-program program-id) err-not-found))
    )
    (asserts! (> amount u0) err-insufficient-funds)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set programs
      { program-id: program-id }
      (merge program {
        total-pool: (+ (get total-pool program) amount),
        available-pool: (+ (get available-pool program) amount)
      })
    )
    (ok true)
  )
)

(define-public (toggle-program-status (program-id uint))
  (let
    (
      (program (unwrap! (get-program program-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner program)) err-owner-only)
    (map-set programs
      { program-id: program-id }
      (merge program { active: (not (get active program)) })
    )
    (ok true)
  )
)