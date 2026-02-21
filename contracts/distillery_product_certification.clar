;; title: distillery_product_certification
;; version: 1.0.0
;; summary: Smart contract for Distillery Product Certification

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-CERTIFIED u402)
(define-constant ERR-INVALID-PROOF u403)

(define-data-var total-certifications uint u0)
(define-data-var certification-counter uint u0)

(define-map products
  { product-id: uint }
  {
    name: (string-ascii 100),
    distillery: principal,
    batch-number: (string-ascii 50),
    alcohol-content: uint,
    created-at: uint,
    certified: bool
  }
)

(define-map certifications
  { cert-id: uint }
  {
    product-id: uint,
    certifier: principal,
    proof-hash: (string-ascii 128),
    certified-at: uint,
    expires-at: uint,
    status: (string-ascii 20)
  }
)

(define-map distillery-products
  { distillery: principal }
  { product-ids: (list 100 uint) }
)

(define-public (register-product
  (product-id uint)
  (name (string-ascii 100))
  (batch-number (string-ascii 50))
  (alcohol-content uint)
)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) (err ERR-UNAUTHORIZED))
    (asserts! (is-none (map-get? products { product-id: product-id })) (err ERR-ALREADY-CERTIFIED))
    (map-set products
      { product-id: product-id }
      {
        name: name,
        distillery: tx-sender,
        batch-number: batch-number,
        alcohol-content: alcohol-content,
        created-at: burn-block-height,
        certified: false
      }
    )
    (ok product-id)
  )
)

(define-public (certify-product
  (product-id uint)
  (cert-id uint)
  (proof-hash (string-ascii 128))
  (validity-days uint)
)
  (let (
    (product (map-get? products { product-id: product-id }))
  )
    (asserts! (is-some product) (err ERR-NOT-FOUND))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) (err ERR-UNAUTHORIZED))
    (map-set certifications
      { cert-id: cert-id }
      {
        product-id: product-id,
        certifier: tx-sender,
        proof-hash: proof-hash,
        certified-at: burn-block-height,
        expires-at: (+ burn-block-height (* validity-days u144)),
        status: "active"
      }
    )
    (map-set products
      { product-id: product-id }
      (merge (unwrap-panic product) { certified: true })
    )
    (var-set total-certifications (+ (var-get total-certifications) u1))
    (var-set certification-counter (+ (var-get certification-counter) u1))
    (ok cert-id)
  )
)

(define-public (revoke-certification (cert-id uint))
  (let (
    (cert (map-get? certifications { cert-id: cert-id }))
  )
    (asserts! (is-some cert) (err ERR-NOT-FOUND))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) (err ERR-UNAUTHORIZED))
    (map-set certifications
      { cert-id: cert-id }
      (merge (unwrap-panic cert) { status: "revoked" })
    )
    (ok true)
  )
)

(define-read-only (get-product (product-id uint))
  (map-get? products { product-id: product-id })
)

(define-read-only (get-certification (cert-id uint))
  (map-get? certifications { cert-id: cert-id })
)

(define-read-only (is-certified (product-id uint))
  (match (map-get? products { product-id: product-id })
    product (ok (get certified product))
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (get-total-certifications)
  (ok (var-get total-certifications))
)
