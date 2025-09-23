(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-guardian (err u104))
(define-constant err-recovery-not-active (err u105))
(define-constant err-recovery-active (err u106))
(define-constant err-insufficient-approvals (err u107))
(define-constant err-recovery-expired (err u108))
(define-constant err-invalid-threshold (err u109))

(define-constant recovery-window u144)
(define-constant min-guardians u3)
(define-constant max-guardians u10)

(define-map identities 
  { owner: principal }
  { 
    recovery-address: principal,
    guardian-threshold: uint,
    created-at: uint,
    is-active: bool
  })

(define-map guardians
  { identity-owner: principal, guardian: principal }
  { approved-at: uint, is-active: bool })

(define-map recovery-requests
  { identity-owner: principal }
  {
    new-owner: principal,
    initiated-at: uint,
    approvals: uint,
    is-active: bool
  })

(define-map guardian-approvals
  { identity-owner: principal, guardian: principal }
  { approved-at: uint })

(define-read-only (get-identity (owner principal))
  (map-get? identities { owner: owner }))

(define-read-only (get-guardian-status (identity-owner principal) (guardian principal))
  (map-get? guardians { identity-owner: identity-owner, guardian: guardian }))

(define-read-only (get-recovery-request (identity-owner principal))
  (map-get? recovery-requests { identity-owner: identity-owner }))

(define-read-only (get-guardian-approval (identity-owner principal) (guardian principal))
  (map-get? guardian-approvals { identity-owner: identity-owner, guardian: guardian }))

(define-read-only (is-guardian (identity-owner principal) (guardian principal))
  (match (map-get? guardians { identity-owner: identity-owner, guardian: guardian })
    guardian-data (get is-active guardian-data)
    false))

(define-read-only (count-active-guardians (identity-owner principal))
  u0)

(define-public (create-identity (recovery-address principal) (guardian-threshold uint))
  (let ((current-block stacks-block-height))
    (asserts! (>= guardian-threshold min-guardians) err-invalid-threshold)
    (asserts! (<= guardian-threshold max-guardians) err-invalid-threshold)
    (asserts! (is-none (map-get? identities { owner: tx-sender })) err-already-exists)
    (map-set identities 
      { owner: tx-sender }
      {
        recovery-address: recovery-address,
        guardian-threshold: guardian-threshold,
        created-at: current-block,
        is-active: true
      })
    (ok true)))

(define-public (add-guardian (guardian principal))
  (let ((identity-data (unwrap! (map-get? identities { owner: tx-sender }) err-not-found))
        (current-block stacks-block-height))
    (asserts! (get is-active identity-data) err-unauthorized)
    (asserts! (not (is-eq guardian tx-sender)) err-invalid-guardian)
    (asserts! (is-none (map-get? guardians { identity-owner: tx-sender, guardian: guardian })) err-already-exists)
    (map-set guardians
      { identity-owner: tx-sender, guardian: guardian }
      { approved-at: current-block, is-active: true })
    (ok true)))

(define-public (remove-guardian (guardian principal))
  (let ((identity-data (unwrap! (map-get? identities { owner: tx-sender }) err-not-found)))
    (asserts! (get is-active identity-data) err-unauthorized)
    (asserts! (is-some (map-get? guardians { identity-owner: tx-sender, guardian: guardian })) err-not-found)
    (map-delete guardians { identity-owner: tx-sender, guardian: guardian })
    (ok true)))

(define-public (initiate-recovery (identity-owner principal) (new-owner principal))
  (let ((identity-data (unwrap! (map-get? identities { owner: identity-owner }) err-not-found))
        (current-block stacks-block-height))
    (asserts! (get is-active identity-data) err-unauthorized)
    (asserts! (is-guardian identity-owner tx-sender) err-unauthorized)
    (asserts! (is-none (map-get? recovery-requests { identity-owner: identity-owner })) err-recovery-active)
    (map-set recovery-requests
      { identity-owner: identity-owner }
      {
        new-owner: new-owner,
        initiated-at: current-block,
        approvals: u1,
        is-active: true
      })
    (map-set guardian-approvals
      { identity-owner: identity-owner, guardian: tx-sender }
      { approved-at: current-block })
    (ok true)))

(define-public (approve-recovery (identity-owner principal))
  (let ((identity-data (unwrap! (map-get? identities { owner: identity-owner }) err-not-found))
        (recovery-data (unwrap! (map-get? recovery-requests { identity-owner: identity-owner }) err-recovery-not-active))
        (current-block stacks-block-height))
    (asserts! (get is-active identity-data) err-unauthorized)
    (asserts! (get is-active recovery-data) err-recovery-not-active)
    (asserts! (is-guardian identity-owner tx-sender) err-unauthorized)
    (asserts! (>= (+ (get initiated-at recovery-data) recovery-window) current-block) err-recovery-expired)
    (asserts! (is-none (map-get? guardian-approvals { identity-owner: identity-owner, guardian: tx-sender })) err-already-exists)
    (let ((new-approvals (+ (get approvals recovery-data) u1)))
      (map-set recovery-requests
        { identity-owner: identity-owner }
        (merge recovery-data { approvals: new-approvals }))
      (map-set guardian-approvals
        { identity-owner: identity-owner, guardian: tx-sender }
        { approved-at: current-block })
      (ok new-approvals))))

(define-public (execute-recovery (identity-owner principal))
  (let ((identity-data (unwrap! (map-get? identities { owner: identity-owner }) err-not-found))
        (recovery-data (unwrap! (map-get? recovery-requests { identity-owner: identity-owner }) err-recovery-not-active))
        (current-block stacks-block-height))
    (asserts! (get is-active identity-data) err-unauthorized)
    (asserts! (get is-active recovery-data) err-recovery-not-active)
    (asserts! (>= (get approvals recovery-data) (get guardian-threshold identity-data)) err-insufficient-approvals)
    (asserts! (>= (+ (get initiated-at recovery-data) recovery-window) current-block) err-recovery-expired)
    (map-set identities
      { owner: (get new-owner recovery-data) }
      (merge identity-data { recovery-address: identity-owner }))
    (map-delete identities { owner: identity-owner })
    (map-delete recovery-requests { identity-owner: identity-owner })
    (ok true)))

(define-public (cancel-recovery (identity-owner principal))
  (let ((identity-data (unwrap! (map-get? identities { owner: identity-owner }) err-not-found))
        (recovery-data (unwrap! (map-get? recovery-requests { identity-owner: identity-owner }) err-recovery-not-active)))
    (asserts! (or (is-eq tx-sender identity-owner) (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (get is-active identity-data) err-unauthorized)
    (asserts! (get is-active recovery-data) err-recovery-not-active)
    (map-delete recovery-requests { identity-owner: identity-owner })
    (ok true)))

(define-public (deactivate-identity)
  (let ((identity-data (unwrap! (map-get? identities { owner: tx-sender }) err-not-found)))
    (asserts! (get is-active identity-data) err-unauthorized)
    (map-set identities
      { owner: tx-sender }
      (merge identity-data { is-active: false }))
    (ok true)))
