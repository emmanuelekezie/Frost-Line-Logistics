;; Temperature-Monitored Supply Chain Management System Smart Contract
;; 
;; This smart contract provides an immutable, blockchain-based solution for tracking
;; temperature-sensitive cargo throughout the supply chain. It ensures compliance with
;; temperature requirements for pharmaceuticals, vaccines, biologics, and perishable goods
;; by recording real-time environmental data from IoT sensors, automatically detecting
;; violations, maintaining comprehensive audit trails, and enabling multi-stakeholder
;; authorization. The system creates transparent, tamper-proof records that satisfy
;; regulatory requirements while providing real-time visibility to all authorized parties.

;; Error codes for contract operation failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-SHIPMENT-NOT-FOUND (err u101))
(define-constant ERR-INVALID-TEMPERATURE (err u102))
(define-constant ERR-SHIPMENT-ALREADY-EXISTS (err u103))
(define-constant ERR-TEMPERATURE-VIOLATION (err u104))
(define-constant ERR-INVALID-TIMESTAMP (err u105))
(define-constant ERR-SHIPMENT-COMPLETED (err u106))
(define-constant ERR-INVALID-THRESHOLD (err u107))
(define-constant ERR-SENSOR-NOT-AUTHORIZED (err u108))
(define-constant ERR-INVALID-STATUS (err u109))
(define-constant ERR-INVALID-INPUT (err u110))
(define-constant ERR-INVALID-SENSOR-ID (err u111))
(define-constant ERR-INVALID-PRINCIPAL (err u112))
(define-constant ERR-INVALID-STRING (err u113))

;; Temperature and system boundary constraints
(define-constant minimum-allowed-temperature-celsius -8000)
(define-constant maximum-allowed-temperature-celsius 6000)
(define-constant maximum-block-height-timestamp u4294967295)
(define-constant maximum-humidity-percentage u100)
(define-constant maximum-shipment-identifier u4294967295)

;; Administrative authority for contract management
(define-constant contract-administrator tx-sender)

;; Shipment workflow state identifiers
(define-constant shipment-state-initialized u0)
(define-constant shipment-state-in-transit u1)
(define-constant shipment-state-delivered u2)
(define-constant shipment-state-compromised u3)

;; Core shipment tracking records with complete metadata
(define-map shipment-records
  { shipment-identifier: uint }
  {
    originating-party: principal,
    destination-party: principal,
    transport-provider: principal,
    cargo-description: (string-ascii 50),
    minimum-temperature-threshold: int,
    maximum-temperature-threshold: int,
    creation-block-height: uint,
    current-workflow-state: uint,
    temperature-breach-count: uint,
    last-modification-block-height: uint
  }
)

;; Environmental monitoring data from IoT sensor network
(define-map environmental-measurements
  { shipment-identifier: uint, measurement-sequence-number: uint }
  {
    recorded-temperature-value: int,
    recorded-humidity-percentage: uint,
    measurement-block-height: uint,
    monitoring-device-identifier: (string-ascii 32),
    geographic-coordinates: (string-ascii 100),
    threshold-violation-detected: bool
  }
)

;; Measurement count tracking per shipment
(define-map measurement-sequence-counters
  { shipment-identifier: uint }
  { total-measurements: uint }
)

;; Authorized monitoring device registry
(define-map monitoring-device-registry
  { device-identifier: (string-ascii 32) }
  {
    device-operator-principal: principal,
    certification-active-status: bool,
    last-calibration-block-height: uint
  }
)

;; Sequential shipment identifier generator
(define-data-var next-available-shipment-id uint u1)

;; Immutable compliance and activity log
(define-map compliance-audit-trail
  { audit-record-identifier: uint }
  {
    activity-classification: (string-ascii 20),
    associated-shipment-id: uint,
    event-block-height: uint,
    event-description-details: (string-ascii 200)
  }
)

;; Sequential audit event identifier generator
(define-data-var next-available-audit-id uint u1)

;; Validates monitoring device identifier format and length
(define-private (validate-device-identifier (device-id (string-ascii 32)))
  (and 
    (> (len device-id) u0)
    (<= (len device-id) u32)
  )
)

