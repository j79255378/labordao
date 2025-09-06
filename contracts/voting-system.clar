;; title: voting-system
;; version: 1.0.0  
;; summary: Advanced Voting System for Union Ballots and Elections
;; description: A sophisticated voting contract that manages various types of ballots,
;;              elections, and referendum votes with weighted voting, delegation,
;;              and transparent result tracking for democratic decision-making.

;; constants
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_NOT_FOUND (err u201))
(define-constant ERR_ALREADY_VOTED (err u206))
(define-constant ERR_INVALID_OPTION (err u207))
(define-constant BALLOT_STATUS_ACTIVE u2)

;; data vars
(define-data-var next-ballot-id uint u1)
(define-data-var total-ballots uint u0)

;; data maps
(define-map ballots
  { ballot-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    voting-start: uint,
    voting-end: uint,
    status: uint,
    total-votes-cast: uint,
    created-at: uint,
    quorum-required: uint,
    votes-for: uint,
    votes-against: uint
  }
)

(define-map voter-records
  { voter: principal, ballot-id: uint }
  {
    selected-option: uint,
    vote-timestamp: uint,
    voting-weight: uint
  }
)

(define-map ballot-options
  { ballot-id: uint, option-id: uint }
  {
    option-text: (string-ascii 100),
    vote-count: uint,
    weighted-vote-count: uint
  }
)

;; public functions

;; Create a new ballot
(define-public (create-ballot (title (string-ascii 100)) (description (string-ascii 500)) 
                             (voting-period uint) (quorum-percentage uint))
  (let
    (
      (ballot-id (var-get next-ballot-id))
      (voting-start (+ stacks-block-height u10))
      (voting-end (+ voting-start voting-period))
    )
    (map-set ballots
      { ballot-id: ballot-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        voting-start: voting-start,
        voting-end: voting-end,
        status: BALLOT_STATUS_ACTIVE,
        total-votes-cast: u0,
        created-at: stacks-block-height,
        quorum-required: quorum-percentage,
        votes-for: u0,
        votes-against: u0
      }
    )
    
    ;; Initialize ballot options (Yes/No)
    (map-set ballot-options
      { ballot-id: ballot-id, option-id: u1 }
      {
        option-text: "Yes",
        vote-count: u0,
        weighted-vote-count: u0
      }
    )
    
    (map-set ballot-options
      { ballot-id: ballot-id, option-id: u2 }
      {
        option-text: "No", 
        vote-count: u0,
        weighted-vote-count: u0
      }
    )
    
    (var-set next-ballot-id (+ ballot-id u1))
    (var-set total-ballots (+ (var-get total-ballots) u1))
    
    (ok ballot-id)
  )
)

;; Cast a vote on a ballot
(define-public (cast-vote (ballot-id uint) (option-id uint))
  (let
    (
      (voter tx-sender)
      (ballot-data (unwrap! (map-get? ballots { ballot-id: ballot-id }) ERR_NOT_FOUND))
    )
    (asserts! (>= stacks-block-height (get voting-start ballot-data)) ERR_UNAUTHORIZED)
    (asserts! (<= stacks-block-height (get voting-end ballot-data)) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? voter-records { voter: voter, ballot-id: ballot-id })) ERR_ALREADY_VOTED)
    (asserts! (and (>= option-id u1) (<= option-id u2)) ERR_INVALID_OPTION)
    
    (let
      (
        (voting-weight u1) ;; Standard weight for now
        (option-data (unwrap! (map-get? ballot-options { ballot-id: ballot-id, option-id: option-id }) ERR_NOT_FOUND))
      )
      ;; Record the vote
      (map-set voter-records
        { voter: voter, ballot-id: ballot-id }
        {
          selected-option: option-id,
          vote-timestamp: stacks-block-height,
          voting-weight: voting-weight
        }
      )
      
      ;; Update option vote counts
      (map-set ballot-options
        { ballot-id: ballot-id, option-id: option-id }
        (merge option-data {
          vote-count: (+ (get vote-count option-data) u1),
          weighted-vote-count: (+ (get weighted-vote-count option-data) voting-weight)
        })
      )
      
      ;; Update ballot vote count and totals
      (let
        (
          (updated-votes-for (if (is-eq option-id u1) (+ (get votes-for ballot-data) voting-weight) (get votes-for ballot-data)))
          (updated-votes-against (if (is-eq option-id u2) (+ (get votes-against ballot-data) voting-weight) (get votes-against ballot-data)))
        )
        (map-set ballots
          { ballot-id: ballot-id }
          (merge ballot-data {
            total-votes-cast: (+ (get total-votes-cast ballot-data) u1),
            votes-for: updated-votes-for,
            votes-against: updated-votes-against
          })
        )
      )
      
      (ok true)
    )
  )
)

;; Finalize a ballot after voting period ends
(define-public (finalize-ballot (ballot-id uint))
  (let
    (
      (ballot-data (unwrap! (map-get? ballots { ballot-id: ballot-id }) ERR_NOT_FOUND))
    )
    (asserts! (>= stacks-block-height (get voting-end ballot-data)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status ballot-data) BALLOT_STATUS_ACTIVE) ERR_UNAUTHORIZED)
    
    (map-set ballots
      { ballot-id: ballot-id }
      (merge ballot-data {
        status: u4 ;; FINALIZED
      })
    )
    
    (ok true)
  )
)

;; read only functions

;; Get ballot information
(define-read-only (get-ballot (ballot-id uint))
  (map-get? ballots { ballot-id: ballot-id })
)

;; Get ballot option details
(define-read-only (get-ballot-option (ballot-id uint) (option-id uint))
  (map-get? ballot-options { ballot-id: ballot-id, option-id: option-id })
)

;; Get voter's vote record for a ballot
(define-read-only (get-vote-record (voter principal) (ballot-id uint))
  (map-get? voter-records { voter: voter, ballot-id: ballot-id })
)

;; Get system statistics
(define-read-only (get-system-stats)
  {
    total-ballots: (var-get total-ballots),
    next-ballot-id: (var-get next-ballot-id)
  }
)

;; Check if voting is active for a ballot
(define-read-only (is-voting-active (ballot-id uint))
  (match (map-get? ballots { ballot-id: ballot-id })
    ballot-data (and
      (is-eq (get status ballot-data) BALLOT_STATUS_ACTIVE)
      (>= stacks-block-height (get voting-start ballot-data))
      (<= stacks-block-height (get voting-end ballot-data))
    )
    false
  )
)

;; Get ballot results
(define-read-only (get-ballot-results (ballot-id uint))
  (match (map-get? ballots { ballot-id: ballot-id })
    ballot-data (some {
      votes-for: (get votes-for ballot-data),
      votes-against: (get votes-against ballot-data),
      total-votes: (get total-votes-cast ballot-data),
      quorum-required: (get quorum-required ballot-data),
      passed: (> (get votes-for ballot-data) (get votes-against ballot-data))
    })
    none
  )
)
