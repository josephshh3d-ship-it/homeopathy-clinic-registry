;; title: homeopathy_clinic_registry
;; version: 1.0.0
;; summary: Smart contract for Homeopathy Clinic Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-NOT-VERIFIED u403)

(define-data-var next-clinic-id uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map clinics
  { clinic-id: uint }
  {
    name: (string-ascii 100),
    owner: principal,
    address: (string-ascii 150),
    phone: (string-ascii 20),
    is-verified: bool,
    created-at: uint,
    license-number: (string-ascii 50)
  }
)

(define-map clinic-practitioners
  { clinic-id: uint, practitioner: principal }
  {
    name: (string-ascii 100),
    registration-date: uint,
    credentials: (string-ascii 200)
  }
)

(define-map clinic-reviews
  { clinic-id: uint, reviewer: principal }
  {
    rating: uint,
    review-text: (string-ascii 500),
    review-date: uint
  }
)

(define-read-only (get-clinic (clinic-id uint))
  (map-get? clinics { clinic-id: clinic-id })
)

(define-read-only (get-practitioner-count (clinic-id uint))
  (let ((clinic (map-get? clinics { clinic-id: clinic-id })))
    (if (is-some clinic)
      (ok u1)
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-clinic-reviews (clinic-id uint))
  (let ((clinic (map-get? clinics { clinic-id: clinic-id })))
    (if (is-some clinic)
      (ok true)
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (register-clinic (name (string-ascii 100)) (address (string-ascii 150)) (phone (string-ascii 20)) (license-number (string-ascii 50)))
  (let ((clinic-id (var-get next-clinic-id)))
    (if (> (len name) u0)
      (begin
        (map-set clinics
          { clinic-id: clinic-id }
          {
            name: name,
            owner: tx-sender,
            address: address,
            phone: phone,
            is-verified: false,
            created-at: burn-block-height,
            license-number: license-number
          }
        )
        (var-set next-clinic-id (+ clinic-id u1))
        (ok clinic-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

(define-public (verify-clinic (clinic-id uint))
  (let ((clinic (map-get? clinics { clinic-id: clinic-id })))
    (if (is-none clinic)
      (err ERR-NOT-FOUND)
      (if (is-eq tx-sender (var-get contract-owner))
        (let ((clinic-data (unwrap-panic clinic)))
          (map-set clinics
            { clinic-id: clinic-id }
            (merge clinic-data { is-verified: true })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    )
  )
)

(define-public (add-practitioner (clinic-id uint) (practitioner principal) (name (string-ascii 100)) (credentials (string-ascii 200)))
  (let ((clinic (map-get? clinics { clinic-id: clinic-id })))
    (if (is-none clinic)
      (err ERR-NOT-FOUND)
      (if (is-eq tx-sender (get owner (unwrap-panic clinic)))
        (begin
          (map-set clinic-practitioners
            { clinic-id: clinic-id, practitioner: practitioner }
            {
              name: name,
              registration-date: burn-block-height,
              credentials: credentials
            }
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    )
  )
)

(define-public (submit-review (clinic-id uint) (rating uint) (review-text (string-ascii 500)))
  (let ((clinic (map-get? clinics { clinic-id: clinic-id })))
    (if (is-none clinic)
      (err ERR-NOT-FOUND)
      (if (and (>= rating u1) (<= rating u5))
        (begin
          (map-set clinic-reviews
            { clinic-id: clinic-id, reviewer: tx-sender }
            {
              rating: rating,
              review-text: review-text,
              review-date: burn-block-height
            }
          )
          (ok true)
        )
        (err ERR-INVALID-INPUT)
      )
    )
  )
)

(define-public (update-clinic-info (clinic-id uint) (new-address (string-ascii 150)) (new-phone (string-ascii 20)))
  (let ((clinic (map-get? clinics { clinic-id: clinic-id })))
    (if (is-none clinic)
      (err ERR-NOT-FOUND)
      (if (is-eq tx-sender (get owner (unwrap-panic clinic)))
        (begin
          (map-set clinics
            { clinic-id: clinic-id }
            (merge (unwrap-panic clinic) { address: new-address, phone: new-phone })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    )
  )
)
