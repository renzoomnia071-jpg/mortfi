;; MortFi - Tokenized Mortgage Market Contract
;; Peer-to-peer real estate financing platform

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-invalid-rate (err u104))
(define-constant err-invalid-duration (err u105))
(define-constant err-not-authorized (err u106))
(define-constant err-already-funded (err u107))
(define-constant err-insufficient-funding (err u108))
(define-constant err-mortgage-active (err u109))
(define-constant err-mortgage-inactive (err u110))
(define-constant err-payment-failed (err u111))
(define-constant err-already-completed (err u112))
(define-constant err-not-defaulted (err u113))
(define-constant err-invalid-property (err u114))
(define-constant err-ltv-exceeded (err u115))
(define-constant err-no-position (err u116))
(define-constant err-nothing-to-withdraw (err u117))

;; Mortgage limits
(define-constant min-mortgage-amount u10000000000) ;; 10,000 STX (in microSTX)
(define-constant max-ltv-ratio u80) ;; 80% loan-to-value
(define-constant min-interest-rate u300) ;; 3% (in basis points)
(define-constant max-interest-rate u1500) ;; 15% (in basis points)
(define-constant min-duration u12) ;; 12 months
(define-constant max-duration u360) ;; 360 months (30 years)
(define-constant grace-period u2592000) ;; 30 days in seconds
(define-constant default-threshold u3) ;; 3 missed payments

;; Data Variables
(define-data-var mortgage-nonce uint u0)
(define-data-var payment-nonce uint u0)

;; Mortgage status
(define-constant status-pending u0)
(define-constant status-funded u1)
(define-constant status-active u2)
(define-constant status-completed u3)
(define-constant status-defaulted u4)

;; Data Maps
(define-map mortgages
  uint
  {
    borrower: principal,
    property-address: (string-ascii 256),
    property-value: uint,
    loan-amount: uint,
    interest-rate: uint,
    duration-months: uint,
    monthly-payment: uint,
    total-funded: uint,
    payments-made: uint,
    missed-payments: uint,
    total-paid: uint,
    status: uint,
    created-at: uint,
    funded-at: uint,
    last-payment-at: uint
  }
)

(define-map lender-positions
  { mortgage-id: uint, lender: principal }
  {
    amount-funded: uint,
    interest-earned: uint,
    withdrawn: bool
  }
)

(define-map payment-history
  uint
  {
    mortgage-id: uint,
    payment-number: uint,
    amount: uint,
    principal-component: uint,
    interest-component: uint,
    paid-by: principal,
    paid-at: uint
  }
)

(define-map mortgage-lenders
  { mortgage-id: uint, lender: principal }
  bool
)

;; Private Functions

(define-private (calculate-monthly-payment-internal (loan-amount uint) (annual-rate uint) (months uint))
  (let
    (
      (monthly-rate (/ (* annual-rate u100) u12))
      (rate-decimal (/ monthly-rate u10000))
    )
    (if (is-eq monthly-rate u0)
      (/ loan-amount months)
      (let
        (
          (numerator (* loan-amount monthly-rate))
          (power-calc (+ u10000 monthly-rate))
          (denominator (- u10000 (/ u10000 power-calc)))
        )
        (/ (* numerator u10000) (if (> denominator u0) denominator u1))
      )
    )
  )
)

(define-private (validate-mortgage-params (loan-amount uint) (property-value uint) (interest-rate uint) (duration uint))
  (and
    (>= loan-amount min-mortgage-amount)
    (>= property-value loan-amount)
    (<= (* loan-amount u100) (* property-value max-ltv-ratio))
    (>= interest-rate min-interest-rate)
    (<= interest-rate max-interest-rate)
    (>= duration min-duration)
    (<= duration max-duration)
  )
)

(define-private (distribute-payment-to-lenders (mortgage-id uint) (payment-amount uint))
  (ok true)
)

;; Public Functions

