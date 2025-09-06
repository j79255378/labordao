;; title: union-dao
;; version: 1.0.0
;; summary: Decentralized Autonomous Union for Worker Rights and Collective Bargaining
;; description: A comprehensive DAO system that enables union membership management,
;;              collective decision-making, dues collection, and democratic governance
;;              for labor organizations on the blockchain.

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_INSUFFICIENT_BALANCE (err u104))
(define-constant ERR_NOT_MEMBER (err u105))
(define-constant ERR_ALREADY_MEMBER (err u106))
(define-constant ERR_DUES_NOT_PAID (err u107))
(define-constant ERR_INVALID_STATUS (err u108))

(define-constant MEMBER_STATUS_ACTIVE u1)
(define-constant MEMBER_STATUS_SUSPENDED u2)
(define-constant MEMBER_STATUS_INACTIVE u3)

(define-constant MIN_DUES_AMOUNT u1000000) ;; 1 STX in microSTX
(define-constant GOVERNANCE_QUORUM u51) ;; 51% quorum required

;; data vars
(define-data-var total-members uint u0)
(define-data-var total-funds uint u0)
(define-data-var union-name (string-ascii 50) "Workers United DAO")
(define-data-var dues-amount uint MIN_DUES_AMOUNT)
(define-data-var dues-period uint u8760) ;; blocks in a year (approximately)
(define-data-var next-member-id uint u1)

;; data maps
(define-map members
  { member-id: uint }
  {
    address: principal,
    join-date: uint,
    status: uint,
    last-dues-payment: uint,
    total-dues-paid: uint,
    voting-power: uint
  }
)

(define-map member-by-address
  { address: principal }
  { member-id: uint }
)

(define-map dues-payments
  { member-id: uint, payment-id: uint }
  {
    amount: uint,
    payment-date: uint,
    period-start: uint,
    period-end: uint
  }
)

(define-map governance-proposals
  { proposal-id: uint }
  {
    proposer: uint,
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposal-type: uint,
    target-amount: uint,
    recipient: (optional principal),
    voting-start: uint,
    voting-end: uint,
    votes-for: uint,
    votes-against: uint,
    total-voters: uint,
    executed: bool
  }
)

(define-map member-votes
  { member-id: uint, proposal-id: uint }
  { vote: bool, voting-power: uint }
)

;; public functions

;; Join the union as a new member
(define-public (join-union)
  (let
    (
      (caller tx-sender)
      (current-member-id (var-get next-member-id))
    )
    (asserts! (is-none (map-get? member-by-address { address: caller })) ERR_ALREADY_MEMBER)
    (try! (stx-transfer? (var-get dues-amount) caller (as-contract tx-sender)))
    
    ;; Create member record
    (map-set members
      { member-id: current-member-id }
      {
        address: caller,
        join-date: stacks-block-height,
        status: MEMBER_STATUS_ACTIVE,
        last-dues-payment: stacks-block-height,
        total-dues-paid: (var-get dues-amount),
        voting-power: u1
      }
    )
    
    ;; Create reverse lookup
    (map-set member-by-address
      { address: caller }
      { member-id: current-member-id }
    )
    
    ;; Record dues payment
    (map-set dues-payments
      { member-id: current-member-id, payment-id: u1 }
      {
        amount: (var-get dues-amount),
        payment-date: stacks-block-height,
        period-start: stacks-block-height,
        period-end: (+ stacks-block-height (var-get dues-period))
      }
    )
    
    ;; Update contract state
    (var-set total-members (+ (var-get total-members) u1))
    (var-set total-funds (+ (var-get total-funds) (var-get dues-amount)))
    (var-set next-member-id (+ current-member-id u1))
    
    (ok current-member-id)
  )
)

;; Pay union dues
(define-public (pay-dues)
  (let
    (
      (caller tx-sender)
      (member-lookup (map-get? member-by-address { address: caller }))
    )
    (asserts! (is-some member-lookup) ERR_NOT_MEMBER)
    (let
      (
        (member-id (get member-id (unwrap! member-lookup ERR_NOT_MEMBER)))
        (member-data (unwrap! (map-get? members { member-id: member-id }) ERR_NOT_FOUND))
      )
      (try! (stx-transfer? (var-get dues-amount) caller (as-contract tx-sender)))
      
      ;; Update member record
      (map-set members
        { member-id: member-id }
        (merge member-data {
          last-dues-payment: stacks-block-height,
          total-dues-paid: (+ (get total-dues-paid member-data) (var-get dues-amount)),
          status: MEMBER_STATUS_ACTIVE
        })
      )
      
      ;; Update total funds
      (var-set total-funds (+ (var-get total-funds) (var-get dues-amount)))
      
      (ok true)
    )
  )
)