;; Validates cargo description content and length
(define-private (validate-cargo-description (description-text (string-ascii 50)))
  (and 
    (> (len description-text) u0)
    (<= (len description-text) u50)
  )
)

;; Validates geographic location string format
(define-private (validate-location-string (location-data (string-ascii 100)))
  (and 
    (> (len location-data) u0)
    (<= (len location-data) u100)
  )
)

;; Validates principal address is not zero address
(define-private (validate-principal-address (wallet-address principal))
  (not (is-eq wallet-address 'ST000000000000000000002AMW42H))
)

;; Validates shipment identifier within acceptable range
(define-private (validate-shipment-identifier (identifier-value uint))
  (and 
    (> identifier-value u0)
    (<= identifier-value maximum-shipment-identifier)
  )
)

;; Validates humidity percentage within physical limits
(define-private (validate-humidity-value (humidity-reading uint))
  (<= humidity-reading maximum-humidity-percentage)
)

;; Registers new IoT monitoring device for temperature tracking
(define-public (register-monitoring-device (device-id (string-ascii 32)) (device-operator principal))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-device-identifier device-id) ERR-INVALID-SENSOR-ID)
    (asserts! (validate-principal-address device-operator) ERR-INVALID-PRINCIPAL)
    
    (map-set monitoring-device-registry
      { device-identifier: device-id }
      {
        device-operator-principal: device-operator,
        certification-active-status: true,
        last-calibration-block-height: block-height
      }
    )
    (ok true)
  )
)

;; Initializes new temperature-controlled cargo shipment
(define-public (initialize-cargo-shipment
  (receiving-party principal) 
  (logistics-provider principal) 
  (cargo-type-description (string-ascii 50))
  (lower-temperature-limit int)
  (upper-temperature-limit int))
  (let ((new-shipment-id (var-get next-available-shipment-id)))
    
    (asserts! (validate-principal-address receiving-party) ERR-INVALID-PRINCIPAL)
    (asserts! (validate-principal-address logistics-provider) ERR-INVALID-PRINCIPAL)
    (asserts! (validate-cargo-description cargo-type-description) ERR-INVALID-STRING)
    (asserts! (and (>= lower-temperature-limit minimum-allowed-temperature-celsius) 
                   (<= upper-temperature-limit maximum-allowed-temperature-celsius)) ERR-INVALID-THRESHOLD)
    (asserts! (< lower-temperature-limit upper-temperature-limit) ERR-INVALID-THRESHOLD)
    (asserts! (is-none (map-get? shipment-records { shipment-identifier: new-shipment-id })) 
              ERR-SHIPMENT-ALREADY-EXISTS)
    
    (map-set shipment-records
      { shipment-identifier: new-shipment-id }
      {
        originating-party: tx-sender,
        destination-party: receiving-party,
        transport-provider: logistics-provider,
        cargo-description: cargo-type-description,
        minimum-temperature-threshold: lower-temperature-limit,
        maximum-temperature-threshold: upper-temperature-limit,
        creation-block-height: block-height,
        current-workflow-state: shipment-state-initialized,
        temperature-breach-count: u0,
        last-modification-block-height: block-height
      }
    )
    
    (map-set measurement-sequence-counters
      { shipment-identifier: new-shipment-id }
      { total-measurements: u0 }
    )
    
    (var-set next-available-shipment-id (+ new-shipment-id u1))
    
    (unwrap! (record-audit-event "SHIPMENT_CREATED" new-shipment-id "New shipment initialized") 
             ERR-UNAUTHORIZED-ACCESS)
    (ok new-shipment-id)
  )
)

