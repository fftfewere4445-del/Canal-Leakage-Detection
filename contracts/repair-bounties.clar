;; Repair Bounties Contract
;; Manages repair bounties for detected canal leaks with verification and payouts

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-unauthorized (err u201))
(define-constant err-bounty-not-found (err u202))
(define-constant err-already-claimed (err u203))
(define-constant err-insufficient-stake (err u204))
(define-constant err-invalid-status (err u205))
(define-constant err-deadline-passed (err u206))
(define-constant err-insufficient-funds (err u207))
(define-constant err-not-claimant (err u208))
(define-constant err-validation-failed (err u209))

;; Bounty status constants
(define-constant status-open u1)
(define-constant status-claimed u2)
(define-constant status-submitted u3)
(define-constant status-validated u4)
(define-constant status-completed u5)
(define-constant status-disputed u6)

;; Configuration
(define-constant min-contractor-stake u1000000) ;; 1 STX
(define-constant base-bounty-amount u5000000) ;; 5 STX base
(define-constant repair-window u144) ;; blocks (~24 hours)
(define-constant validation-window u72) ;; blocks (~12 hours)

;; Data Variables
(define-data-var total-bounties uint u0)
(define-data-var total-contractors uint u0)
(define-data-var contract-paused bool false)
(define-data-var treasury-balance uint u0)
(define-data-var total-repairs-completed uint u0)
(define-data-var platform-fee-percent uint u5) ;; 5% fee

;; Data Maps
(define-map bounties
  { bounty-id: uint }
  {
    location-id: uint,
    anomaly-id: uint,
    severity: uint,
    amount: uint,
    created-at: uint,
    deadline: uint,
    status: uint,
    claimant: (optional principal),
    claimed-at: (optional uint),
    submitted-at: (optional uint),
    validated-at: (optional uint),
    completion-proof: (optional (string-ascii 256)),
    validator: (optional principal)
  }
)

(define-map contractors
  { contractor: principal }
  {
    reputation-score: uint,
    total-repairs: uint,
    successful-repairs: uint,
    total-earned: uint,
    stake-amount: uint,
    is-active: bool,
    registered-at: uint
  }
)

(define-map bounty-disputes
  { bounty-id: uint }
  {
    disputed-by: principal,
    disputed-at: uint,
    reason: (string-ascii 256),
    resolved: bool,
    resolution: (optional (string-ascii 256))
  }
)

(define-map post-repair-validations
  { bounty-id: uint }
  {
    water-level-before: uint,
    water-level-after: uint,
    sar-variance-before: uint,
    sar-variance-after: uint,
    improvement-percent: uint,
    validated-by: principal,
    validation-passed: bool
  }
)

;; Private Functions
(define-private (calculate-bounty-amount (severity uint))
  (if (is-eq severity u3)
    (* base-bounty-amount u3)
    (if (is-eq severity u2)
      (* base-bounty-amount u2)
      base-bounty-amount
    )
  )
)

(define-private (calculate-reputation-bonus (reputation uint))
  (/ (* reputation u100) u10)
)

(define-private (is-contractor-eligible (contractor principal))
  (match (map-get? contractors { contractor: contractor })
    contractor-data
      (and 
        (get is-active contractor-data)
        (>= (get stake-amount contractor-data) min-contractor-stake)
      )
    false
  )
)

(define-private (update-contractor-reputation (contractor principal) (success bool))
  (match (map-get? contractors { contractor: contractor })
    contractor-data
      (let
        (
          (current-score (get reputation-score contractor-data))
          (new-score (if success (+ current-score u10) (if (> current-score u5) (- current-score u5) u0)))
          (successful (if success (+ (get successful-repairs contractor-data) u1) (get successful-repairs contractor-data)))
        )
        (map-set contractors
          { contractor: contractor }
          (merge contractor-data {
            reputation-score: new-score,
            total-repairs: (+ (get total-repairs contractor-data) u1),
            successful-repairs: successful
          })
        )
        true
      )
    false
  )
)

;; Read-only Functions
(define-read-only (get-bounty (bounty-id uint))
  (map-get? bounties { bounty-id: bounty-id })
)