;; Create a governance proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) 
                               (proposal-type uint) (target-amount uint) (recipient (optional principal)))
  (let
    (
      (caller tx-sender)
      (member-lookup (map-get? member-by-address { address: caller }))
      (proposal-id (+ (default-to u0 (get-last-proposal-id)) u1))
    )
    (asserts! (is-some member-lookup) ERR_NOT_MEMBER)
    (let
      (
        (member-id (get member-id (unwrap! member-lookup ERR_NOT_MEMBER)))
        (member-data (unwrap! (map-get? members { member-id: member-id }) ERR_NOT_FOUND))
      )
      (asserts! (is-eq (get status member-data) MEMBER_STATUS_ACTIVE) ERR_INVALID_STATUS)
      (asserts! (is-member-dues-current member-id stacks-block-height) ERR_DUES_NOT_PAID)
      
      ;; Create proposal
      (map-set governance-proposals
        { proposal-id: proposal-id }
        {
          proposer: member-id,
          title: title,
          description: description,
          proposal-type: proposal-type,
          target-amount: target-amount,
          recipient: recipient,
          voting-start: stacks-block-height,
          voting-end: (+ stacks-block-height u1440), ;; 1 day voting period
          votes-for: u0,
          votes-against: u0,
          total-voters: u0,
          executed: false
        }
      )
      
      (ok proposal-id)
    )
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (caller tx-sender)
      (member-lookup (map-get? member-by-address { address: caller }))
    )
    (asserts! (is-some member-lookup) ERR_NOT_MEMBER)
    (let
      (
        (member-id (get member-id (unwrap! member-lookup ERR_NOT_MEMBER)))
        (member-data (unwrap! (map-get? members { member-id: member-id }) ERR_NOT_FOUND))
        (proposal (unwrap! (map-get? governance-proposals { proposal-id: proposal-id }) ERR_NOT_FOUND))
      )
      (asserts! (is-eq (get status member-data) MEMBER_STATUS_ACTIVE) ERR_INVALID_STATUS)
      (asserts! (is-member-dues-current member-id stacks-block-height) ERR_DUES_NOT_PAID)
      (asserts! (>= stacks-block-height (get voting-start proposal)) ERR_UNAUTHORIZED)
      (asserts! (<= stacks-block-height (get voting-end proposal)) ERR_UNAUTHORIZED)
      (asserts! (is-none (map-get? member-votes { member-id: member-id, proposal-id: proposal-id })) ERR_ALREADY_EXISTS)
      
      (let
        (
          (voting-power (get voting-power member-data))
          (updated-votes-for (if vote-for (+ (get votes-for proposal) voting-power) (get votes-for proposal)))
          (updated-votes-against (if vote-for (get votes-against proposal) (+ (get votes-against proposal) voting-power)))
        )
        ;; Record vote
        (map-set member-votes
          { member-id: member-id, proposal-id: proposal-id }
          { vote: vote-for, voting-power: voting-power }
        )
        
        ;; Update proposal
        (map-set governance-proposals
          { proposal-id: proposal-id }
          (merge proposal {
            votes-for: updated-votes-for,
            votes-against: updated-votes-against,
            total-voters: (+ (get total-voters proposal) u1)
          })
        )
        
        (ok true)
      )
    )
  )
)

;; read only functions

;; Get member information by address
(define-read-only (get-member-by-address (address principal))
  (match (map-get? member-by-address { address: address })
    member-lookup (map-get? members { member-id: (get member-id member-lookup) })
    none
  )
)

;; Get member information by ID
(define-read-only (get-member-by-id (member-id uint))
  (map-get? members { member-id: member-id })
)

;; Get union statistics
(define-read-only (get-union-stats)
  {
    total-members: (var-get total-members),
    total-funds: (var-get total-funds),
    union-name: (var-get union-name),
    dues-amount: (var-get dues-amount),
    dues-period: (var-get dues-period)
  }
)

;; Get proposal information
(define-read-only (get-proposal (proposal-id uint))
  (map-get? governance-proposals { proposal-id: proposal-id })
)

;; Check if member is current on dues
(define-read-only (is-member-dues-current (member-id uint) (current-block uint))
  (match (map-get? members { member-id: member-id })
    member-data (let
      (
        (last-payment (get last-dues-payment member-data))
        (dues-period (var-get dues-period))
      )
      (<= (- current-block last-payment) dues-period)
    )
    false
  )
)

;; private functions

;; Get the last proposal ID (helper function)
(define-private (get-last-proposal-id)
  (let
    (
      (proposal-id u1)
    )
    (fold check-proposal-exists (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) u0)
  )
)

(define-private (check-proposal-exists (id uint) (last-found uint))
  (if (is-some (map-get? governance-proposals { proposal-id: id }))
    id
    last-found
  )
)
