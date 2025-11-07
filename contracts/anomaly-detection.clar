;; Anomaly Detection Contract
;; Monitors canal infrastructure using SAR satellite data and level sensors

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-invalid-location (err u102))
(define-constant err-invalid-reading (err u103))
(define-constant err-location-not-found (err u104))
(define-constant err-threshold-invalid (err u105))

;; Severity levels
(define-constant severity-low u1)
(define-constant severity-medium u2)
(define-constant severity-high u3)

;; Data Variables
(define-data-var variance-threshold uint u25) ;; 25% variance triggers anomaly
(define-data-var min-readings-required uint u5)
(define-data-var oracle-address principal tx-sender)
(define-data-var contract-paused bool false)
(define-data-var total-locations uint u0)
(define-data-var total-anomalies uint u0)

;; Data Maps
(define-map sensor-readings
  { location-id: uint, timestamp: uint }
  {
    water-level: uint,
    sar-variance: uint,
    temperature: uint,
    recorded-by: principal
  }
)

(define-map location-info
  { location-id: uint }
  {
    latitude: int,
    longitude: int,
    baseline-level: uint,
    reading-count: uint,
    last-reading: uint,
    is-active: bool
  }
)

(define-map anomaly-records
  { anomaly-id: uint }
  {
    location-id: uint,
    detected-at: uint,
    severity: uint,
    variance-percent: uint,
    water-level: uint,
    sar-variance: uint,
    status: (string-ascii 20),
    flagged-by: principal
  }
)

(define-map authorized-oracles
  { oracle: principal }
  { is-authorized: bool }
)

;; Private Functions
(define-private (calculate-variance (current uint) (baseline uint))
  (let
    (
      (diff (if (> current baseline) 
                (- current baseline) 
                (- baseline current)))
      (variance (/ (* diff u100) baseline))
    )
    variance
  )
)

(define-private (determine-severity (variance uint))
  (if (>= variance u50)
    severity-high
    (if (>= variance u25)
      severity-medium
      severity-low
    )
  )
)

(define-private (is-anomaly (variance uint))
  (>= variance (var-get variance-threshold))
)

;; Read-only Functions
(define-read-only (get-location-info (location-id uint))
  (map-get? location-info { location-id: location-id })
)

(define-read-only (get-sensor-reading (location-id uint) (timestamp uint))
  (map-get? sensor-readings { location-id: location-id, timestamp: timestamp })
)

(define-read-only (get-anomaly-record (anomaly-id uint))
  (map-get? anomaly-records { anomaly-id: anomaly-id })
)

(define-read-only (get-variance-threshold)
  (ok (var-get variance-threshold))
)

(define-read-only (get-total-anomalies)
  (ok (var-get total-anomalies))
)

(define-read-only (get-total-locations)
  (ok (var-get total-locations))
)

(define-read-only (is-oracle-authorized (oracle principal))
  (default-to false (get is-authorized (map-get? authorized-oracles { oracle: oracle })))
)

(define-read-only (calculate-anomaly-score (location-id uint) (current-level uint))
  (match (map-get? location-info { location-id: location-id })
    location-data
      (let
        (
          (baseline (get baseline-level location-data))
          (variance (calculate-variance current-level baseline))
          (severity (determine-severity variance))
        )
        (ok { variance: variance, severity: severity, is-anomaly: (is-anomaly variance) })
      )
    err-location-not-found
  )
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

;; Public Functions
(define-public (register-location (location-id uint) (latitude int) (longitude int) (baseline-level uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (> baseline-level u0) err-invalid-reading)
    
    (map-set location-info
      { location-id: location-id }
      {
        latitude: latitude,
        longitude: longitude,
        baseline-level: baseline-level,
        reading-count: u0,
        last-reading: u0,
        is-active: true
      }
    )
    (var-set total-locations (+ (var-get total-locations) u1))
    (ok true)
  )
)

(define-public (submit-sensor-reading 
  (location-id uint) 
  (timestamp uint) 
  (water-level uint) 
  (sar-variance uint)
  (temperature uint))
  (begin
    (asserts! (is-oracle-authorized tx-sender) err-unauthorized)
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (is-some (map-get? location-info { location-id: location-id })) err-location-not-found)
    (asserts! (> water-level u0) err-invalid-reading)
    
    (map-set sensor-readings
      { location-id: location-id, timestamp: timestamp }
      {
        water-level: water-level,
        sar-variance: sar-variance,
        temperature: temperature,
        recorded-by: tx-sender
      }
    )
    
    ;; Update location info
    (match (map-get? location-info { location-id: location-id })
      location-data
        (map-set location-info
          { location-id: location-id }
          (merge location-data {
            reading-count: (+ (get reading-count location-data) u1),
            last-reading: timestamp
          })
        )
      false
    )
    
    (ok true)
  )
)

(define-public (flag-anomaly (location-id uint) (timestamp uint))
  (let
    (
      (reading (unwrap! (map-get? sensor-readings { location-id: location-id, timestamp: timestamp }) err-invalid-reading))
      (location (unwrap! (map-get? location-info { location-id: location-id }) err-location-not-found))
      (water-level (get water-level reading))
      (baseline (get baseline-level location))
      (variance (calculate-variance water-level baseline))
      (severity (determine-severity variance))
      (anomaly-id (+ (var-get total-anomalies) u1))
    )
    (asserts! (is-oracle-authorized tx-sender) err-unauthorized)
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (is-anomaly variance) err-threshold-invalid)
    
    (map-set anomaly-records
      { anomaly-id: anomaly-id }
      {
        location-id: location-id,
        detected-at: timestamp,
        severity: severity,
        variance-percent: variance,
        water-level: water-level,
        sar-variance: (get sar-variance reading),
        status: "pending",
        flagged-by: tx-sender
      }
    )
    
    (var-set total-anomalies anomaly-id)
    (ok anomaly-id)
  )
)

(define-public (update-anomaly-status (anomaly-id uint) (new-status (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (match (map-get? anomaly-records { anomaly-id: anomaly-id })
      anomaly
        (begin
          (map-set anomaly-records
            { anomaly-id: anomaly-id }
            (merge anomaly { status: new-status })
          )
          (ok true)
        )
      err-invalid-location
    )
  )
)

(define-public (update-variance-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= new-threshold u10) (<= new-threshold u100)) err-threshold-invalid)
    (var-set variance-threshold new-threshold)
    (ok true)
  )
)

(define-public (authorize-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-oracles { oracle: oracle } { is-authorized: true })
    (ok true)
  )
)

(define-public (revoke-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-oracles { oracle: oracle } { is-authorized: false })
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

(define-public (update-location-baseline (location-id uint) (new-baseline uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-baseline u0) err-invalid-reading)
    
    (match (map-get? location-info { location-id: location-id })
      location-data
        (begin
          (map-set location-info
            { location-id: location-id }
            (merge location-data { baseline-level: new-baseline })
          )
          (ok true)
        )
      err-location-not-found
    )
  )
)

;; Initialize contract
(begin
  (map-set authorized-oracles { oracle: contract-owner } { is-authorized: true })
)

