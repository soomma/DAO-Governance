;; Decentralized Autonomous Organization (DAO) Governance Smart Contract
;; Manages proposals, voting, and treasury operations for DAOs

;; Error Constants
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-PROPOSAL-ID (err u101))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u102))
(define-constant ERR-VOTING-PERIOD-ENDED (err u103))
(define-constant ERR-INSUFFICIENT-TOKENS (err u104))
(define-constant ERR-INVALID-PERCENTAGE (err u105))
(define-constant ERR-ALREADY-VOTED (err u106))
(define-constant ERR-INVALID-DURATION (err u107))
(define-constant ERR-TRANSFER-FAILED (err u108))
(define-constant ERR-INVALID-PRINCIPAL (err u109))
(define-constant ERR-PROPOSAL-EXECUTED (err u110))
(define-constant ERR-INVALID-TYPE (err u111))
(define-constant ERR-QUORUM-NOT-MET (err u112))
(define-constant ERR-LIST-FULL (err u113))
(define-constant ERR-INVALID-INPUT (err u114))
(define-constant ERR-VOTING-NOT-ENDED (err u115))

;; Validation Constants
(define-constant MIN-VOTING-POWER u1)
(define-constant MAX-VOTING-POWER u1000000000) ;; 1B tokens max
(define-constant MIN-PROPOSAL-DURATION u144) ;; ~1 day in blocks
(define-constant MAX-PROPOSAL-DURATION u20160) ;; ~2 weeks in blocks
(define-constant MIN-EXECUTION-DELAY u144) ;; ~1 day delay

;; Contract Constants
(define-constant contract-deployer tx-sender)
(define-constant dao-name "decentralized-governance-dao")

;; Data Variables
(define-data-var next-proposal-id uint u1)
(define-data-var dao-treasury uint u0)
(define-data-var quorum-threshold uint u5000) ;; 50% in basis points
(define-data-var voting-power-threshold uint u1000000) ;; 1M tokens to create proposal
(define-data-var dao-admin principal contract-deployer)

;; Proposal Types
(define-constant TYPE-TREASURY u1)
(define-constant TYPE-GOVERNANCE u2)
(define-constant TYPE-MEMBERSHIP u3)
(define-constant TYPE-PARAMETER u4)

;; Proposal Status
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-PASSED u2)
(define-constant STATUS-FAILED u3)
(define-constant STATUS-EXECUTED u4)
(define-constant STATUS-CANCELLED u5)

;; Vote Types
(define-constant VOTE-YES u1)
(define-constant VOTE-NO u2)
(define-constant VOTE-ABSTAIN u3)

;; Data Maps
(define-map proposals
  { proposal-id: uint }
  {
    proposer: principal,
    proposal-type: uint,
    title: (string-ascii 100),
    description: (string-ascii 1000),
    voting-starts: uint,
    voting-ends: uint,
    execution-delay: uint,
    yes-votes: uint,
    no-votes: uint,
    abstain-votes: uint,
    total-votes: uint,
    status: uint,
    treasury-amount: uint,
    recipient: (optional principal)
  }
)

(define-map member-voting-power
  { member: principal }
  { voting-power: uint, delegated-to: (optional principal), last-updated: uint }
)

(define-map proposal-votes
  { proposal-id: uint, voter: principal }
  { vote-type: uint, voting-power: uint, timestamp: uint }
)

(define-map member-proposals
  { member: principal }
  { created-proposals: (list 50 uint), voted-proposals: (list 100 uint) }
)

(define-map delegation-records
  { delegator: principal, delegate: principal }
  { delegated-power: uint, timestamp: uint }
)

(define-map treasury-transactions
  { transaction-id: uint }
  {
    proposal-id: uint,
    recipient: principal,
    amount: uint,
    executed-at: uint,
    transaction-type: (string-ascii 50)
  }
)

;; Private Functions

(define-private (is-dao-admin (user principal))
  (is-eq user (var-get dao-admin))
)

(define-private (is-valid-proposal-type (proposal-type uint))
  (and (>= proposal-type TYPE-TREASURY) (<= proposal-type TYPE-PARAMETER))
)

(define-private (is-valid-vote-type (vote-type uint))
  (and (>= vote-type VOTE-YES) (<= vote-type VOTE-ABSTAIN))
)

(define-private (is-valid-voting-power (power uint))
  (and (>= power MIN-VOTING-POWER) (<= power MAX-VOTING-POWER))
)

(define-private (is-valid-duration (duration uint))
  (and (>= duration MIN-PROPOSAL-DURATION) (<= duration MAX-PROPOSAL-DURATION))
)

(define-private (is-valid-percentage (percentage uint))
  (<= percentage u10000)
)

(define-private (is-valid-string-ascii-100 (input (string-ascii 100)))
  (> (len input) u0)
)

