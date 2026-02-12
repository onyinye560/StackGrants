;; StackGrants - Bitcoin-Backed Grant Funding Platform
;; A decentralized grant funding platform built on Stacks

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-proposal-not-active (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-proposal-not-approved (err u107))
(define-constant err-already-funded (err u108))
(define-constant err-milestone-not-ready (err u109))

;; Data Variables
(define-data-var proposal-count uint u0)
(define-data-var min-voting-period uint u144)
(define-data-var quorum-percentage uint u20)

;; Proposal Status
(define-constant status-pending u0)
(define-constant status-active u1)
(define-constant status-approved u2)
(define-constant status-rejected u3)
(define-constant status-funded u4)
(define-constant status-completed u5)
(define-constant status-cancelled u6)

;; Data Maps
(define-map proposals
    { proposal-id: uint }
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        funding-goal: uint,
        funding-raised: uint,
        voting-ends-at: uint,
        yes-votes: uint,
        no-votes: uint,
        status: uint,
        milestones-count: uint,
        milestones-completed: uint,
        created-at: uint
    }
)

(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, amount: uint }
)

(define-map contributions
    { proposal-id: uint, contributor: principal }
    { amount: uint }
)

(define-map milestones
    { proposal-id: uint, milestone-id: uint }
    {
        description: (string-utf8 200),
        amount: uint,
        completed: bool,
        released: bool
    }
)

;; Read-only functions

(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals { proposal-id: proposal-id })
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-contribution (proposal-id uint) (contributor principal))
    (map-get? contributions { proposal-id: proposal-id, contributor: contributor })
)

(define-read-only (get-milestone (proposal-id uint) (milestone-id uint))
    (map-get? milestones { proposal-id: proposal-id, milestone-id: milestone-id })
)

(define-read-only (get-proposal-count)
    (var-get proposal-count)
)

(define-read-only (has-voted (proposal-id uint) (voter principal))
    (is-some (get-vote proposal-id voter))
)

(define-read-only (is-voting-active (proposal-id uint))
    (match (get-proposal proposal-id)
        proposal (and 
            (is-eq (get status proposal) status-active)
            (< block-height (get voting-ends-at proposal))
        )
        false
    )
)

;; Public functions

(define-public (create-proposal 
    (title (string-ascii 100))
    (description (string-utf8 500))
    (funding-goal uint)
    (voting-period uint)
)
    (let
        (
            (proposal-id (+ (var-get proposal-count) u1))
            (voting-ends (+ block-height voting-period))
        )
        (asserts! (> funding-goal u0) err-invalid-amount)
        (asserts! (>= voting-period (var-get min-voting-period)) err-invalid-amount)
        
        (map-set proposals
            { proposal-id: proposal-id }
            {
                proposer: tx-sender,
                title: title,
                description: description,
                funding-goal: funding-goal,
                funding-raised: u0,
                voting-ends-at: voting-ends,
                yes-votes: u0,
                no-votes: u0,
                status: status-active,
                milestones-count: u0,
                milestones-completed: u0,
                created-at: block-height
            }
        )
        
        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

(define-public (vote (proposal-id uint) (vote-yes bool) (vote-weight uint))
    (let
        (
            (proposal (unwrap! (get-proposal proposal-id) err-not-found))
            (current-yes (get yes-votes proposal))
            (current-no (get no-votes proposal))
        )
        (asserts! (is-voting-active proposal-id) err-proposal-not-active)
        (asserts! (not (has-voted proposal-id tx-sender)) err-already-voted)
        (asserts! (> vote-weight u0) err-invalid-amount)
        
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote: vote-yes, amount: vote-weight }
        )
        
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal {
                yes-votes: (if vote-yes (+ current-yes vote-weight) current-yes),
                no-votes: (if vote-yes current-no (+ current-no vote-weight))
            })
        )
        
        (ok true)
    )
)

