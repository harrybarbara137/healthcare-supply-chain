(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-INVALID (err u400))

(define-data-var order-counter uint u0)
(define-data-var supplier-counter uint u0)

(define-map purchase-orders
  { order-id: uint }
  { supplier: principal, item-description: (string-ascii 128), quantity: uint, unit-price: uint, total-cost: uint, status: (string-ascii 20) }
)

(define-map suppliers
  { supplier-id: uint }
  { principal-addr: principal, vendor-name: (string-ascii 64), rating: uint, orders-fulfilled: uint, active: bool }
)

(define-map supplier-contracts
  { contract-id: uint }
  { supplier: principal, contract-value: uint, negotiated-discount: uint, payment-terms-days: uint }
)

(define-map cost-savings
  { month: uint }
  { total-savings: uint, orders-processed: uint, avg-discount: uint }
)

(define-public (create-purchase-order (supplier principal) (item-description (string-ascii 128)) (quantity uint) (unit-price uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (> quantity u0) ERR-INVALID)
    (let ((order-id (var-get order-counter)))
      (let ((total-cost (* quantity unit-price)))
        (begin
          (map-set purchase-orders
            { order-id: order-id }
            { supplier: supplier, item-description: item-description, quantity: quantity, unit-price: unit-price, total-cost: total-cost, status: "pending" }
          )
          (var-set order-counter (+ order-id u1))
          (ok order-id)
        )
      )
    )
  )
)

(define-public (enroll-supplier (principal-addr principal) (vendor-name (string-ascii 64)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (let ((supplier-id (var-get supplier-counter)))
      (begin
        (map-set suppliers
          { supplier-id: supplier-id }
          { principal-addr: principal-addr, vendor-name: vendor-name, rating: u100, orders-fulfilled: u0, active: true }
        )
        (var-set supplier-counter (+ supplier-id u1))
        (ok supplier-id)
      )
    )
  )
)

(define-public (negotiate-contract (supplier principal) (contract-value uint) (discount-percentage uint) (payment-terms-days uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (let ((contract-id (var-get order-counter)))
      (begin
        (map-set supplier-contracts
          { contract-id: contract-id }
          { supplier: supplier, contract-value: contract-value, negotiated-discount: discount-percentage, payment-terms-days: payment-terms-days }
        )
        (var-set order-counter (+ contract-id u1))
        (ok contract-id)
      )
    )
  )
)

(define-public (update-order-status (order-id uint) (new-status (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (let ((order (unwrap! (map-get? purchase-orders { order-id: order-id }) ERR-NOT-FOUND)))
      (begin
        (map-set purchase-orders
          { order-id: order-id }
          { supplier: (get supplier order), item-description: (get item-description order), quantity: (get quantity order), unit-price: (get unit-price order), total-cost: (get total-cost order), status: new-status }
        )
        (ok true)
      )
    )
  )
)

(define-read-only (get-purchase-order (order-id uint))
  (map-get? purchase-orders { order-id: order-id })
)

(define-read-only (get-supplier (supplier-id uint))
  (map-get? suppliers { supplier-id: supplier-id })
)

(define-read-only (get-contract (contract-id uint))
  (map-get? supplier-contracts { contract-id: contract-id })
)

