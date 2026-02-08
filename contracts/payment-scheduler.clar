;; Bill Payment Scheduler Smart Contract
;; A decentralized system for automating recurring bill payments

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-payment-not-due (err u104))
(define-constant err-schedule-paused (err u105))
(define-constant err-schedule-active (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-invalid-frequency (err u108))
(define-constant err-invalid-payee (err u109))
(define-constant err-schedule-ended (err u110))
(define-constant err-already-exists (err u111))

;; Frequency constants (in blocks, approximate)
(define-constant frequency-weekly u1008)      ;; ~7 days
(define-constant frequency-monthly u4320)     ;; ~30 days
(define-constant frequency-quarterly u12960)  ;; ~90 days
(define-constant frequency-yearly u52560)     ;; ~365 days

;; Data Variables
(define-data-var schedule-nonce uint u0)

;; Data Maps

;; Payment Schedule Structure
(define-map payment-schedules
  { owner: principal, schedule-id: uint }
  {
    payee: principal,
    amount: uint,
    frequency: uint,
    next-payment-block: uint,
    end-block: uint,
    total-payments: uint,
    last-payment-block: uint,
    is-active: bool,
    is-paused: bool,
    balance: uint
  }
)

;; Payee Registry
(define-map authorized-payees
  { owner: principal, payee: principal }
  { authorized: bool }
)

;; Schedule Balance Tracking
(define-map schedule-balances
  { owner: principal, schedule-id: uint }
  { balance: uint }
)

;; Payment History
(define-map payment-history
  { owner: principal, schedule-id: uint, payment-number: uint }
  {
    payee: principal,
    amount: uint,
    block-height: uint,
    timestamp: uint
  }
)

;; Private Functions

(define-private (is-valid-frequency (freq uint))
  (or
    (is-eq freq frequency-weekly)
    (or
      (is-eq freq frequency-monthly)
      (or
        (is-eq freq frequency-quarterly)
        (is-eq freq frequency-yearly)
      )
    )
  )
)

(define-private (calculate-next-payment-block (current-block uint) (freq uint))
  (+ current-block freq)
)

(define-private (is-payment-due (next-payment-block uint) (current-block uint))
  (>= current-block next-payment-block)
)

;; Public Functions

;; Add a trusted payee
(define-public (add-payee (payee principal))
  (begin
    (asserts! (not (is-eq tx-sender payee)) err-invalid-payee)
    (ok (map-set authorized-payees
      { owner: tx-sender, payee: payee }
      { authorized: true }
    ))
  )
)

;; Remove a payee
(define-public (remove-payee (payee principal))
  (ok (map-delete authorized-payees { owner: tx-sender, payee: payee }))
)

;; Create a new payment schedule
(define-public (create-payment-schedule
  (payee principal)
  (amount uint)
  (frequency uint)
  (duration-blocks uint)
  (initial-balance uint)
)
  (let
    (
      (schedule-id (var-get schedule-nonce))
      (start-block stacks-block-height)
      (next-payment (calculate-next-payment-block start-block frequency))
      (end-block (+ start-block duration-blocks))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-valid-frequency frequency) err-invalid-frequency)
    (asserts! (> initial-balance u0) err-insufficient-balance)
    (asserts! (>= initial-balance amount) err-insufficient-balance)
    (asserts!
      (is-some (map-get? authorized-payees { owner: tx-sender, payee: payee }))
      err-invalid-payee
    )
    
    ;; Transfer initial balance to contract
    (try! (stx-transfer? initial-balance tx-sender (as-contract tx-sender)))
    
    ;; Create schedule
    (map-set payment-schedules
      { owner: tx-sender, schedule-id: schedule-id }
      {
        payee: payee,
        amount: amount,
        frequency: frequency,
        next-payment-block: next-payment,
        end-block: end-block,
        total-payments: u0,
        last-payment-block: u0,
        is-active: true,
        is-paused: false,
        balance: initial-balance
      }
    )
    
    ;; Update nonce
    (var-set schedule-nonce (+ schedule-id u1))
    (ok schedule-id)
  )
)

