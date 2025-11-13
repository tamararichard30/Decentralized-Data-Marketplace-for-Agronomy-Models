(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-purchased (err u103))
(define-constant err-insufficient-payment (err u104))
(define-constant err-invalid-listing (err u105))

(define-constant err-invalid-rating (err u106))
(define-constant err-not-purchased (err u107))
(define-constant err-already-rated (err u108))

(define-constant err-invalid-duration (err u109))
(define-constant err-subscription-expired (err u110))
(define-constant err-no-subscription-plan (err u111))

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


(define-map listing-ratings
  { listing-id: uint, buyer: principal }
  { rating: uint, reviewed-at: uint }
)

(define-map farmer-reputation
  principal
  { total-ratings: uint, sum-ratings: uint }
)

(define-public (rate-listing (listing-id uint) (rating uint))
  (let (
    (listing (unwrap! (map-get? data-listings listing-id) err-not-found))
    (purchase-key { listing-id: listing-id, buyer: tx-sender })
    (rating-key { listing-id: listing-id, buyer: tx-sender })
    (existing-rating (map-get? listing-ratings rating-key))
    (farmer (get farmer listing))
    (current-rep (default-to { total-ratings: u0, sum-ratings: u0 } 
                              (map-get? farmer-reputation farmer)))
  )
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    (asserts! (is-some (map-get? data-purchases purchase-key)) err-not-purchased)
    (asserts! (is-none existing-rating) err-already-rated)
    
    (map-set listing-ratings rating-key
      { rating: rating, reviewed-at: stacks-block-height }
    )
    
    (map-set farmer-reputation farmer
      {
        total-ratings: (+ (get total-ratings current-rep) u1),
        sum-ratings: (+ (get sum-ratings current-rep) rating)
      }
    )
    
    (ok true)
  )
)

(define-read-only (get-listing-rating (listing-id uint) (buyer principal))
  (map-get? listing-ratings { listing-id: listing-id, buyer: buyer })
)

(define-read-only (get-farmer-reputation (farmer principal))
  (map-get? farmer-reputation farmer)
)

(define-read-only (get-farmer-average-rating (farmer principal))
  (let ((rep (map-get? farmer-reputation farmer)))
    (match rep
      reputation 
        (if (> (get total-ratings reputation) u0)
          (some (/ (* (get sum-ratings reputation) u100) (get total-ratings reputation)))
          none
        )
      none
    )
  )
)

(define-map subscription-plans
  uint
  {
    monthly-price: uint,
    quarterly-price: uint,
    yearly-price: uint,
    plan-active: bool
  }
)

(define-map active-subscriptions
  { listing-id: uint, subscriber: principal }
  {
    expires-at: uint,
    subscription-type: (string-ascii 10),
    subscribed-at: uint
  }
)

(define-public (create-subscription-plan 
  (listing-id uint)
  (monthly-price uint)
  (quarterly-price uint)
  (yearly-price uint))
  (let ((listing (unwrap! (map-get? data-listings listing-id) err-not-found)))
    (asserts! (is-eq tx-sender (get farmer listing)) err-unauthorized)
    (asserts! (and (> monthly-price u0) (> quarterly-price u0) (> yearly-price u0)) err-invalid-listing)
    (map-set subscription-plans listing-id
      {
        monthly-price: monthly-price,
        quarterly-price: quarterly-price,
        yearly-price: yearly-price,
        plan-active: true
      }
    )
    (ok true)
  )
)

(define-public (subscribe-to-data (listing-id uint) (duration (string-ascii 10)))
  (let (
    (listing (unwrap! (map-get? data-listings listing-id) err-not-found))
    (plan (unwrap! (map-get? subscription-plans listing-id) err-no-subscription-plan))
    (sub-key { listing-id: listing-id, subscriber: tx-sender })
    (price (if (is-eq duration "monthly") (get monthly-price plan)
            (if (is-eq duration "quarterly") (get quarterly-price plan)
            (if (is-eq duration "yearly") (get yearly-price plan) u0))))
    (blocks (if (is-eq duration "monthly") u4320
            (if (is-eq duration "quarterly") u12960
            (if (is-eq duration "yearly") u52560 u0))))
    (platform-cut (/ (* price (var-get platform-fee)) u10000))
    (farmer-cut (- price platform-cut))
    (farmer (get farmer listing))
  )
    (asserts! (get plan-active plan) err-not-found)
    (asserts! (> price u0) err-invalid-duration)
    (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
    (map-set active-subscriptions sub-key
      {
        expires-at: (+ stacks-block-height blocks),
        subscription-type: duration,
        subscribed-at: stacks-block-height
      }
    )
    (map-set farmer-earnings farmer 
      (+ (default-to u0 (map-get? farmer-earnings farmer)) farmer-cut)
    )
    (ok true)
  )
)

(define-public (renew-subscription (listing-id uint))
  (let (
    (sub-key { listing-id: listing-id, subscriber: tx-sender })
    (subscription (unwrap! (map-get? active-subscriptions sub-key) err-not-found))
    (duration (get subscription-type subscription))
  )
    (subscribe-to-data listing-id duration)
  )
)

(define-read-only (get-subscription-plan (listing-id uint))
  (map-get? subscription-plans listing-id)
)

(define-read-only (get-subscription-status (listing-id uint) (subscriber principal))
  (map-get? active-subscriptions { listing-id: listing-id, subscriber: subscriber })
)

(define-read-only (has-active-subscription (listing-id uint) (subscriber principal))
  (let ((sub (map-get? active-subscriptions { listing-id: listing-id, subscriber: subscriber })))
    (match sub
      subscription (> (get expires-at subscription) stacks-block-height)
      false
    )
  )
)