;; Business License Verification Contract
;; Tracks permits for mobile printing and document services

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-INVALID-INPUT (err u501))
(define-constant ERR-NOT-FOUND (err u502))
(define-constant ERR-ALREADY-EXISTS (err u503))
(define-constant ERR-EXPIRED (err u504))

;; Data Variables
(define-data-var next-permit-id uint u1)
(define-data-var next-event-id uint u1)
(define-data-var mobile-permit-fee uint u500000) ;; 0.5 STX in microSTX
(define-data-var event-permit-fee uint u200000) ;; 0.2 STX in microSTX

;; Data Maps
(define-map mobile-permits
  { permit-id: uint }
  {
    business-license: uint,
    operator-name: (string-ascii 100),
    vehicle-info: (string-ascii 200),
    service-areas: (list 10 (string-ascii 100)),
    issue-date: uint,
    expiry-date: uint,
    status: (string-ascii 20),
    fee-paid: uint
  }
)

(define-map event-permits
  { event-id: uint }
  {
    business-license: uint,
    event-name: (string-ascii 200),
    event-location: (string-ascii 300),
    event-date: uint,
    duration-hours: uint,
    services-offered: (list 5 (string-ascii 100)),
    permit-status: (string-ascii 20),
    fee-paid: uint
  }
)

(define-map business-credentials
  { business-license: uint }
  {
    business-name: (string-ascii 100),
    owner-name: (string-ascii 100),
    registration-number: (string-ascii 50),
    tax-id: (string-ascii 50),
    insurance-policy: (string-ascii 100),
    verification-status: (string-ascii 20),
    last-verification-date: uint
  }
)

(define-map permit-violations
  { permit-id: uint, violation-date: uint }
  {
    violation-type: (string-ascii 50),
    description: (string-ascii 500),
    location: (string-ascii 200),
    fine-amount: uint,
    resolved: bool
  }
)

(define-map authorized-zones
  { zone-id: uint }
  {
    zone-name: (string-ascii 100),
    boundaries: (string-ascii 500),
    restrictions: (string-ascii 500),
    permit-required: bool,
    active: bool
  }
)

;; Read-only functions
(define-read-only (get-mobile-permit (permit-id uint))
  (map-get? mobile-permits { permit-id: permit-id })
)

(define-read-only (get-event-permit (event-id uint))
  (map-get? event-permits { event-id: event-id })
)

(define-read-only (get-business-credentials (business-license uint))
  (map-get? business-credentials { business-license: business-license })
)

(define-read-only (is-permit-valid (permit-id uint))
  (match (get-mobile-permit permit-id)
    permit-data
    (and
      (is-eq (get status permit-data) "active")
      (> (get expiry-date permit-data) block-height)
    )
    false
  )
)

(define-read-only (is-business-verified (business-license uint))
  (match (get-business-credentials business-license)
    credentials (is-eq (get verification-status credentials) "verified")
    false
  )
)

(define-read-only (get-zone-info (zone-id uint))
  (map-get? authorized-zones { zone-id: zone-id })
)

;; Public functions
(define-public (register-business-credentials (business-license uint) (business-name (string-ascii 100)) (owner-name (string-ascii 100)) (registration-number (string-ascii 50)) (tax-id (string-ascii 50)) (insurance-policy (string-ascii 100)))
  (begin
    (asserts! (> business-license u0) ERR-INVALID-INPUT)
    (asserts! (> (len business-name) u0) ERR-INVALID-INPUT)
    (asserts! (> (len owner-name) u0) ERR-INVALID-INPUT)
    (asserts! (> (len registration-number) u0) ERR-INVALID-INPUT)
    (asserts! (is-none (get-business-credentials business-license)) ERR-ALREADY-EXISTS)

    (map-set business-credentials
      { business-license: business-license }
      {
        business-name: business-name,
        owner-name: owner-name,
        registration-number: registration-number,
        tax-id: tax-id,
        insurance-policy: insurance-policy,
        verification-status: "pending",
        last-verification-date: u0
      }
    )

    (ok true)
  )
)

(define-public (verify-business-credentials (business-license uint))
  (let
    (
      (credentials (unwrap! (get-business-credentials business-license) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get verification-status credentials) "pending") ERR-INVALID-INPUT)

    (map-set business-credentials
      { business-license: business-license }
      (merge credentials {
        verification-status: "verified",
        last-verification-date: block-height
      })
    )

    (ok true)
  )
)