(define-public (create-mortgage-request 
    (property-address (string-ascii 256))
    (property-value uint)
    (loan-amount uint)
    (interest-rate uint)
    (duration-months uint)
  )
  (let
    (
      (mortgage-id (+ (var-get mortgage-nonce) u1))
      (monthly-payment (calculate-monthly-payment-internal loan-amount interest-rate duration-months))
    )
    (asserts! (validate-mortgage-params loan-amount property-value interest-rate duration-months) err-invalid-amount)
    (asserts! (> (len property-address) u0) err-invalid-property)
    
    (map-set mortgages mortgage-id {
      borrower: tx-sender,
      property-address: property-address,
      property-value: property-value,
      loan-amount: loan-amount,
      interest-rate: interest-rate,
      duration-months: duration-months,
      monthly-payment: monthly-payment,
      total-funded: u0,
      payments-made: u0,
      missed-payments: u0,
      total-paid: u0,
      status: status-pending,
      created-at: stacks-block-height,
      funded-at: u0,
      last-payment-at: u0
    })
    
    (var-set mortgage-nonce mortgage-id)
    (ok mortgage-id)
  )
)

(define-public (fund-mortgage (mortgage-id uint) (amount uint))
  (let
    (
      (mortgage (unwrap! (map-get? mortgages mortgage-id) err-not-found))
      (current-funded (get total-funded mortgage))
      (loan-amount (get loan-amount mortgage))
      (remaining (- loan-amount current-funded))
    )
    (asserts! (is-eq (get status mortgage) status-pending) err-already-funded)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount remaining) err-invalid-amount)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set lender-positions 
      { mortgage-id: mortgage-id, lender: tx-sender }
      {
        amount-funded: (+ amount (default-to u0 (get amount-funded (map-get? lender-positions { mortgage-id: mortgage-id, lender: tx-sender })))),
        interest-earned: u0,
        withdrawn: false
      }
    )
    
    (map-set mortgage-lenders { mortgage-id: mortgage-id, lender: tx-sender } true)
    
    (let
      (
        (new-funded (+ current-funded amount))
      )
      (map-set mortgages mortgage-id (merge mortgage {
        total-funded: new-funded,
        status: (if (is-eq new-funded loan-amount) status-active status-pending),
        funded-at: (if (is-eq new-funded loan-amount) stacks-block-height (get funded-at mortgage))
      }))
    )
    
    (ok true)
  )
)

(define-public (make-payment (mortgage-id uint))
  (let
    (
      (mortgage (unwrap! (map-get? mortgages mortgage-id) err-not-found))
      (payment-amount (get monthly-payment mortgage))
      (payments-made (get payments-made mortgage))
      (payment-id (+ (var-get payment-nonce) u1))
    )
    (asserts! (is-eq (get borrower mortgage) tx-sender) err-not-authorized)
    (asserts! (is-eq (get status mortgage) status-active) err-mortgage-inactive)
    (asserts! (< payments-made (get duration-months mortgage)) err-already-completed)
    
    (try! (stx-transfer? payment-amount tx-sender (as-contract tx-sender)))
    
    (let
      (
        (new-payments-made (+ payments-made u1))
        (new-total-paid (+ (get total-paid mortgage) payment-amount))
        (interest-component (/ (* (- (get loan-amount mortgage) (get total-paid mortgage)) (get interest-rate mortgage)) (* u12 u10000)))
        (principal-component (- payment-amount interest-component))
      )
      (map-set payment-history payment-id {
        mortgage-id: mortgage-id,
        payment-number: new-payments-made,
        amount: payment-amount,
        principal-component: principal-component,
        interest-component: interest-component,
        paid-by: tx-sender,
        paid-at: stacks-block-height
      })
      
      (map-set mortgages mortgage-id (merge mortgage {
        payments-made: new-payments-made,
        total-paid: new-total-paid,
        missed-payments: u0,
        last-payment-at: stacks-block-height,
        status: (if (is-eq new-payments-made (get duration-months mortgage)) status-completed status-active)
      }))
      
      (var-set payment-nonce payment-id)
      (ok true)
    )
  )
)

