;; title: cremation_services_registry
;; version: 1.0.0
;; summary: Smart contract for Cremation Services Registry

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u422)

(define-data-var service-counter uint u0)
(define-data-var total-cremations uint u0)

(define-map cremation-services
  { service-id: uint }
  {
    name: (string-ascii 100),
    owner: principal,
    address: (string-ascii 150),
    phone: (string-ascii 20),
    license-number: (string-ascii 50),
    is-active: bool,
    created-at: uint,
    updated-at: uint
  }
)

(define-map service-records
  { record-id: uint }
  {
    service-id: uint,
    deceased-name: (string-ascii 100),
    date-of-service: uint,
    status: (string-ascii 20),
    notes: (string-ascii 200),
    created-at: uint
  }
)

(define-map service-ratings
  { service-id: uint }
  {
    total-reviews: uint,
    average-rating: uint,
    last-updated: uint
  }
)

(define-public (register-service (name (string-ascii 100)) (address (string-ascii 150)) (phone (string-ascii 20)) (license-number (string-ascii 50)))
  (let ((new-id (+ (var-get service-counter) u1)))
    (if (> (len name) u0)
      (begin
        (map-set cremation-services
          { service-id: new-id }
          {
            name: name,
            owner: tx-sender,
            address: address,
            phone: phone,
            license-number: license-number,
            is-active: true,
            created-at: burn-block-height,
            updated-at: burn-block-height
          }
        )
        (var-set service-counter new-id)
        (ok new-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

(define-public (update-service-status (service-id uint) (is-active bool))
  (let ((service (map-get? cremation-services { service-id: service-id })))
    (if (is-some service)
      (if (is-eq tx-sender (get owner (unwrap! service (err ERR-NOT-FOUND))))
        (begin
          (map-set cremation-services
            { service-id: service-id }
            (merge (unwrap! service (err ERR-NOT-FOUND)) { is-active: is-active, updated-at: burn-block-height })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (record-cremation (service-id uint) (deceased-name (string-ascii 100)) (date-of-service uint))
  (let ((new-record-id (+ (var-get total-cremations) u1)))
    (if (is-some (map-get? cremation-services { service-id: service-id }))
      (begin
        (map-set service-records
          { record-id: new-record-id }
          {
            service-id: service-id,
            deceased-name: deceased-name,
            date-of-service: date-of-service,
            status: "pending",
            notes: "",
            created-at: burn-block-height
          }
        )
        (var-set total-cremations new-record-id)
        (ok new-record-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (submit-rating (service-id uint) (rating uint))
  (if (and (> rating u0) (<= rating u5))
    (let ((current-rating (map-get? service-ratings { service-id: service-id })))
      (if (is-some current-rating)
        (let ((data (unwrap! current-rating (err ERR-NOT-FOUND))))
          (map-set service-ratings
            { service-id: service-id }
            { total-reviews: (+ (get total-reviews data) u1), average-rating: rating, last-updated: burn-block-height }
          )
          (ok true)
        )
        (begin
          (map-set service-ratings
            { service-id: service-id }
            { total-reviews: u1, average-rating: rating, last-updated: burn-block-height }
          )
          (ok true)
        )
      )
    )
    (err ERR-INVALID-INPUT)
  )
)

(define-read-only (get-service (service-id uint))
  (map-get? cremation-services { service-id: service-id })
)

(define-read-only (get-service-rating (service-id uint))
  (map-get? service-ratings { service-id: service-id })
)

(define-read-only (get-total-services)
  (ok (var-get service-counter))
)
