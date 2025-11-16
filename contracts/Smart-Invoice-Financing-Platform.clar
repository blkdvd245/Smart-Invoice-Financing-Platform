(define-constant contract-owner tx-sender)

(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-already-funded (err u105))
(define-constant err-not-funded (err u106))
(define-constant err-already-repaid (err u107))
(define-constant err-not-due (err u108))
(define-constant err-insufficient-funds (err u109))
(define-constant err-invalid-status (err u110))
(define-constant err-past-due (err u111))
(define-constant err-invalid-score (err u112))

(define-constant invoice-status-pending u0)
(define-constant invoice-status-funded u1)
(define-constant invoice-status-repaid u2)
(define-constant invoice-status-defaulted u3)

(define-data-var invoice-nonce uint u0)
(define-data-var platform-fee-percentage uint u250)

(define-map invoices
  uint
  {
    issuer: principal,
    debtor: principal,
    amount: uint,
    funded-amount: uint,
    due-block: uint,
    created-block: uint,
    status: uint,
    interest-rate: uint
  }
)

(define-map invoice-investors
  { invoice-id: uint, investor: principal }
  { investment-amount: uint, claimed: bool }
)

(define-map investor-portfolio
  principal
  { total-invested: uint, total-returned: uint, active-investments: uint }
)

(define-map issuer-stats
  principal
  { total-issued: uint, total-repaid: uint, default-count: uint }
)

(define-read-only (get-invoice (invoice-id uint))
  (map-get? invoices invoice-id)
)

(define-read-only (get-investor-position (invoice-id uint) (investor principal))
  (map-get? invoice-investors { invoice-id: invoice-id, investor: investor })
)

(define-read-only (get-investor-portfolio (investor principal))
  (default-to 
    { total-invested: u0, total-returned: u0, active-investments: u0 }
    (map-get? investor-portfolio investor)
  )
)

(define-read-only (get-issuer-stats (issuer principal))
  (default-to
    { total-issued: u0, total-repaid: u0, default-count: u0 }
    (map-get? issuer-stats issuer)
  )
)

(define-read-only (get-current-nonce)
  (var-get invoice-nonce)
)

(define-read-only (get-platform-fee-percentage)
  (var-get platform-fee-percentage)
)

(define-read-only (calculate-credit-score (issuer principal))
  (let
    (
      (stats (get-issuer-stats issuer))
      (total-completed (+ (get total-repaid stats) (get default-count stats)))
    )
    (if (is-eq total-completed u0)
      u500
      (let
        (
          (repayment-ratio (/ (* (get total-repaid stats) u1000) total-completed))
          (default-penalty (/ (* (get default-count stats) u300) total-completed))
        )
        (if (>= repayment-ratio default-penalty)
          (- repayment-ratio default-penalty)
          u0
        )
      )
    )
  )
)

(define-read-only (get-issuer-credit-rating (issuer principal))
  (ok (calculate-credit-score issuer))
)

(define-read-only (calculate-return-amount (invoice-id uint))
  (match (get-invoice invoice-id)
    invoice
    (let
      (
        (principal-amount (get amount invoice))
        (interest (/ (* principal-amount (get interest-rate invoice)) u10000))
      )
      (ok (+ principal-amount interest))
    )
    err-not-found
  )
)

(define-read-only (is-invoice-overdue (invoice-id uint))
  (match (get-invoice invoice-id)
    invoice
    (ok (and 
      (> stacks-block-height (get due-block invoice))
      (is-eq (get status invoice) invoice-status-funded)
    ))
    err-not-found
  )
)

(define-public (create-invoice (debtor principal) (amount uint) (due-block uint) (interest-rate uint))
  (let
    (
      (invoice-id (var-get invoice-nonce))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> due-block stacks-block-height) err-invalid-amount)
    (asserts! (<= interest-rate u5000) err-invalid-amount)
    
    (map-set invoices invoice-id
      {
        issuer: tx-sender,
        debtor: debtor,
        amount: amount,
        funded-amount: u0,
        due-block: due-block,
        created-block: stacks-block-height,
        status: invoice-status-pending,
        interest-rate: interest-rate
      }
    )
    
    (let
      (
        (stats (get-issuer-stats tx-sender))
      )
      (map-set issuer-stats tx-sender
        (merge stats { total-issued: (+ (get total-issued stats) u1) })
      )
    )
    
    (var-set invoice-nonce (+ invoice-id u1))
    (ok invoice-id)
  )
)

