;; Copyright Compliance Monitoring Contract
;; Ensures print shops don't reproduce copyrighted materials without permission

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INVALID-INPUT (err u201))
(define-constant ERR-NOT-FOUND (err u202))
(define-constant ERR-ALREADY-EXISTS (err u203))
(define-constant ERR-VIOLATION-LIMIT (err u204))

;; Data Variables
(define-data-var next-request-id uint u1)
(define-data-var next-violation-id uint u1)
(define-data-var max-violations-per-business uint u5)

;; Data Maps
(define-map reproduction-requests
  { request-id: uint }
  {
    business-license: uint,
    material-description: (string-ascii 500),
    copyright-holder: (string-ascii 100),
    permission-status: (string-ascii 20),
    request-date: uint,
    approval-date: (optional uint),
    approver: (optional principal)
  }
)

(define-map copyright-violations
  { violation-id: uint }
  {
    business-license: uint,
    violation-type: (string-ascii 50),
    material-description: (string-ascii 500),
    evidence: (string-ascii 1000),
    fine-amount: uint,
    report-date: uint,
    reporter: principal,
    resolved: bool
  }
)

(define-map business-violation-count
  { business-license: uint }
  { count: uint }
)

(define-map approved-materials
  { material-hash: (buff 32) }
  {
    description: (string-ascii 500),
    copyright-holder: (string-ascii 100),
    approval-date: uint,
    expiry-date: uint
  }
)

;; Read-only functions
(define-read-only (get-reproduction-request (request-id uint))
  (map-get? reproduction-requests { request-id: request-id })
)

(define-read-only (get-copyright-violation (violation-id uint))
  (map-get? copyright-violations { violation-id: violation-id })
)

(define-read-only (get-business-violation-count (business-license uint))
  (default-to u0 (get count (map-get? business-violation-count { business-license: business-license })))
)

(define-read-only (is-material-approved (material-hash (buff 32)))
  (match (map-get? approved-materials { material-hash: material-hash })
    material-data (> (get expiry-date material-data) block-height)
    false
  )
)

(define-read-only (get-next-request-id)
  (var-get next-request-id)
)

;; Public functions
(define-public (submit-reproduction-request (business-license uint) (material-description (string-ascii 500)) (copyright-holder (string-ascii 100)))
  (let
    (
      (request-id (var-get next-request-id))
    )
    (asserts! (> business-license u0) ERR-INVALID-INPUT)
    (asserts! (> (len material-description) u0) ERR-INVALID-INPUT)
    (asserts! (> (len copyright-holder) u0) ERR-INVALID-INPUT)

    (map-set reproduction-requests
      { request-id: request-id }
      {
        business-license: business-license,
        material-description: material-description,
        copyright-holder: copyright-holder,
        permission-status: "pending",
        request-date: block-height,
        approval-date: none,
        approver: none
      }
    )

    (var-set next-request-id (+ request-id u1))
    (ok request-id)
  )
)

(define-public (approve-reproduction-request (request-id uint) (material-hash (buff 32)) (expiry-blocks uint))
  (let
    (
      (request-data (unwrap! (get-reproduction-request request-id) ERR-NOT-FOUND))
      (expiry-date (+ block-height expiry-blocks))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get permission-status request-data) "pending") ERR-INVALID-INPUT)
    (asserts! (> expiry-blocks u0) ERR-INVALID-INPUT)

    (map-set reproduction-requests
      { request-id: request-id }
      (merge request-data {
        permission-status: "approved",
        approval-date: (some block-height),
        approver: (some tx-sender)
      })
    )

    (map-set approved-materials
      { material-hash: material-hash }
      {
        description: (get material-description request-data),
        copyright-holder: (get copyright-holder request-data),
        approval-date: block-height,
        expiry-date: expiry-date
      }
    )

    (ok true)
  )
)

(define-public (deny-reproduction-request (request-id uint) (reason (string-ascii 200)))
  (let
    (
      (request-data (unwrap! (get-reproduction-request request-id) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get permission-status request-data) "pending") ERR-INVALID-INPUT)
    (asserts! (> (len reason) u0) ERR-INVALID-INPUT)

    (map-set reproduction-requests
      { request-id: request-id }
      (merge request-data {
        permission-status: "denied",
        approval-date: (some block-height),
        approver: (some tx-sender)
      })
    )

    (ok true)
  )
)

(define-public (report-copyright-violation (business-license uint) (violation-type (string-ascii 50)) (material-description (string-ascii 500)) (evidence (string-ascii 1000)) (fine-amount uint))
  (let
    (
      (violation-id (var-get next-violation-id))
      (current-violations (get-business-violation-count business-license))
      (max-violations (var-get max-violations-per-business))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> business-license u0) ERR-INVALID-INPUT)
    (asserts! (> (len violation-type) u0) ERR-INVALID-INPUT)
    (asserts! (> fine-amount u0) ERR-INVALID-INPUT)
    (asserts! (< current-violations max-violations) ERR-VIOLATION-LIMIT)

    (map-set copyright-violations
      { violation-id: violation-id }
      {
        business-license: business-license,
        violation-type: violation-type,
        material-description: material-description,
        evidence: evidence,
        fine-amount: fine-amount,
        report-date: block-height,
        reporter: tx-sender,
        resolved: false
      }
    )

    (map-set business-violation-count
      { business-license: business-license }
      { count: (+ current-violations u1) }
    )

    (var-set next-violation-id (+ violation-id u1))
    (ok violation-id)
  )
)

(define-public (resolve-violation (violation-id uint) (resolution-notes (string-ascii 500)))
  (let
    (
      (violation-data (unwrap! (get-copyright-violation violation-id) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (not (get resolved violation-data)) ERR-INVALID-INPUT)
    (asserts! (> (len resolution-notes) u0) ERR-INVALID-INPUT)

    (map-set copyright-violations
      { violation-id: violation-id }
      (merge violation-data { resolved: true })
    )

    (ok true)
  )
)

(define-public (report-compliance-check (business-license uint) (check-notes (string-ascii 500)) (compliant bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> business-license u0) ERR-INVALID-INPUT)
    (asserts! (> (len check-notes) u0) ERR-INVALID-INPUT)

    ;; This function logs compliance checks but doesn't store them permanently
    ;; In a real implementation, you might want to store these in a separate map
    (ok compliant)
  )
)

;; Admin functions
(define-public (set-max-violations (new-max uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> new-max u0) ERR-INVALID-INPUT)
    (var-set max-violations-per-business new-max)
    (ok true)
  )
)

(define-public (revoke-material-approval (material-hash (buff 32)))
  (let
    (
      (material-data (unwrap! (map-get? approved-materials { material-hash: material-hash }) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set approved-materials
      { material-hash: material-hash }
      (merge material-data { expiry-date: block-height })
    )

    (ok true)
  )
)