(define-private (is-valid-string-ascii-1000 (input (string-ascii 1000)))
  (> (len input) u0)
)

(define-private (is-valid-proposal-id (proposal-id uint))
  (and (> proposal-id u0) (< proposal-id (var-get next-proposal-id)))
)

(define-private (is-valid-principal (user principal))
  (not (is-eq user 'SP000000000000000000002Q6VF78))
)

(define-private (get-current-block)
  block-height
)

(define-private (is-voting-active (proposal-data (optional {proposer: principal, proposal-type: uint, title: (string-ascii 100), description: (string-ascii 1000), voting-starts: uint, voting-ends: uint, execution-delay: uint, yes-votes: uint, no-votes: uint, abstain-votes: uint, total-votes: uint, status: uint, treasury-amount: uint, recipient: (optional principal)})))
  (match proposal-data
    proposal (and 
              (is-eq (get status proposal) STATUS-ACTIVE)
              (>= (get-current-block) (get voting-starts proposal))
              (< (get-current-block) (get voting-ends proposal)))
    false
  )
)

(define-private (has-quorum (total-votes uint) (total-supply uint))
  (>= (/ (* total-votes u10000) total-supply) (var-get quorum-threshold))
)

(define-private (get-member-effective-power (member principal))
  (let ((member-data (default-to { voting-power: u0, delegated-to: none, last-updated: u0 }
                                (map-get? member-voting-power { member: member }))))
    (match (get delegated-to member-data)
      delegate u0 ;; If delegated, member has no direct voting power
      (get voting-power member-data) ;; Otherwise, use their voting power
    )
  )
)

(define-private (calculate-voting-outcome (yes-votes uint) (no-votes uint) (abstain-votes uint))
  (let ((total-decisive (+ yes-votes no-votes)))
    (if (> yes-votes no-votes)
      STATUS-PASSED
      STATUS-FAILED
    )
  )
)

(define-private (add-proposal-to-member (member principal) (proposal-id uint) (is-creator bool))
  (let ((current-data (default-to { created-proposals: (list), voted-proposals: (list) }
                                 (map-get? member-proposals { member: member }))))
    (if is-creator
      (match (as-max-len? (append (get created-proposals current-data) proposal-id) u50)
        updated-created (begin
                          (map-set member-proposals 
                                   { member: member }
                                   (merge current-data { created-proposals: updated-created }))
                          (ok true))
        ERR-LIST-FULL)
      (match (as-max-len? (append (get voted-proposals current-data) proposal-id) u100)
        updated-voted (begin
                        (map-set member-proposals 
                                 { member: member }
                                 (merge current-data { voted-proposals: updated-voted }))
                        (ok true))
        ERR-LIST-FULL)
    )
  )
)

(define-private (execute-treasury-proposal (proposal-id uint) (recipient principal) (amount uint))
  (let ((current-treasury (var-get dao-treasury)))
    (if (>= current-treasury amount)
      (begin
        (try! (stx-transfer? amount (as-contract tx-sender) recipient))
        (var-set dao-treasury (- current-treasury amount))
        (ok true))
      ERR-INSUFFICIENT-TOKENS
    )
  )
)

;; Read-only Functions

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

(define-read-only (get-member-voting-power (member principal))
  (map-get? member-voting-power { member: member })
)

(define-read-only (get-proposal-vote (proposal-id uint) (voter principal))
  (map-get? proposal-votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-member-proposals (member principal))
  (map-get? member-proposals { member: member })
)

(define-read-only (get-dao-treasury)
  (var-get dao-treasury)
)

(define-read-only (get-quorum-threshold)
  (var-get quorum-threshold)
)

(define-read-only (get-next-proposal-id)
  (var-get next-proposal-id)
)

(define-read-only (is-proposal-active (proposal-id uint))
  (let ((proposal-data (get-proposal proposal-id)))
    (is-voting-active proposal-data)
  )
)

(define-read-only (calculate-proposal-result (proposal-id uint))
  (match (get-proposal proposal-id)
    proposal-data (ok {
      status: (calculate-voting-outcome 
               (get yes-votes proposal-data)
               (get no-votes proposal-data)
               (get abstain-votes proposal-data)),
      yes-votes: (get yes-votes proposal-data),
      no-votes: (get no-votes proposal-data),
      abstain-votes: (get abstain-votes proposal-data),
      total-votes: (get total-votes proposal-data)
    })
    ERR-PROPOSAL-NOT-FOUND
  )
)

;; Public Functions

(define-public (create-proposal 
                (proposal-type uint)
                (title (string-ascii 100))
                (description (string-ascii 1000))
                (voting-duration uint)
                (treasury-amount uint)
                (recipient (optional principal)))
  (let ((proposal-id (var-get next-proposal-id))
        (current-block (get-current-block))
        (voting-ends (+ current-block voting-duration))
        (member-power (get-member-effective-power tx-sender)))
    
    ;; Input validation
    (asserts! (is-valid-string-ascii-100 title) ERR-INVALID-INPUT)
    (asserts! (is-valid-string-ascii-1000 description) ERR-INVALID-INPUT)
    (asserts! (is-valid-proposal-type proposal-type) ERR-INVALID-TYPE)
    (asserts! (is-valid-duration voting-duration) ERR-INVALID-DURATION)
    
    ;; Check voting power requirement
    (asserts! (>= member-power (var-get voting-power-threshold)) ERR-INSUFFICIENT-TOKENS)
    
    ;; Validate treasury proposals
    (if (is-eq proposal-type TYPE-TREASURY)
      (begin
        (asserts! (is-some recipient) ERR-INVALID-PRINCIPAL)
        (asserts! (> treasury-amount u0) ERR-INVALID-INPUT)
        (asserts! (<= treasury-amount (var-get dao-treasury)) ERR-INSUFFICIENT-TOKENS))
      true
    )
    
    ;; Create proposal record
    (map-set proposals
             { proposal-id: proposal-id }
             {
               proposer: tx-sender,
               proposal-type: proposal-type,
               title: title,
               description: description,
               voting-starts: current-block,
               voting-ends: voting-ends,
               execution-delay: MIN-EXECUTION-DELAY,
               yes-votes: u0,
               no-votes: u0,
               abstain-votes: u0,
               total-votes: u0,
               status: STATUS-ACTIVE,
               treasury-amount: treasury-amount,
               recipient: recipient
             })
    
    ;; Update member proposals index
    (try! (add-proposal-to-member tx-sender proposal-id true))
    
    ;; Increment proposal ID counter
    (var-set next-proposal-id (+ proposal-id u1))
    
    (ok proposal-id)
  )
)

(define-public (vote-on-proposal (proposal-id uint) (vote-type uint))
  (let ((proposal-data (unwrap! (get-proposal proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (voter-power (get-member-effective-power tx-sender))
        (existing-vote (map-get? proposal-votes { proposal-id: proposal-id, voter: tx-sender })))
    
    ;; Input validation
    (asserts! (is-valid-proposal-id proposal-id) ERR-INVALID-PROPOSAL-ID)
    (asserts! (is-valid-vote-type vote-type) ERR-INVALID-INPUT)
    
    ;; Check voting conditions
    (asserts! (is-voting-active (some proposal-data)) ERR-VOTING-PERIOD-ENDED)
    (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)
    (asserts! (> voter-power u0) ERR-INSUFFICIENT-TOKENS)
    
    ;; Record the vote
    (map-set proposal-votes
             { proposal-id: proposal-id, voter: tx-sender }
             { vote-type: vote-type, voting-power: voter-power, timestamp: (get-current-block) })
    
    ;; Update proposal vote counts
    (let ((updated-proposal
           (if (is-eq vote-type VOTE-YES)
             (merge proposal-data { 
               yes-votes: (+ (get yes-votes proposal-data) voter-power),
               total-votes: (+ (get total-votes proposal-data) voter-power)
             })
             (if (is-eq vote-type VOTE-NO)
               (merge proposal-data { 
                 no-votes: (+ (get no-votes proposal-data) voter-power),
                 total-votes: (+ (get total-votes proposal-data) voter-power)
               })
               (merge proposal-data { 
                 abstain-votes: (+ (get abstain-votes proposal-data) voter-power),
                 total-votes: (+ (get total-votes proposal-data) voter-power)
               })))))
      
      (map-set proposals { proposal-id: proposal-id } updated-proposal)
    )
    
    ;; Update member votes index
    (try! (add-proposal-to-member tx-sender proposal-id false))
    
    (ok true)
  )
)

(define-public (finalize-proposal (proposal-id uint))
  (let ((proposal-data (unwrap! (get-proposal proposal-id) ERR-PROPOSAL-NOT-FOUND)))
    
    ;; Input validation
    (asserts! (is-valid-proposal-id proposal-id) ERR-INVALID-PROPOSAL-ID)
    
    ;; Check that voting has ended
    (asserts! (>= (get-current-block) (get voting-ends proposal-data)) ERR-VOTING-NOT-ENDED)
    (asserts! (is-eq (get status proposal-data) STATUS-ACTIVE) ERR-PROPOSAL-EXECUTED)
    
    ;; Calculate outcome
    (let ((final-status (calculate-voting-outcome 
                         (get yes-votes proposal-data)
                         (get no-votes proposal-data)
                         (get abstain-votes proposal-data))))
      
      ;; Update proposal status
      (map-set proposals
               { proposal-id: proposal-id }
               (merge proposal-data { status: final-status }))
      
      (ok final-status)
    )
  )
)

(define-public (execute-proposal (proposal-id uint))
  (let ((proposal-data (unwrap! (get-proposal proposal-id) ERR-PROPOSAL-NOT-FOUND)))
    
    ;; Input validation
    (asserts! (is-valid-proposal-id proposal-id) ERR-INVALID-PROPOSAL-ID)
    
    ;; Check execution conditions
    (asserts! (is-eq (get status proposal-data) STATUS-PASSED) ERR-PROPOSAL-EXECUTED)
    (asserts! (>= (get-current-block) 
              (+ (get voting-ends proposal-data) (get execution-delay proposal-data))) 
              ERR-VOTING-NOT-ENDED)
    
    ;; Execute based on proposal type
    (if (is-eq (get proposal-type proposal-data) TYPE-TREASURY)
      (try! (execute-treasury-proposal 
             proposal-id 
             (unwrap! (get recipient proposal-data) ERR-INVALID-PRINCIPAL)
             (get treasury-amount proposal-data)))
      true
    )
    
    ;; Mark as executed
    (map-set proposals
             { proposal-id: proposal-id }
             (merge proposal-data { status: STATUS-EXECUTED }))
    
    (ok true)
  )
)

(define-public (delegate-voting-power (delegate principal))
  (let ((member-data (default-to { voting-power: u0, delegated-to: none, last-updated: u0 }
                                (map-get? member-voting-power { member: tx-sender }))))
    
    ;; Input validation
    (asserts! (is-valid-principal delegate) ERR-INVALID-PRINCIPAL)
    (asserts! (not (is-eq tx-sender delegate)) ERR-INVALID-PRINCIPAL)
    (asserts! (> (get voting-power member-data) u0) ERR-INSUFFICIENT-TOKENS)
    
    ;; Update delegation
    (map-set member-voting-power
             { member: tx-sender }
             (merge member-data { 
               delegated-to: (some delegate),
               last-updated: (get-current-block)
             }))
    
    ;; Record delegation
    (map-set delegation-records
             { delegator: tx-sender, delegate: delegate }
             { 
               delegated-power: (get voting-power member-data),
               timestamp: (get-current-block)
             })
    
    (ok true)
  )
)

(define-public (revoke-delegation)
  (let ((member-data (unwrap! (map-get? member-voting-power { member: tx-sender }) ERR-INVALID-PRINCIPAL)))
    
    ;; Check if delegation exists
    (asserts! (is-some (get delegated-to member-data)) ERR-INVALID-INPUT)
    
    ;; Revoke delegation
    (map-set member-voting-power
             { member: tx-sender }
             (merge member-data { 
               delegated-to: none,
               last-updated: (get-current-block)
             }))
    
    (ok true)
  )
)

(define-public (set-voting-power (member principal) (new-power uint))
  (let ((current-data (default-to { voting-power: u0, delegated-to: none, last-updated: u0 }
                                 (map-get? member-voting-power { member: member }))))
    
    ;; Input validation
    (asserts! (is-dao-admin tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal member) ERR-INVALID-PRINCIPAL)
    (asserts! (is-valid-voting-power new-power) ERR-INVALID-INPUT)
    
    ;; Update voting power
    (map-set member-voting-power
             { member: member }
             (merge current-data { 
               voting-power: new-power,
               last-updated: (get-current-block)
             }))
    
    (ok true)
  )
)

(define-public (deposit-to-treasury (amount uint))
  (begin
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update treasury balance
    (var-set dao-treasury (+ (var-get dao-treasury) amount))
    
    (ok true)
  )
)

;; Administrative Functions

(define-public (set-quorum-threshold (new-threshold uint))
  (begin
    (asserts! (is-dao-admin tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-percentage new-threshold) ERR-INVALID-PERCENTAGE)
    (var-set quorum-threshold new-threshold)
    (ok true)
  )
)

(define-public (set-voting-power-threshold (new-threshold uint))
  (begin
    (asserts! (is-dao-admin tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-voting-power new-threshold) ERR-INVALID-INPUT)
    (var-set voting-power-threshold new-threshold)
    (ok true)
  )
)

(define-public (set-dao-admin (new-admin principal))
  (begin
    (asserts! (is-dao-admin tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal new-admin) ERR-INVALID-PRINCIPAL)
    (var-set dao-admin new-admin)
    (ok true)
  )
)

(define-public (emergency-cancel-proposal (proposal-id uint))
  (let ((proposal-data (unwrap! (get-proposal proposal-id) ERR-PROPOSAL-NOT-FOUND)))
    
    ;; Input validation
    (asserts! (is-valid-proposal-id proposal-id) ERR-INVALID-PROPOSAL-ID)
    (asserts! (is-dao-admin tx-sender) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Cancel proposal
    (map-set proposals
             { proposal-id: proposal-id }
             (merge proposal-data { status: STATUS-CANCELLED }))
    
    (ok true)
  )
)