;; Freelance Escrow System
;; Platform for milestone-based payments with work verification and reputation scoring

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-invalid-milestone (err u104))
(define-constant err-already-funded (err u105))
(define-constant err-not-funded (err u106))
(define-constant err-already-submitted (err u107))
(define-constant err-not-submitted (err u108))
(define-constant err-already-approved (err u109))
(define-constant err-invalid-status (err u110))
(define-constant err-project-completed (err u111))
(define-constant err-deadline-passed (err u112))
(define-constant err-invalid-rating (err u113))

;; Data Variables
(define-data-var project-nonce uint u0)

;; Project status
(define-constant status-created u1)
(define-constant status-funded u2)
(define-constant status-in-progress u3)
(define-constant status-completed u4)
(define-constant status-disputed u5)
(define-constant status-cancelled u6)

;; Milestone status
(define-constant milestone-pending u1)
(define-constant milestone-submitted u2)
(define-constant milestone-approved u3)
(define-constant milestone-rejected u4)

;; Data Maps

;; Project information
(define-map projects
    uint
    {
        client: principal,
        freelancer: principal,
        total-amount: uint,
        status: uint,
        created-at: uint,
        deadline: uint,
        milestone-count: uint,
        completed-milestones: uint,
        description: (string-ascii 256),
        dispute-reason: (optional (string-ascii 256))
    }
)

;; Milestone tracking
(define-map milestones
    { project-id: uint, milestone-id: uint }
    {
        description: (string-ascii 256),
        amount: uint,
        status: uint,
        submitted-at: (optional uint),
        approved-at: (optional uint),
        deliverable-hash: (optional (string-ascii 64))
    }
)

;; Project balances
(define-map project-balances
    uint
    uint
)

;; Reputation scores
(define-map reputation
    principal
    {
        total-projects: uint,
        completed-projects: uint,
        total-earned: uint,
        total-spent: uint,
        average-rating: uint,
        rating-count: uint
    }
)

;; Ratings given
(define-map ratings
    { project-id: uint, rater: principal }
    { rating: uint, comment: (optional (string-ascii 256)) }
)

;; Read-only functions

(define-read-only (get-project (project-id uint))
    (map-get? projects project-id)
)

(define-read-only (get-milestone (project-id uint) (milestone-id uint))
    (map-get? milestones { project-id: project-id, milestone-id: milestone-id })
)

(define-read-only (get-project-balance (project-id uint))
    (default-to u0 (map-get? project-balances project-id))
)

(define-read-only (get-reputation (user principal))
    (default-to 
        { total-projects: u0, completed-projects: u0, total-earned: u0, total-spent: u0, average-rating: u0, rating-count: u0 }
        (map-get? reputation user)
    )
)

(define-read-only (get-rating (project-id uint) (rater principal))
    (map-get? ratings { project-id: project-id, rater: rater })
)

(define-read-only (get-current-nonce)
    (var-get project-nonce)
)

;; Private functions

(define-private (increment-nonce)
    (let ((current-nonce (var-get project-nonce)))
        (var-set project-nonce (+ current-nonce u1))
        current-nonce
    )
)

;; Public functions

;; Create a new project with milestones
(define-public (create-project
    (freelancer principal)
    (total-amount uint)
    (deadline uint)
    (description (string-ascii 256))
    (milestone-descriptions (list 10 (string-ascii 256)))
    (milestone-amounts (list 10 uint))
)
    (let
        (
            (project-id (increment-nonce))
            (current-height stacks-block-height)
            (milestone-count (len milestone-descriptions))
        )
        (asserts! (> total-amount u0) err-invalid-amount)
        (asserts! (> deadline current-height) err-deadline-passed)
        (asserts! (> milestone-count u0) err-invalid-milestone)
        (asserts! (is-eq milestone-count (len milestone-amounts)) err-invalid-milestone)
        
        ;; Create project
        (map-set projects project-id {
            client: tx-sender,
            freelancer: freelancer,
            total-amount: total-amount,
            status: status-created,
            created-at: current-height,
            deadline: deadline,
            milestone-count: milestone-count,
            completed-milestones: u0,
            description: description,
            dispute-reason: none
        })
        
        ;; Initialize balance
        (map-set project-balances project-id u0)
        
        ;; Create milestones
        (fold create-milestone-fold
            (zip milestone-descriptions milestone-amounts)
            { project-id: project-id, index: u0 }
        )
        
        (ok project-id)
    )
)