;; Records environmental measurement from authorized monitoring device
(define-public (record-environmental-data
  (target-shipment-id uint)
  (temperature-reading int)
  (humidity-reading uint)
  (device-id (string-ascii 32))
  (location-info (string-ascii 100)))
  (let (
    (shipment-info (unwrap! (map-get? shipment-records { shipment-identifier: target-shipment-id }) 
                           ERR-SHIPMENT-NOT-FOUND))
    (device-info (unwrap! (map-get? monitoring-device-registry { device-identifier: device-id }) 
                          ERR-SENSOR-NOT-AUTHORIZED))
    (measurement-counter (default-to { total-measurements: u0 } 
                         (map-get? measurement-sequence-counters { shipment-identifier: target-shipment-id })))
    (current-measurement-number (get total-measurements measurement-counter))
    (is-temperature-violation (or (< temperature-reading (get minimum-temperature-threshold shipment-info)) 
                      (> temperature-reading (get maximum-temperature-threshold shipment-info))))
  )
    (asserts! (validate-shipment-identifier target-shipment-id) ERR-INVALID-INPUT)
    (asserts! (validate-humidity-value humidity-reading) ERR-INVALID-INPUT)
    (asserts! (validate-device-identifier device-id) ERR-INVALID-SENSOR-ID)
    (asserts! (validate-location-string location-info) ERR-INVALID-STRING)
    (asserts! (get certification-active-status device-info) ERR-SENSOR-NOT-AUTHORIZED)
    (asserts! (and (>= temperature-reading minimum-allowed-temperature-celsius) 
                   (<= temperature-reading maximum-allowed-temperature-celsius)) ERR-INVALID-TEMPERATURE)
    (asserts! (< (get current-workflow-state shipment-info) shipment-state-delivered) 
              ERR-SHIPMENT-COMPLETED)
    
    (map-set environmental-measurements
      { shipment-identifier: target-shipment-id, measurement-sequence-number: current-measurement-number }
      {
        recorded-temperature-value: temperature-reading,
        recorded-humidity-percentage: humidity-reading,
        measurement-block-height: block-height,
        monitoring-device-identifier: device-id,
        geographic-coordinates: location-info,
        threshold-violation-detected: is-temperature-violation
      }
    )
    
    (map-set measurement-sequence-counters
      { shipment-identifier: target-shipment-id }
      { total-measurements: (+ current-measurement-number u1) }
    )
    
    (map-set shipment-records
      { shipment-identifier: target-shipment-id }
      (merge shipment-info {
        last-modification-block-height: block-height,
        temperature-breach-count: (if is-temperature-violation 
          (+ (get temperature-breach-count shipment-info) u1)
          (get temperature-breach-count shipment-info)
        ),
        current-workflow-state: (if is-temperature-violation 
                    shipment-state-compromised 
                    (get current-workflow-state shipment-info))
      })
    )
    
    (if is-temperature-violation
      (begin
        (unwrap! (record-audit-event "TEMP_VIOLATION" target-shipment-id 
          (concat "Temp: " (convert-int-to-ascii temperature-reading))) ERR-UNAUTHORIZED-ACCESS)
        (ok current-measurement-number)
      )
      (ok current-measurement-number)
    )
  )
)

;; Updates shipment lifecycle state with proper authorization
(define-public (update-shipment-state (target-shipment-id uint) (new-state-value uint))
  (let ((shipment-info (unwrap! (map-get? shipment-records { shipment-identifier: target-shipment-id }) 
                               ERR-SHIPMENT-NOT-FOUND)))
    
    (asserts! (validate-shipment-identifier target-shipment-id) ERR-INVALID-INPUT)
    (asserts! (or 
      (is-eq tx-sender (get originating-party shipment-info))
      (is-eq tx-sender (get destination-party shipment-info))
      (is-eq tx-sender (get transport-provider shipment-info))
    ) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (<= new-state-value shipment-state-compromised) ERR-INVALID-STATUS)
    
    (map-set shipment-records
      { shipment-identifier: target-shipment-id }
      (merge shipment-info { 
        current-workflow-state: new-state-value,
        last-modification-block-height: block-height
      })
    )
    
    (unwrap! (record-audit-event "STATUS_UPDATE" target-shipment-id 
      (concat "New status: " (convert-uint-to-ascii new-state-value))) ERR-UNAUTHORIZED-ACCESS)
    (ok true)
  )
)

;; Retrieves complete shipment information by identifier
(define-read-only (get-shipment-details (target-shipment-id uint))
  (map-get? shipment-records { shipment-identifier: target-shipment-id })
)

