(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-purchased (err u103))
(define-constant err-insufficient-payment (err u104))
(define-constant err-invalid-listing (err u105))

(define-data-var next-listing-id uint u1)
(define-data-var platform-fee uint u250)

(define-map data-listings
  uint
  {
    farmer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    price: uint,
    license-terms: (string-ascii 200),
    data-hash: (string-ascii 64),
    created-at: uint,
    active: bool
  }
)

(define-map data-purchases
  { listing-id: uint, buyer: principal }
  {
    purchased-at: uint,
    license-granted: bool
  }
)

(define-map farmer-earnings principal uint)

(define-public (list-data 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (price uint)
  (license-terms (string-ascii 200))
  (data-hash (string-ascii 64)))
  (let ((listing-id (var-get next-listing-id)))
    (asserts! (> price u0) err-invalid-listing)
    (map-set data-listings listing-id
      {
        farmer: tx-sender,
        title: title,
        description: description,
        price: price,
        license-terms: license-terms,
        data-hash: data-hash,
        created-at: stacks-block-height,
        active: true
      }
    )
    (var-set next-listing-id (+ listing-id u1))
    (ok listing-id)
  )
)

(define-public (purchase-data (listing-id uint))
  (let (
    (listing (unwrap! (map-get? data-listings listing-id) err-not-found))
    (purchase-key { listing-id: listing-id, buyer: tx-sender })
    (existing-purchase (map-get? data-purchases purchase-key))
    (price (get price listing))
    (farmer (get farmer listing))
    (platform-cut (/ (* price (var-get platform-fee)) u10000))
    (farmer-cut (- price platform-cut))
  )
    (asserts! (get active listing) err-not-found)
    (asserts! (is-none existing-purchase) err-already-purchased)
    
    (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
    
    (map-set data-purchases purchase-key
      {
        purchased-at: stacks-block-height,
        license-granted: true
      }
    )
    
    (map-set farmer-earnings farmer 
      (+ (default-to u0 (map-get? farmer-earnings farmer)) farmer-cut)
    )
    
    (ok true)
  )
)

(define-public (withdraw-earnings)
  (let ((earnings (default-to u0 (map-get? farmer-earnings tx-sender))))
    (asserts! (> earnings u0) err-not-found)
    (try! (as-contract (stx-transfer? earnings tx-sender tx-sender)))
    (map-delete farmer-earnings tx-sender)
    (ok earnings)
  )
)

(define-public (deactivate-listing (listing-id uint))
  (let ((listing (unwrap! (map-get? data-listings listing-id) err-not-found)))
    (asserts! (is-eq tx-sender (get farmer listing)) err-unauthorized)
    (map-set data-listings listing-id (merge listing { active: false }))
    (ok true)
  )
)

(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-listing)
    (var-set platform-fee new-fee)
    (ok true)
  )
)

(define-read-only (get-listing (listing-id uint))
  (map-get? data-listings listing-id)
)

(define-read-only (get-purchase (listing-id uint) (buyer principal))
  (map-get? data-purchases { listing-id: listing-id, buyer: buyer })
)

(define-read-only (get-farmer-earnings (farmer principal))
  (default-to u0 (map-get? farmer-earnings farmer))
)

(define-read-only (get-platform-fee)
  (var-get platform-fee)
)

(define-read-only (has-access (listing-id uint) (user principal))
  (let ((listing (map-get? data-listings listing-id)))
    (if (is-some listing)
      (or 
        (is-eq user (get farmer (unwrap-panic listing)))
        (is-some (map-get? data-purchases { listing-id: listing-id, buyer: user }))
      )
      false
    )
  )
)

(define-read-only (get-active-listings-count)
  (var-get next-listing-id)
)

(define-public (batch-purchase (listing-ids (list 10 uint)))
  (fold check-and-purchase listing-ids (ok (list)))
)

(define-private (check-and-purchase (listing-id uint) (prev-result (response (list 10 uint) uint)))
  (match prev-result
    success (match (purchase-data listing-id)
      purchase-ok (ok (unwrap-panic (as-max-len? (append success listing-id) u10)))
      purchase-err (err purchase-err)
    )
    error (err error)
  )
)

(define-public (emergency-withdraw)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (try! (as-contract (stx-transfer? (stx-get-balance tx-sender) tx-sender contract-owner)))
    (ok true)
  )
)