;; Deposit additional funds to a schedule
(define-public (deposit-funds (schedule-id uint) (amount uint))
  (let
    (
      (schedule (unwrap! (map-get? payment-schedules { owner: tx-sender, schedule-id: schedule-id }) err-not-found))
      (current-balance (get balance schedule))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (get is-active schedule) err-schedule-ended)
    
    ;; Transfer funds to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update balance
    (ok (map-set payment-schedules
      { owner: tx-sender, schedule-id: schedule-id }
      (merge schedule { balance: (+ current-balance amount) })
    ))
  )
)

;; Execute a scheduled payment
(define-public (execute-payment (schedule-id uint))
  (let
    (
      (schedule (unwrap! (map-get? payment-schedules { owner: tx-sender, schedule-id: schedule-id }) err-not-found))
      (payment-amount (get amount schedule))
      (current-balance (get balance schedule))
      (next-payment (get next-payment-block schedule))
      (payment-count (get total-payments schedule))
    )
    (asserts! (get is-active schedule) err-schedule-ended)
    (asserts! (not (get is-paused schedule)) err-schedule-paused)
    (asserts! (is-payment-due next-payment stacks-block-height) err-payment-not-due)
    (asserts! (>= current-balance payment-amount) err-insufficient-balance)
    (asserts! (<= stacks-block-height (get end-block schedule)) err-schedule-ended)
    
    ;; Transfer payment to payee
    (try! (as-contract (stx-transfer? payment-amount tx-sender (get payee schedule))))
    
    ;; Record payment history
    (map-set payment-history
      { owner: tx-sender, schedule-id: schedule-id, payment-number: (+ payment-count u1) }
      {
        payee: (get payee schedule),
        amount: payment-amount,
        block-height: stacks-block-height,
        timestamp: stacks-block-height
      }
    )
    
    ;; Update schedule
    (ok (map-set payment-schedules
      { owner: tx-sender, schedule-id: schedule-id }
      (merge schedule {
        balance: (- current-balance payment-amount),
        total-payments: (+ payment-count u1),
        last-payment-block: stacks-block-height,
        next-payment-block: (calculate-next-payment-block stacks-block-height (get frequency schedule))
      })
    ))
  )
)

;; Pause a payment schedule
(define-public (pause-payment-schedule (schedule-id uint))
  (let
    (
      (schedule (unwrap! (map-get? payment-schedules { owner: tx-sender, schedule-id: schedule-id }) err-not-found))
    )
    (asserts! (get is-active schedule) err-schedule-ended)
    (asserts! (not (get is-paused schedule)) err-schedule-paused)
    
    (ok (map-set payment-schedules
      { owner: tx-sender, schedule-id: schedule-id }
      (merge schedule { is-paused: true })
    ))
  )
)

;; Resume a paused payment schedule
(define-public (resume-payment-schedule (schedule-id uint))
  (let
    (
      (schedule (unwrap! (map-get? payment-schedules { owner: tx-sender, schedule-id: schedule-id }) err-not-found))
    )
    (asserts! (get is-active schedule) err-schedule-ended)
    (asserts! (get is-paused schedule) err-schedule-active)
    
    (ok (map-set payment-schedules
      { owner: tx-sender, schedule-id: schedule-id }
      (merge schedule {
        is-paused: false,
        next-payment-block: (calculate-next-payment-block stacks-block-height (get frequency schedule))
      })
    ))
  )
)