;; Helper to create milestones
(define-private (create-milestone-fold 
    (data { desc: (string-ascii 256), amt: uint })
    (state { project-id: uint, index: uint })
)
    (begin
        (map-set milestones
            { project-id: (get project-id state), milestone-id: (get index state) }
            {
                description: (get desc data),
                amount: (get amt data),
                status: milestone-pending,
                submitted-at: none,
                approved-at: none,
                deliverable-hash: none
            }
        )
        { project-id: (get project-id state), index: (+ (get index state) u1) }
    )
)

;; Helper to zip two lists
(define-private (zip (list1 (list 10 (string-ascii 256))) (list2 (list 10 uint)))
    (map make-tuple list1 list2)
)

(define-private (make-tuple (desc (string-ascii 256)) (amt uint))
    { desc: desc, amt: amt }
)

;; Fund the project
(define-public (fund-project (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) err-not-found))
        )
        (asserts! (is-eq (get client project) tx-sender) err-unauthorized)
        (asserts! (is-eq (get status project) status-created) err-already-funded)
        
        ;; Transfer funds
        (try! (stx-transfer? (get total-amount project) tx-sender (as-contract tx-sender)))
        
        ;; Update project and balance
        (map-set projects project-id (merge project { status: status-funded }))
        (map-set project-balances project-id (get total-amount project))
        
        (ok true)
    )
)

;; Submit milestone deliverable
(define-public (submit-milestone
    (project-id uint)
    (milestone-id uint)
    (deliverable-hash (string-ascii 64))
)
    (let
        (
            (project (unwrap! (map-get? projects project-id) err-not-found))
            (milestone (unwrap! (map-get? milestones { project-id: project-id, milestone-id: milestone-id }) err-not-found))
        )
        (asserts! (is-eq (get freelancer project) tx-sender) err-unauthorized)
        (asserts! (is-eq (get status project) status-funded) err-not-funded)
        (asserts! (is-eq (get status milestone) milestone-pending) err-already-submitted)
        
        ;; Update milestone
        (map-set milestones
            { project-id: project-id, milestone-id: milestone-id }
            (merge milestone {
                status: milestone-submitted,
                submitted-at: (some stacks-block-height),
                deliverable-hash: (some deliverable-hash)
            })
        )
        
        (ok true)
    )
)

;; Approve milestone and release payment
(define-public (approve-milestone
    (project-id uint)
    (milestone-id uint)
)
    (let
        (
            (project (unwrap! (map-get? projects project-id) err-not-found))
            (milestone (unwrap! (map-get? milestones { project-id: project-id, milestone-id: milestone-id }) err-not-found))
            (balance (get-project-balance project-id))
            (payment-amount (get amount milestone))
        )
        (asserts! (is-eq (get client project) tx-sender) err-unauthorized)
        (asserts! (is-eq (get status milestone) milestone-submitted) err-not-submitted)
        (asserts! (>= balance payment-amount) err-invalid-amount)
        
        ;; Transfer payment to freelancer
        (try! (as-contract (stx-transfer? payment-amount tx-sender (get freelancer project))))
        
        ;; Update milestone
        (map-set milestones
            { project-id: project-id, milestone-id: milestone-id }
            (merge milestone {
                status: milestone-approved,
                approved-at: (some stacks-block-height)
            })
        )
        
        ;; Update project balance and completion count
        (map-set project-balances project-id (- balance payment-amount))
        (let ((new-completed (+ (get completed-milestones project) u1)))
            (map-set projects project-id
                (merge project {
                    completed-milestones: new-completed,
                    status: (if (is-eq new-completed (get milestone-count project))
                        status-completed
                        status-funded
                    )
                })
            )
        )
        
        (ok true)
    )
)