(define-public (apply-mobile-permit (business-license uint) (operator-name (string-ascii 100)) (vehicle-info (string-ascii 200)) (service-areas (list 10 (string-ascii 100))) (validity-period uint) (fee-amount uint))
  (let
    (
      (permit-id (var-get next-permit-id))
      (required-fee (var-get mobile-permit-fee))
      (expiry-date (+ block-height validity-period))
    )
    (asserts! (is-business-verified business-license) ERR-NOT-AUTHORIZED)
    (asserts! (>= fee-amount required-fee) ERR-INVALID-INPUT)
    (asserts! (> (len operator-name) u0) ERR-INVALID-INPUT)
    (asserts! (> validity-period u0) ERR-INVALID-INPUT)

    (try! (stx-transfer? fee-amount tx-sender CONTRACT-OWNER))

    (map-set mobile-permits
      { permit-id: permit-id }
      {
        business-license: business-license,
        operator-name: operator-name,
        vehicle-info: vehicle-info,
        service-areas: service-areas,
        issue-date: block-height,
        expiry-date: expiry-date,
        status: "active",
        fee-paid: fee-amount
      }
    )

    (var-set next-permit-id (+ permit-id u1))
    (ok permit-id)
  )
)

(define-public (apply-event-permit (business-license uint) (event-name (string-ascii 200)) (event-location (string-ascii 300)) (event-date uint) (duration-hours uint) (services-offered (list 5 (string-ascii 100))) (fee-amount uint))
  (let
    (
      (event-id (var-get next-event-id))
      (required-fee (var-get event-permit-fee))
    )
    (asserts! (is-business-verified business-license) ERR-NOT-AUTHORIZED)
    (asserts! (>= fee-amount required-fee) ERR-INVALID-INPUT)
    (asserts! (> (len event-name) u0) ERR-INVALID-INPUT)
    (asserts! (> event-date block-height) ERR-INVALID-INPUT)
    (asserts! (> duration-hours u0) ERR-INVALID-INPUT)

    (try! (stx-transfer? fee-amount tx-sender CONTRACT-OWNER))

    (map-set event-permits
      { event-id: event-id }
      {
        business-license: business-license,
        event-name: event-name,
        event-location: event-location,
        event-date: event-date,
        duration-hours: duration-hours,
        services-offered: services-offered,
        permit-status: "approved",
        fee-paid: fee-amount
      }
    )

    (var-set next-event-id (+ event-id u1))
    (ok event-id)
  )
)

(define-public (renew-mobile-permit (permit-id uint) (validity-period uint) (fee-amount uint))
  (let
    (
      (permit-data (unwrap! (get-mobile-permit permit-id) ERR-NOT-FOUND))
      (required-fee (var-get mobile-permit-fee))
      (new-expiry (+ block-height validity-period))
    )
    (asserts! (>= fee-amount required-fee) ERR-INVALID-INPUT)
    (asserts! (> validity-period u0) ERR-INVALID-INPUT)

    (try! (stx-transfer? fee-amount tx-sender CONTRACT-OWNER))

    (map-set mobile-permits
      { permit-id: permit-id }
      (merge permit-data {
        expiry-date: new-expiry,
        status: "active",
        fee-paid: (+ (get fee-paid permit-data) fee-amount)
      })
    )

    (ok true)
  )
)

(define-public (report-permit-violation (permit-id uint) (violation-type (string-ascii 50)) (description (string-ascii 500)) (location (string-ascii 200)) (fine-amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> (len violation-type) u0) ERR-INVALID-INPUT)
    (asserts! (> fine-amount u0) ERR-INVALID-INPUT)

    (map-set permit-violations
      { permit-id: permit-id, violation-date: block-height }
      {
        violation-type: violation-type,
        description: description,
        location: location,
        fine-amount: fine-amount,
        resolved: false
      }
    )

    (ok true)
  )
)

(define-public (suspend-permit (permit-id uint) (reason (string-ascii 200)))
  (let
    (
      (permit-data (unwrap! (get-mobile-permit permit-id) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> (len reason) u0) ERR-INVALID-INPUT)

    (map-set mobile-permits
      { permit-id: permit-id }
      (merge permit-data { status: "suspended" })
    )

    (ok true)
  )
)

(define-public (create-authorized-zone (zone-name (string-ascii 100)) (boundaries (string-ascii 500)) (restrictions (string-ascii 500)) (permit-required bool))
  (let
    (
      (zone-id (+ (var-get next-permit-id) block-height))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> (len zone-name) u0) ERR-INVALID-INPUT)

    (map-set authorized-zones
      { zone-id: zone-id }
      {
        zone-name: zone-name,
        boundaries: boundaries,
        restrictions: restrictions,
        permit-required: permit-required,
        active: true
      }
    )

    (ok zone-id)
  )
)

;; Admin functions
(define-public (set-mobile-permit-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> new-fee u0) ERR-INVALID-INPUT)
    (var-set mobile-permit-fee new-fee)
    (ok true)
  )
)

(define-public (set-event-permit-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> new-fee u0) ERR-INVALID-INPUT)
    (var-set event-permit-fee new-fee)
    (ok true)
  )
)

(define-public (revoke-business-verification (business-license uint) (reason (string-ascii 200)))
  (let
    (
      (credentials (unwrap! (get-business-credentials business-license) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> (len reason) u0) ERR-INVALID-INPUT)

    (map-set business-credentials
      { business-license: business-license }
      (merge credentials { verification-status: "revoked" })
    )

    (ok true)
  )
)
