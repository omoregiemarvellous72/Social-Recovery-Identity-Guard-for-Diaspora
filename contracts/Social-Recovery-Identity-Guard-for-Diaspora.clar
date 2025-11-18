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

(define-constant err-already-tracked (err u202))
(define-constant err-invalid-score (err u203))

(define-constant max-reputation u1000)
(define-constant approval-points u50)
(define-constant initiation-points u75)
(define-constant base-reputation u100)

(define-constant recovery-window u144)
(define-constant min-guardians u3)
(define-constant max-guardians u10)

(define-constant decay-threshold-blocks u1008)
(define-constant decay-penalty u25)
(define-constant min-reputation u50)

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


(define-map guardian-stats
  { guardian: principal }
  {
    total-approvals: uint,
    total-initiations: uint,
    reputation-score: uint,
    first-action-at: uint,
    last-action-at: uint
  })

(define-map guardian-identity-interactions
  { guardian: principal, identity-owner: principal }
  { interactions: uint, last-interaction: uint })

(define-read-only (get-guardian-stats (guardian principal))
  (map-get? guardian-stats { guardian: guardian }))

(define-read-only (get-guardian-reputation (guardian principal))
  (match (map-get? guardian-stats { guardian: guardian })
    stats (ok (get reputation-score stats))
    (ok base-reputation)))

(define-read-only (get-interaction-count (guardian principal) (identity-owner principal))
  (match (map-get? guardian-identity-interactions 
    { guardian: guardian, identity-owner: identity-owner })
    data (get interactions data)
    u0))

(define-read-only (calculate-reputation-level (reputation uint))
  (if (<= reputation u200) "novice"
    (if (<= reputation u400) "trusted"
      (if (<= reputation u700) "veteran"
        (if (<= reputation u900) "elite" "legendary")))))

(define-public (initialize-guardian (guardian principal))
  (let ((current-block stacks-block-height))
    (asserts! (is-none (map-get? guardian-stats { guardian: guardian })) 
      err-already-tracked)
    (map-set guardian-stats
      { guardian: guardian }
      {
        total-approvals: u0,
        total-initiations: u0,
        reputation-score: base-reputation,
        first-action-at: current-block,
        last-action-at: current-block
      })
    (ok true)))


(define-public (record-approval (guardian principal) (identity-owner principal))
  (let ((current-block stacks-block-height)
        (stats (unwrap! (map-get? guardian-stats { guardian: guardian }) 
          err-not-found))
        (new-approvals (+ (get total-approvals stats) u1))
        (calculated-rep (+ (get reputation-score stats) approval-points))
        (new-reputation (if (> calculated-rep max-reputation) max-reputation calculated-rep)))
    (map-set guardian-stats
      { guardian: guardian }
      (merge stats {
        total-approvals: new-approvals,
        reputation-score: new-reputation,
        last-action-at: current-block
      }))
    (update-interaction guardian identity-owner)
    (ok new-reputation)))

(define-public (record-initiation (guardian principal) (identity-owner principal))
  (let ((current-block stacks-block-height)
        (stats (unwrap! (map-get? guardian-stats { guardian: guardian }) 
          err-not-found))
        (new-initiations (+ (get total-initiations stats) u1))
        (calculated-rep (+ (get reputation-score stats) initiation-points))
        (new-reputation (if (> calculated-rep max-reputation) max-reputation calculated-rep)))
    (map-set guardian-stats
      { guardian: guardian }
      (merge stats {
        total-initiations: new-initiations,
        reputation-score: new-reputation,
        last-action-at: current-block
      }))
    (update-interaction guardian identity-owner)
    (ok new-reputation)))

(define-private (update-interaction (guardian principal) (identity-owner principal))
  (let ((current-block stacks-block-height)
        (current-data (map-get? guardian-identity-interactions 
          { guardian: guardian, identity-owner: identity-owner })))
    (match current-data
      data (map-set guardian-identity-interactions
        { guardian: guardian, identity-owner: identity-owner }
        { interactions: (+ (get interactions data) u1), 
          last-interaction: current-block })
      (map-set guardian-identity-interactions
        { guardian: guardian, identity-owner: identity-owner }
        { interactions: u1, last-interaction: current-block }))
    true))

(define-read-only (calculate-decay-penalty (guardian principal))
  (match (map-get? guardian-stats { guardian: guardian })
    stats
      (let ((blocks-inactive (- stacks-block-height (get last-action-at stats))))
        (if (>= blocks-inactive decay-threshold-blocks)
          (let ((decay-periods (/ blocks-inactive decay-threshold-blocks)))
            (* decay-periods decay-penalty))
          u0))
    u0))

(define-read-only (get-effective-reputation (guardian principal))
  (match (map-get? guardian-stats { guardian: guardian })
    stats
      (let ((current-rep (get reputation-score stats))
            (decay (calculate-decay-penalty guardian))
            (decayed-rep (if (> current-rep decay) (- current-rep decay) min-reputation)))
        (ok decayed-rep))
    (ok base-reputation)))

(define-public (apply-decay (guardian principal))
  (let ((stats (unwrap! (map-get? guardian-stats { guardian: guardian }) err-not-found))
        (decay (calculate-decay-penalty guardian)))
    (asserts! (> decay u0) err-invalid-score)
    (let ((current-rep (get reputation-score stats))
          (new-rep (if (> current-rep decay) (- current-rep decay) min-reputation)))
      (map-set guardian-stats
        { guardian: guardian }
        (merge stats { reputation-score: new-rep }))
      (ok new-rep))))