;; Reject milestone submission
(define-public (reject-milestone
    (project-id uint)
    (milestone-id uint)
    (reason (string-ascii 256))
)
    (let
        (
            (project (unwrap! (map-get? projects project-id) err-not-found))
            (milestone (unwrap! (map-get? milestones { project-id: project-id, milestone-id: milestone-id }) err-not-found))
        )
        (asserts! (is-eq (get client project) tx-sender) err-unauthorized)
        (asserts! (is-eq (get status milestone) milestone-submitted) err-not-submitted)
        
        ;; Update milestone to rejected status
        (map-set milestones
            { project-id: project-id, milestone-id: milestone-id }
            (merge milestone {
                status: milestone-rejected
            })
        )
        
        (ok true)
    )
)

;; File dispute
(define-public (file-dispute (project-id uint) (reason (string-ascii 256)))
    (let
        (
            (project (unwrap! (map-get? projects project-id) err-not-found))
        )
        (asserts! (or
            (is-eq (get client project) tx-sender)
            (is-eq (get freelancer project) tx-sender)
        ) err-unauthorized)
        (asserts! (is-eq (get status project) status-funded) err-invalid-status)
        
        ;; Update project status
        (map-set projects project-id
            (merge project {
                status: status-disputed,
                dispute-reason: (some reason)
            })
        )
        
        (ok true)
    )
)

;; Resolve dispute (owner only)
(define-public (resolve-dispute
    (project-id uint)
    (release-to-freelancer bool)
    (amount uint)
)
    (let
        (
            (project (unwrap! (map-get? projects project-id) err-not-found))
            (balance (get-project-balance project-id))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-eq (get status project) status-disputed) err-invalid-status)
        (asserts! (<= amount balance) err-invalid-amount)
        
        (if release-to-freelancer
            ;; Pay freelancer
            (try! (as-contract (stx-transfer? amount tx-sender (get freelancer project))))
            ;; Refund client
            (try! (as-contract (stx-transfer? amount tx-sender (get client project))))
        )
        
        ;; Update balance and status
        (map-set project-balances project-id (- balance amount))
        (map-set projects project-id
            (merge project { status: status-completed })
        )
        
        (ok true)
    )
)

;; Rate counterparty
(define-public (rate-user
    (project-id uint)
    (rating uint)
    (comment (optional (string-ascii 256)))
)
    (let
        (
            (project (unwrap! (map-get? projects project-id) err-not-found))
            (is-client (is-eq tx-sender (get client project)))
            (is-freelancer (is-eq tx-sender (get freelancer project)))
            (rated-user (if is-client (get freelancer project) (get client project)))
        )
        (asserts! (or is-client is-freelancer) err-unauthorized)
        (asserts! (is-eq (get status project) status-completed) err-project-completed)
        (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
        
        ;; Store rating
        (map-set ratings
            { project-id: project-id, rater: tx-sender }
            { rating: rating, comment: comment }
        )
        
        ;; Update reputation
        (let
            (
                (current-rep (get-reputation rated-user))
                (new-rating-count (+ (get rating-count current-rep) u1))
                (new-total (+ (* (get average-rating current-rep) (get rating-count current-rep)) rating))
                (new-average (/ new-total new-rating-count))
            )
            (map-set reputation rated-user
                (merge current-rep {
                    average-rating: new-average,
                    rating-count: new-rating-count
                })
            )
        )
        
        (ok true)
    )
)

;; Cancel project (before funding)
(define-public (cancel-project (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) err-not-found))
        )
        (asserts! (is-eq (get client project) tx-sender) err-unauthorized)
        (asserts! (is-eq (get status project) status-created) err-already-funded)
        
        (map-set projects project-id (merge project { status: status-cancelled }))
        (ok true)
    )
)