(define-read-only (get-contractor-info (contractor principal))
  (map-get? contractors { contractor: contractor })
)

(define-read-only (get-total-bounties)
  (ok (var-get total-bounties))
)

(define-read-only (get-total-repairs-completed)
  (ok (var-get total-repairs-completed))
)

(define-read-only (get-treasury-balance)
  (ok (var-get treasury-balance))
)

(define-read-only (get-dispute-info (bounty-id uint))
  (map-get? bounty-disputes { bounty-id: bounty-id })
)

(define-read-only (get-validation-data (bounty-id uint))
  (map-get? post-repair-validations { bounty-id: bounty-id })
)

(define-read-only (is-bounty-claimable (bounty-id uint) (contractor principal))
  (match (map-get? bounties { bounty-id: bounty-id })
    bounty
      (ok (and
        (is-eq (get status bounty) status-open)
        (< stacks-block-height (get deadline bounty))
        (is-contractor-eligible contractor)
      ))
    err-bounty-not-found
  )
)

;; Public Functions
(define-public (register-contractor (stake-amount uint))
  (begin
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (>= stake-amount min-contractor-stake) err-insufficient-stake)
    
    ;; Transfer stake to contract
    (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
    
    (map-set contractors
      { contractor: tx-sender }
      {
        reputation-score: u50,
        total-repairs: u0,
        successful-repairs: u0,
        total-earned: u0,
        stake-amount: stake-amount,
        is-active: true,
        registered-at: stacks-block-height
      }
    )
    (var-set total-contractors (+ (var-get total-contractors) u1))
    (ok true)
  )
)