(define-public (fund-invoice (invoice-id uint) (investment-amount uint))
  (let
    (
      (invoice (unwrap! (get-invoice invoice-id) err-not-found))
      (remaining-amount (- (get amount invoice) (get funded-amount invoice)))
    )
    (asserts! (is-eq (get status invoice) invoice-status-pending) err-invalid-status)
    (asserts! (> investment-amount u0) err-invalid-amount)
    (asserts! (<= investment-amount remaining-amount) err-invalid-amount)
    (asserts! (<= stacks-block-height (get due-block invoice)) err-past-due)
    
    (try! (stx-transfer? investment-amount tx-sender (get issuer invoice)))
    
    (map-set invoice-investors
      { invoice-id: invoice-id, investor: tx-sender }
      { investment-amount: investment-amount, claimed: false }
    )
    
    (let
      (
        (new-funded-amount (+ (get funded-amount invoice) investment-amount))
        (portfolio (get-investor-portfolio tx-sender))
      )
      (map-set invoices invoice-id
        (merge invoice { 
          funded-amount: new-funded-amount,
          status: (if (is-eq new-funded-amount (get amount invoice)) invoice-status-funded invoice-status-pending)
        })
      )
      
      (map-set investor-portfolio tx-sender
        {
          total-invested: (+ (get total-invested portfolio) investment-amount),
          total-returned: (get total-returned portfolio),
          active-investments: (+ (get active-investments portfolio) u1)
        }
      )
    )
    (ok true)
  )
)

(define-public (repay-invoice (invoice-id uint))
  (let
    (
      (invoice (unwrap! (get-invoice invoice-id) err-not-found))
      (return-amount (unwrap! (calculate-return-amount invoice-id) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get debtor invoice)) (is-eq tx-sender (get issuer invoice))) err-unauthorized)
    (asserts! (is-eq (get status invoice) invoice-status-funded) err-not-funded)
    
    (map-set invoices invoice-id
      (merge invoice { status: invoice-status-repaid })
    )
    
    (let
      (
        (stats (get-issuer-stats (get issuer invoice)))
      )
      (map-set issuer-stats (get issuer invoice)
        (merge stats { total-repaid: (+ (get total-repaid stats) u1) })
      )
    )
    
    (ok return-amount)
  )
)

(define-public (claim-return (invoice-id uint))
  (let
    (
      (invoice (unwrap! (get-invoice invoice-id) err-not-found))
      (position (unwrap! (get-investor-position invoice-id tx-sender) err-not-found))
      (return-amount (unwrap! (calculate-return-amount invoice-id) err-not-found))
    )
    (asserts! (is-eq (get status invoice) invoice-status-repaid) err-invalid-status)
    (asserts! (not (get claimed position)) err-already-repaid)
    
    (let
      (
        (investor-share (/ (* return-amount (get investment-amount position)) (get amount invoice)))
        (portfolio (get-investor-portfolio tx-sender))
      )
      (try! (stx-transfer? investor-share (get debtor invoice) tx-sender))
      
      (map-set invoice-investors
        { invoice-id: invoice-id, investor: tx-sender }
        (merge position { claimed: true })
      )
      
      (map-set investor-portfolio tx-sender
        {
          total-invested: (get total-invested portfolio),
          total-returned: (+ (get total-returned portfolio) investor-share),
          active-investments: (- (get active-investments portfolio) u1)
        }
      )
      
      (ok investor-share)
    )
  )
)

(define-public (mark-as-defaulted (invoice-id uint))
  (let
    (
      (invoice (unwrap! (get-invoice invoice-id) err-not-found))
    )
    (asserts! (unwrap! (is-invoice-overdue invoice-id) err-not-due) err-not-due)
    (asserts! (is-eq (get status invoice) invoice-status-funded) err-invalid-status)
    
    (map-set invoices invoice-id
      (merge invoice { status: invoice-status-defaulted })
    )
    
    (let
      (
        (stats (get-issuer-stats (get issuer invoice)))
      )
      (map-set issuer-stats (get issuer invoice)
        (merge stats { default-count: (+ (get default-count stats) u1) })
      )
    )
    
    (ok true)
  )
)

(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-amount)
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)