(define-public (withdraw-returns (mortgage-id uint))
  (let
    (
      (mortgage (unwrap! (map-get? mortgages mortgage-id) err-not-found))
      (position (unwrap! (map-get? lender-positions { mortgage-id: mortgage-id, lender: tx-sender }) err-no-position))
    )
    (asserts! (is-eq (get status mortgage) status-completed) err-mortgage-active)
    (asserts! (not (get withdrawn position)) err-nothing-to-withdraw)
    
    (let
      (
        (amount-funded (get amount-funded position))
        (loan-amount (get loan-amount mortgage))
        (total-paid (get total-paid mortgage))
        (lender-share (/ (* total-paid amount-funded) loan-amount))
      )
      (try! (as-contract (stx-transfer? lender-share tx-sender tx-sender)))
      
      (map-set lender-positions 
        { mortgage-id: mortgage-id, lender: tx-sender }
        (merge position {
          interest-earned: (- lender-share amount-funded),
          withdrawn: true
        })
      )
      
      (ok lender-share)
    )
  )
)

(define-public (report-missed-payment (mortgage-id uint))
  (let
    (
      (mortgage (unwrap! (map-get? mortgages mortgage-id) err-not-found))
      (last-payment (get last-payment-at mortgage))
      (time-elapsed (- stacks-block-height last-payment))
    )
    (asserts! (is-eq (get status mortgage) status-active) err-mortgage-inactive)
    (asserts! (> time-elapsed grace-period) err-payment-failed)
    
    (let
      (
        (new-missed (+ (get missed-payments mortgage) u1))
      )
      (map-set mortgages mortgage-id (merge mortgage {
        missed-payments: new-missed,
        status: (if (>= new-missed default-threshold) status-defaulted status-active)
      }))
      
      (ok true)
    )
  )
)

(define-public (claim-collateral (mortgage-id uint))
  (let
    (
      (mortgage (unwrap! (map-get? mortgages mortgage-id) err-not-found))
      (position (unwrap! (map-get? lender-positions { mortgage-id: mortgage-id, lender: tx-sender }) err-no-position))
    )
    (asserts! (is-eq (get status mortgage) status-defaulted) err-not-defaulted)
    (asserts! (not (get withdrawn position)) err-nothing-to-withdraw)
    
    (let
      (
        (amount-funded (get amount-funded position))
        (loan-amount (get loan-amount mortgage))
        (property-value (get property-value mortgage))
        (collateral-share (/ (* property-value amount-funded) loan-amount))
      )
      (map-set lender-positions
        { mortgage-id: mortgage-id, lender: tx-sender }
        (merge position { withdrawn: true })
      )
      
      (ok collateral-share)
    )
  )
)

(define-public (close-mortgage-early (mortgage-id uint))
  (let
    (
      (mortgage (unwrap! (map-get? mortgages mortgage-id) err-not-found))
      (remaining-principal (- (get loan-amount mortgage) (get total-paid mortgage)))
    )
    (asserts! (is-eq (get borrower mortgage) tx-sender) err-not-authorized)
    (asserts! (is-eq (get status mortgage) status-active) err-mortgage-inactive)
    
    (try! (stx-transfer? remaining-principal tx-sender (as-contract tx-sender)))
    
    (map-set mortgages mortgage-id (merge mortgage {
      total-paid: (get loan-amount mortgage),
      status: status-completed
    }))
    
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-mortgage-details (mortgage-id uint))
  (ok (unwrap! (map-get? mortgages mortgage-id) err-not-found))
)

(define-read-only (get-lender-position (mortgage-id uint) (lender principal))
  (ok (unwrap! (map-get? lender-positions { mortgage-id: mortgage-id, lender: lender }) err-no-position))
)

(define-read-only (get-payment-details (payment-id uint))
  (ok (unwrap! (map-get? payment-history payment-id) err-not-found))
)

(define-read-only (calculate-monthly-payment (loan-amount uint) (annual-rate uint) (months uint))
  (ok (calculate-monthly-payment-internal loan-amount annual-rate months))
)

(define-read-only (get-mortgage-count)
  (ok (var-get mortgage-nonce))
)

(define-read-only (get-payment-count)
  (ok (var-get payment-nonce))
)

(define-read-only (is-lender (mortgage-id uint) (lender principal))
  (ok (default-to false (map-get? mortgage-lenders { mortgage-id: mortgage-id, lender: lender })))
)

;; title: mortgage-market
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