(define-public (create-bounty (location-id uint) (anomaly-id uint) (severity uint))
  (let
    (
      (bounty-id (+ (var-get total-bounties) u1))
      (amount (calculate-bounty-amount severity))
      (deadline (+ stacks-block-height repair-window))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    
    (map-set bounties
      { bounty-id: bounty-id }
      {
        location-id: location-id,
        anomaly-id: anomaly-id,
        severity: severity,
        amount: amount,
        created-at: stacks-block-height,
        deadline: deadline,
        status: status-open,
        claimant: none,
        claimed-at: none,
        submitted-at: none,
        validated-at: none,
        completion-proof: none,
        validator: none
      }
    )
    
    (var-set total-bounties bounty-id)
    (ok bounty-id)
  )
)

(define-public (claim-bounty (bounty-id uint))
  (let
    (
      (bounty (unwrap! (map-get? bounties { bounty-id: bounty-id }) err-bounty-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (is-eq (get status bounty) status-open) err-already-claimed)
    (asserts! (< stacks-block-height (get deadline bounty)) err-deadline-passed)
    (asserts! (is-contractor-eligible tx-sender) err-insufficient-stake)
    
    (map-set bounties
      { bounty-id: bounty-id }
      (merge bounty {
        status: status-claimed,
        claimant: (some tx-sender),
        claimed-at: (some stacks-block-height)
      })
    )
    (ok true)
  )
)

(define-public (submit-repair (bounty-id uint) (completion-proof (string-ascii 256)))
  (let
    (
      (bounty (unwrap! (map-get? bounties { bounty-id: bounty-id }) err-bounty-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (is-eq (get status bounty) status-claimed) err-invalid-status)
    (asserts! (is-eq (some tx-sender) (get claimant bounty)) err-not-claimant)
    (asserts! (< stacks-block-height (get deadline bounty)) err-deadline-passed)
    
    (map-set bounties
      { bounty-id: bounty-id }
      (merge bounty {
        status: status-submitted,
        submitted-at: (some stacks-block-height),
        completion-proof: (some completion-proof)
      })
    )
    (ok true)
  )
)

(define-public (validate-repair 
  (bounty-id uint)
  (water-level-before uint)
  (water-level-after uint)
  (sar-variance-before uint)
  (sar-variance-after uint))
  (let
    (
      (bounty (unwrap! (map-get? bounties { bounty-id: bounty-id }) err-bounty-not-found))
      (water-improvement (if (> water-level-before water-level-after)
                           (/ (* (- water-level-before water-level-after) u100) water-level-before)
                           u0))
      (sar-improvement (if (> sar-variance-before sar-variance-after)
                         (/ (* (- sar-variance-before sar-variance-after) u100) sar-variance-before)
                         u0))
      (overall-improvement (/ (+ water-improvement sar-improvement) u2))
      (validation-passed (>= overall-improvement u20))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status bounty) status-submitted) err-invalid-status)
    
    (map-set post-repair-validations
      { bounty-id: bounty-id }
      {
        water-level-before: water-level-before,
        water-level-after: water-level-after,
        sar-variance-before: sar-variance-before,
        sar-variance-after: sar-variance-after,
        improvement-percent: overall-improvement,
        validated-by: tx-sender,
        validation-passed: validation-passed
      }
    )
    
    (map-set bounties
      { bounty-id: bounty-id }
      (merge bounty {
        status: status-validated,
        validated-at: (some stacks-block-height),
        validator: (some tx-sender)
      })
    )
    
    (if validation-passed
      (ok true)
      err-validation-failed
    )
  )
)

(define-public (release-payment (bounty-id uint))
  (let
    (
      (bounty (unwrap! (map-get? bounties { bounty-id: bounty-id }) err-bounty-not-found))
      (validation (unwrap! (map-get? post-repair-validations { bounty-id: bounty-id }) err-validation-failed))
      (contractor (unwrap! (get claimant bounty) err-not-claimant))
      (amount (get amount bounty))
      (fee (/ (* amount (var-get platform-fee-percent)) u100))
      (payout (- amount fee))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status bounty) status-validated) err-invalid-status)
    (asserts! (get validation-passed validation) err-validation-failed)
    
    ;; Transfer payout to contractor
    (try! (as-contract (stx-transfer? payout tx-sender contractor)))
    
    ;; Update contractor stats
    (match (map-get? contractors { contractor: contractor })
      contractor-data
        (map-set contractors
          { contractor: contractor }
          (merge contractor-data {
            total-earned: (+ (get total-earned contractor-data) payout)
          })
        )
      false
    )
    
    ;; Update reputation
    (update-contractor-reputation contractor true)
    
    ;; Update bounty status
    (map-set bounties
      { bounty-id: bounty-id }
      (merge bounty { status: status-completed })
    )
    
    ;; Update treasury and stats
    (var-set treasury-balance (+ (var-get treasury-balance) fee))
    (var-set total-repairs-completed (+ (var-get total-repairs-completed) u1))
    
    (ok true)
  )
)

(define-public (dispute-bounty (bounty-id uint) (reason (string-ascii 256)))
  (let
    (
      (bounty (unwrap! (map-get? bounties { bounty-id: bounty-id }) err-bounty-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    
    (map-set bounty-disputes
      { bounty-id: bounty-id }
      {
        disputed-by: tx-sender,
        disputed-at: stacks-block-height,
        reason: reason,
        resolved: false,
        resolution: none
      }
    )
    
    (map-set bounties
      { bounty-id: bounty-id }
      (merge bounty { status: status-disputed })
    )
    
    (ok true)
  )
)

(define-public (withdraw-contractor-stake (amount uint))
  (let
    (
      (contractor-data (unwrap! (map-get? contractors { contractor: tx-sender }) err-unauthorized))
      (current-stake (get stake-amount contractor-data))
      (remaining-stake (- current-stake amount))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (>= current-stake amount) err-insufficient-funds)
    (asserts! (or (>= remaining-stake min-contractor-stake) (is-eq remaining-stake u0)) err-insufficient-stake)
    
    ;; Transfer stake back to contractor
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    
    ;; Update contractor stake
    (map-set contractors
      { contractor: tx-sender }
      (merge contractor-data {
        stake-amount: remaining-stake,
        is-active: (>= remaining-stake min-contractor-stake)
      })
    )
    
    (ok true)
  )
)

(define-public (toggle-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

(define-public (fund-contract (amount uint))
  (begin
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (ok true)
  )
)