;; Retrieves specific environmental measurement record
(define-read-only (get-measurement-record (target-shipment-id uint) (measurement-number uint))
  (map-get? environmental-measurements { shipment-identifier: target-shipment-id, measurement-sequence-number: measurement-number })
)

;; Checks if shipment has recorded temperature violations
(define-read-only (check-violation-status (target-shipment-id uint))
  (match (map-get? shipment-records { shipment-identifier: target-shipment-id })
    shipment-data (ok (> (get temperature-breach-count shipment-data) u0))
    ERR-SHIPMENT-NOT-FOUND
  )
)

;; Returns total number of measurements for shipment
(define-read-only (get-total-measurements (target-shipment-id uint))
  (match (map-get? measurement-sequence-counters { shipment-identifier: target-shipment-id })
    counter-data (ok (get total-measurements counter-data))
    (ok u0)
  )
)

;; Verifies if monitoring device has active certification
(define-read-only (check-device-certification (device-id (string-ascii 32)))
  (match (map-get? monitoring-device-registry { device-identifier: device-id })
    device-data (ok (get certification-active-status device-data))
    (ok false)
  )
)

;; Calculates temperature compliance percentage for shipment
(define-read-only (calculate-compliance-percentage (target-shipment-id uint))
  (let (
    (shipment-info (unwrap! (map-get? shipment-records { shipment-identifier: target-shipment-id }) 
                            ERR-SHIPMENT-NOT-FOUND))
    (measurement-count (unwrap-panic (get-total-measurements target-shipment-id)))
    (violation-count (get temperature-breach-count shipment-info))
  )
    (if (is-eq measurement-count u0)
      (ok u100)
      (ok (/ (* (- measurement-count violation-count) u100) measurement-count))
    )
  )
)

;; Records event to immutable audit trail
(define-private (record-audit-event (event-category (string-ascii 20)) (related-shipment-id uint) (event-details (string-ascii 200)))
  (let ((new-audit-id (var-get next-available-audit-id)))
    (map-set compliance-audit-trail
      { audit-record-identifier: new-audit-id }
      {
        activity-classification: event-category,
        associated-shipment-id: related-shipment-id,
        event-block-height: block-height,
        event-description-details: event-details
      }
    )
    (var-set next-available-audit-id (+ new-audit-id u1))
    (ok new-audit-id)
  )
)

;; Converts unsigned integer to ASCII string representation
(define-read-only (convert-uint-to-ascii (numeric-value uint))
  (if (is-eq numeric-value u0) "0"
    (if (is-eq numeric-value u1) "1"
      (if (is-eq numeric-value u2) "2"
        (if (is-eq numeric-value u3) "3"
          (if (is-eq numeric-value u4) "4"
            (if (is-eq numeric-value u5) "5"
              (if (is-eq numeric-value u6) "6"
                (if (is-eq numeric-value u7) "7"
                  (if (is-eq numeric-value u8) "8"
                    (if (is-eq numeric-value u9) "9"
                      "N"
                    )
                  )
                )
              )
            )
          )
        )
      )
    )
  )
)

;; Converts signed integer to ASCII string with negative support
(define-read-only (convert-int-to-ascii (numeric-value int))
  (if (>= numeric-value 0)
    (convert-uint-to-ascii (to-uint numeric-value))
    (concat "-" (convert-uint-to-ascii (to-uint (* numeric-value -1))))
  )
)

;; Revokes certification for compromised monitoring device
(define-public (revoke-device-certification (device-id (string-ascii 32)))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-device-identifier device-id) ERR-INVALID-SENSOR-ID)
    
    (match (map-get? monitoring-device-registry { device-identifier: device-id })
      device-data (begin
        (map-set monitoring-device-registry
          { device-identifier: device-id }
          (merge device-data { certification-active-status: false })
        )
        (ok true)
      )
      ERR-SENSOR-NOT-AUTHORIZED
    )
  )
)

;; Retrieves specific audit trail record by identifier
(define-read-only (get-audit-record (audit-id uint))
  (map-get? compliance-audit-trail { audit-record-identifier: audit-id })
)