(define-public (finalize-voting (proposal-id uint))
    (let
        (
            (proposal (unwrap! (get-proposal proposal-id) err-not-found))
            (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
            (approval-threshold (/ (* total-votes u50) u100))
        )
        (asserts! (>= block-height (get voting-ends-at proposal)) err-proposal-not-active)
        (asserts! (is-eq (get status proposal) status-active) err-proposal-not-active)
        
        (let
            (
                (passed (> (get yes-votes proposal) approval-threshold))
                (new-status (if passed status-approved status-rejected))
            )
            (map-set proposals
                { proposal-id: proposal-id }
                (merge proposal { status: new-status })
            )
            (ok passed)
        )
    )
)

(define-public (contribute (proposal-id uint) (amount uint))
    (let
        (
            (proposal (unwrap! (get-proposal proposal-id) err-not-found))
            (current-contribution (default-to { amount: u0 } 
                (get-contribution proposal-id tx-sender)))
        )
        (asserts! (is-eq (get status proposal) status-approved) err-proposal-not-approved)
        (asserts! (> amount u0) err-invalid-amount)
        
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        (map-set contributions
            { proposal-id: proposal-id, contributor: tx-sender }
            { amount: (+ (get amount current-contribution) amount) }
        )
        
        (let
            (
                (new-raised (+ (get funding-raised proposal) amount))
            )
            (map-set proposals
                { proposal-id: proposal-id }
                (merge proposal {
                    funding-raised: new-raised,
                    status: (if (>= new-raised (get funding-goal proposal))
                        status-funded
                        status-approved)
                })
            )
            (ok true)
        )
    )
)

(define-public (add-milestone 
    (proposal-id uint)
    (description (string-utf8 200))
    (amount uint)
)
    (let
        (
            (proposal (unwrap! (get-proposal proposal-id) err-not-found))
            (milestone-id (+ (get milestones-count proposal) u1))
        )
        (asserts! (is-eq tx-sender (get proposer proposal)) err-unauthorized)
        (asserts! (is-eq (get status proposal) status-approved) err-proposal-not-active)
        
        (map-set milestones
            { proposal-id: proposal-id, milestone-id: milestone-id }
            {
                description: description,
                amount: amount,
                completed: false,
                released: false
            }
        )
        
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { milestones-count: milestone-id })
        )
        
        (ok milestone-id)
    )
)

(define-public (complete-milestone (proposal-id uint) (milestone-id uint))
    (let
        (
            (proposal (unwrap! (get-proposal proposal-id) err-not-found))
            (milestone (unwrap! (get-milestone proposal-id milestone-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get proposer proposal)) err-unauthorized)
        (asserts! (is-eq (get status proposal) status-funded) err-proposal-not-approved)
        (asserts! (not (get completed milestone)) err-milestone-not-ready)
        
        (map-set milestones
            { proposal-id: proposal-id, milestone-id: milestone-id }
            (merge milestone { completed: true })
        )
        
        (ok true)
    )
)

(define-public (release-milestone-funds (proposal-id uint) (milestone-id uint))
    (let
        (
            (proposal (unwrap! (get-proposal proposal-id) err-not-found))
            (milestone (unwrap! (get-milestone proposal-id milestone-id) err-not-found))
        )
        (asserts! (get completed milestone) err-milestone-not-ready)
        (asserts! (not (get released milestone)) err-already-funded)
        
        (try! (as-contract (stx-transfer? 
            (get amount milestone)
            tx-sender
            (get proposer proposal)
        )))
        
        (map-set milestones
            { proposal-id: proposal-id, milestone-id: milestone-id }
            (merge milestone { released: true })
        )
        
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { 
                milestones-completed: (+ (get milestones-completed proposal) u1)
            })
        )
        
        (ok true)
    )
)

(define-public (update-min-voting-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set min-voting-period new-period)
        (ok true)
    )
)

(define-public (cancel-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (get-proposal proposal-id) err-not-found))
        )
        (asserts! (or 
            (is-eq tx-sender contract-owner)
            (is-eq tx-sender (get proposer proposal))
        ) err-unauthorized)
        
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { status: status-cancelled })
        )
        (ok true)
    )
)