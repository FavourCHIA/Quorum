;; Quorum - Bitcoin-Powered Protocol for Decentralized Coordination and Collective Decision-Making
;; A smart contract for transparent governance with proposal tracking and collaborative consensus

;; Constants
(define-constant QUORUM-ADMINISTRATOR tx-sender)
(define-constant PROPOSAL-DURATION u1008) ;; ~7 days in blocks
(define-constant MIN-PARTICIPANT-DEPOSIT u1000000) ;; Minimum tokens to submit proposal
(define-constant ERR-PERMISSION-DENIED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-DURATION-EXPIRED (err u102))
(define-constant ERR-PARTICIPANT-ALREADY-ACTED (err u103))
(define-constant ERR-INSUFFICIENT-PARTICIPANT-DEPOSIT (err u104))
(define-constant ERR-INVALID-PROPOSAL-CATEGORY (err u105))

;; Data Maps
(define-map proposals
  { proposal-id: uint }
  {
    author: principal,
    proposal-title: (string-ascii 256),
    proposal-description: (string-ascii 1024),
    votes-for: uint,
    votes-against: uint,
    submission-block: uint,
    expiration-block: uint,
    proposal-status: (string-ascii 16),
    proposal-category: (string-ascii 32),
    metadata: (optional (buff 256))
  }
)

(define-map votes
  { proposal-id: uint, participant: principal }
  { vote-direction: (string-ascii 8), vote-power: uint }
)

(define-map deposits
  { participant: principal }
  { deposit-amount: uint, deposit-timestamp: uint }
)

(define-map treasury
  { balance-holder: principal }
  { balance-amount: uint }
)

;; Data Variables
(define-data-var proposal-counter uint u0)
(define-data-var total-deposited uint u0)

;; Get next proposal ID
(define-private (get-next-proposal-id)
  (let ((counter (var-get proposal-counter)))
    (var-set proposal-counter (+ counter u1))
    counter
  )
)

;; Submit a new governance proposal
(define-public (submit-proposal (title (string-ascii 256)) (description (string-ascii 1024)) (category (string-ascii 32)))
  (let (
    (author-deposit (default-to u0 (get deposit-amount (map-get? deposits { participant: tx-sender }))))
    (prop-id (get-next-proposal-id))
    (expiration (+ burn-block-height PROPOSAL-DURATION))
  )
    (asserts! (>= author-deposit MIN-PARTICIPANT-DEPOSIT) ERR-INSUFFICIENT-PARTICIPANT-DEPOSIT)
    (asserts! (or (is-eq category "community-grant") (is-eq category "development-fund") (is-eq category "ecosystem-support")) ERR-INVALID-PROPOSAL-CATEGORY)
    (map-insert proposals
      { proposal-id: prop-id }
      {
        author: tx-sender,
        proposal-title: title,
        proposal-description: description,
        votes-for: u0,
        votes-against: u0,
        submission-block: burn-block-height,
        expiration-block: expiration,
        proposal-status: "active",
        proposal-category: category,
        metadata: none
      }
    )
    (ok prop-id)
  )
)

;; Register participant deposit
(define-public (register-deposit (amount uint))
  (let ((current-deposit (default-to u0 (get deposit-amount (map-get? deposits { participant: tx-sender })))))
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set deposits
      { participant: tx-sender }
      { deposit-amount: (+ current-deposit amount), deposit-timestamp: burn-block-height }
    )
    (var-set total-deposited (+ (var-get total-deposited) amount))
    (ok true)
  )
)

;; Cast vote on a governance proposal
(define-public (cast-vote (proposal-id uint) (vote-direction (string-ascii 8)))
  (let (
    (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
    (participant-deposit (default-to u0 (get deposit-amount (map-get? deposits { participant: tx-sender }))))
    (existing-vote (map-get? votes { proposal-id: proposal-id, participant: tx-sender }))
  )
    (asserts! (is-eq (get proposal-status proposal) "active") ERR-DURATION-EXPIRED)
    (asserts! (< burn-block-height (get expiration-block proposal)) ERR-DURATION-EXPIRED)
    (asserts! (is-none existing-vote) ERR-PARTICIPANT-ALREADY-ACTED)
    (asserts! (> participant-deposit u0) ERR-INSUFFICIENT-PARTICIPANT-DEPOSIT)
    (asserts! (or (is-eq vote-direction "endorse") (is-eq vote-direction "reject")) ERR-PROPOSAL-NOT-FOUND)
    
    (if (is-eq vote-direction "endorse")
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { votes-for: (+ (get votes-for proposal) participant-deposit) })
      )
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { votes-against: (+ (get votes-against proposal) participant-deposit) })
      )
    )
    
    (map-insert votes
      { proposal-id: proposal-id, participant: tx-sender }
      { vote-direction: vote-direction, vote-power: participant-deposit }
    )
    (ok true)
  )
)

;; Finalize governance proposal duration
(define-public (finalize-proposal (proposal-id uint))
  (let ((proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND)))
    (asserts! (>= burn-block-height (get expiration-block proposal)) ERR-DURATION-EXPIRED)
    (asserts! (is-eq (get proposal-status proposal) "active") ERR-PROPOSAL-NOT-FOUND)
    
    (if (> (get votes-for proposal) (get votes-against proposal))
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { proposal-status: "approved" })
      )
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { proposal-status: "rejected" })
      )
    )
    (ok true)
  )
)

;; Withdraw participant deposit
(define-public (withdraw-deposit (amount uint))
  (let ((deposit-record (unwrap! (map-get? deposits { participant: tx-sender }) ERR-INSUFFICIENT-PARTICIPANT-DEPOSIT)))
    (asserts! (>= (get deposit-amount deposit-record) amount) ERR-INSUFFICIENT-PARTICIPANT-DEPOSIT)
    (try! (as-contract (stx-transfer? amount tx-sender (as-contract tx-sender))))
    (map-set deposits
      { participant: tx-sender }
      { deposit-amount: (- (get deposit-amount deposit-record) amount), deposit-timestamp: (get deposit-timestamp deposit-record) }
    )
    (var-set total-deposited (- (var-get total-deposited) amount))
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

(define-read-only (get-vote (proposal-id uint) (participant principal))
  (map-get? votes { proposal-id: proposal-id, participant: participant })
)

(define-read-only (get-deposit (participant principal))
  (map-get? deposits { participant: participant })
)

(define-read-only (get-total-deposited)
  (var-get total-deposited)
)

(define-read-only (get-total-proposals)
  (var-get proposal-counter)
)