;; Cancel a payment schedule and withdraw remaining balance
(define-public (cancel-payment-schedule (schedule-id uint))
  (let
    (
      (schedule (unwrap! (map-get? payment-schedules { owner: tx-sender, schedule-id: schedule-id }) err-not-found))
      (remaining-balance (get balance schedule))
    )
    (asserts! (get is-active schedule) err-schedule-ended)
    
    ;; Return remaining balance to owner
    (if (> remaining-balance u0)
      (try! (as-contract (stx-transfer? remaining-balance tx-sender tx-sender)))
      true
    )
    
    ;; Deactivate schedule
    (ok (map-set payment-schedules
      { owner: tx-sender, schedule-id: schedule-id }
      (merge schedule {
        is-active: false,
        balance: u0
      })
    ))
  )
)

;; Withdraw remaining funds from a schedule
(define-public (withdraw-funds (schedule-id uint) (amount uint))
  (let
    (
      (schedule (unwrap! (map-get? payment-schedules { owner: tx-sender, schedule-id: schedule-id }) err-not-found))
      (current-balance (get balance schedule))
    )
    (asserts! (get is-active schedule) err-schedule-ended)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= current-balance amount) err-insufficient-balance)
    
    ;; Transfer funds back to owner
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    
    ;; Update balance
    (ok (map-set payment-schedules
      { owner: tx-sender, schedule-id: schedule-id }
      (merge schedule { balance: (- current-balance amount) })
    ))
  )
)

;; Read-only Functions

;; Get payment schedule details
(define-read-only (get-payment-schedule (owner principal) (schedule-id uint))
  (map-get? payment-schedules { owner: owner, schedule-id: schedule-id })
)

;; Check if payee is authorized
(define-read-only (get-payee (owner principal) (payee principal))
  (map-get? authorized-payees { owner: owner, payee: payee })
)

;; Get schedule balance
(define-read-only (get-schedule-balance (owner principal) (schedule-id uint))
  (match (map-get? payment-schedules { owner: owner, schedule-id: schedule-id })
    schedule (ok (get balance schedule))
    err-not-found
  )
)

;; Get next payment block height
(define-read-only (get-next-payment-block (owner principal) (schedule-id uint))
  (match (map-get? payment-schedules { owner: owner, schedule-id: schedule-id })
    schedule (ok (get next-payment-block schedule))
    err-not-found
  )
)

;; Get total payments made
(define-read-only (get-total-payments (owner principal) (schedule-id uint))
  (match (map-get? payment-schedules { owner: owner, schedule-id: schedule-id })
    schedule (ok (get total-payments schedule))
    err-not-found
  )
)

;; Get payment history entry
(define-read-only (get-payment-history (owner principal) (schedule-id uint) (payment-number uint))
  (map-get? payment-history { owner: owner, schedule-id: schedule-id, payment-number: payment-number })
)

;; Check if schedule is active
(define-read-only (is-schedule-active (owner principal) (schedule-id uint))
  (match (map-get? payment-schedules { owner: owner, schedule-id: schedule-id })
    schedule (ok (get is-active schedule))
    err-not-found
  )
)

;; Check if schedule is paused
(define-read-only (is-schedule-paused (owner principal) (schedule-id uint))
  (match (map-get? payment-schedules { owner: owner, schedule-id: schedule-id })
    schedule (ok (get is-paused schedule))
    err-not-found
  )
)

;; Get current schedule nonce
(define-read-only (get-schedule-nonce)
  (ok (var-get schedule-nonce))
)

;; Check if payment is currently due
(define-read-only (check-payment-due (owner principal) (schedule-id uint))
  (match (map-get? payment-schedules { owner: owner, schedule-id: schedule-id })
    schedule (ok (is-payment-due (get next-payment-block schedule) stacks-block-height))
    err-not-found
  )
)

;; Get remaining payments possible with current balance
(define-read-only (get-remaining-payments-count (owner principal) (schedule-id uint))
  (match (map-get? payment-schedules { owner: owner, schedule-id: schedule-id })
    schedule
      (let
        (
          (balance (get balance schedule))
          (amount (get amount schedule))
        )
        (ok (/ balance amount))
      )
    err-not-found
  )
)

;; title: payment-scheduler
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

