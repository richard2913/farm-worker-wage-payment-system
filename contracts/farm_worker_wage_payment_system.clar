;; title: farm_worker_wage_payment_system
;; version: 1.0.0
;; summary: Smart contract for Farm Worker Wage Payment System

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INSUFFICIENT-BALANCE u400)
(define-constant ERR-INVALID-AMOUNT u402)
(define-constant ERR-ALREADY-PAID u403)

(define-map workers {worker-id: uint} {name: (string-ascii 100), hourly-rate: uint, farm-owner: principal, active: bool})
(define-map wage-records {worker-id: uint, payment-period: uint} {hours-worked: uint, total-wage: uint, paid: bool, paid-at: uint})
(define-map farm-owner-balance {owner: principal} {balance: uint})

(define-data-var contract-owner principal tx-sender)

(define-public (register-worker (worker-id uint) (name (string-ascii 100)) (hourly-rate uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (asserts! (> hourly-rate u0) (err ERR-INVALID-AMOUNT))
    (map-set workers {worker-id: worker-id} {name: name, hourly-rate: hourly-rate, farm-owner: tx-sender, active: true})
    (ok true)))

(define-public (record-work (worker-id uint) (hours-worked uint) (payment-period uint))
  (let ((worker (map-get? workers {worker-id: worker-id})))
    (asserts! (is-some worker) (err ERR-NOT-FOUND))
    (asserts! (> hours-worked u0) (err ERR-INVALID-AMOUNT))
    (let ((hourly-rate (get hourly-rate (unwrap! worker (err ERR-NOT-FOUND)))))
      (let ((calculated-wage (* hours-worked hourly-rate)))
        (map-set wage-records {worker-id: worker-id, payment-period: payment-period} {hours-worked: hours-worked, total-wage: calculated-wage, paid: false, paid-at: u0})
        (ok calculated-wage)))))

(define-public (pay-worker (worker-id uint) (payment-period uint))
  (let ((record (map-get? wage-records {worker-id: worker-id, payment-period: payment-period})))
    (asserts! (is-some record) (err ERR-NOT-FOUND))
    (let ((wage-data (unwrap! record (err ERR-NOT-FOUND))))
      (asserts! (not (get paid wage-data)) (err ERR-ALREADY-PAID))
      (map-set wage-records {worker-id: worker-id, payment-period: payment-period} {hours-worked: (get hours-worked wage-data), total-wage: (get total-wage wage-data), paid: true, paid-at: burn-block-height})
      (ok true))))

(define-public (deposit-farm-funds (amount uint))
  (begin
    (asserts! (> amount u0) (err ERR-INVALID-AMOUNT))
    (let ((current-balance (default-to u0 (get balance (map-get? farm-owner-balance {owner: tx-sender})))))
      (map-set farm-owner-balance {owner: tx-sender} {balance: (+ current-balance amount)})
      (ok amount))))

(define-read-only (get-worker-details (worker-id uint))
  (map-get? workers {worker-id: worker-id}))

(define-read-only (get-wage-record (worker-id uint) (payment-period uint))
  (map-get? wage-records {worker-id: worker-id, payment-period: payment-period}))

(define-read-only (get-farm-balance (owner principal))
  (default-to u0 (get balance (map-get? farm-owner-balance {owner: owner}))))
