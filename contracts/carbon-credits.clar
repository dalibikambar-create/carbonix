;; Carbonix Carbon Credits Contract
;; A smart contract for tokenized carbon credits (CCT)
;; Each token represents 1 metric ton of CO2 equivalent carbon offset

;; Contract owner/admin
(define-constant CONTRACT_OWNER tx-sender)

;; Error constants
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_INSUFFICIENT_BALANCE (err u101))
(define-constant ERR_INVALID_AMOUNT (err u102))
(define-constant ERR_TRANSFER_FAILED (err u103))
(define-constant ERR_INVALID_RECIPIENT (err u104))
(define-constant ERR_PROJECT_NOT_FOUND (err u105))
(define-constant ERR_PROJECT_NOT_VERIFIED (err u106))
(define-constant ERR_INSUFFICIENT_PROJECT_CREDITS (err u107))

;; Data variables
(define-data-var total-supply uint u0)
(define-data-var total-burned uint u0)
(define-data-var contract-admin principal tx-sender)

;; Maps for token balances and allowances
(define-map balances principal uint)
(define-map allowances { owner: principal, spender: principal } uint)

;; Project data for minting validation
(define-map projects
  { project-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 50),
    methodology: (string-ascii 100),
    total-credits: uint,
    issued-credits: uint,
    verified: bool
  }
)

;; Minting history tracking
(define-map mint-history
  { recipient: principal, project-id: uint, timestamp: uint }
  { amount: uint, block-height: uint }
)

;; Burn history for transparency
(define-map burn-history
  { burner: principal, timestamp: uint }
  { amount: uint, block-height: uint, reason: (string-ascii 200) }
)

;; Token metadata
(define-read-only (get-name)
  (ok "Carbonix Carbon Credit Token")
)

(define-read-only (get-symbol)
  (ok "CCT")
)

(define-read-only (get-decimals)
  (ok u0) ;; Whole tokens only (metric tons)
)

(define-read-only (get-total-supply)
  (ok (var-get total-supply))
)

(define-read-only (get-total-burned)
  (ok (var-get total-burned))
)

(define-read-only (get-circulating-supply)
  (ok (- (var-get total-supply) (var-get total-burned)))
)

;; Balance functions
(define-read-only (balance-of (account principal))
  (ok (default-to u0 (map-get? balances account)))
)

(define-read-only (allowance (owner principal) (spender principal))
  (ok (default-to u0 (map-get? allowances { owner: owner, spender: spender })))
)

;; Admin functions
(define-public (set-contract-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_NOT_AUTHORIZED)
    (var-set contract-admin new-admin)
    (ok true)
  )
)

(define-read-only (get-contract-admin)
  (ok (var-get contract-admin))
)

;; Project management functions
(define-public (register-project (project-id uint) (name (string-ascii 100)) (location (string-ascii 50)) (methodology (string-ascii 100)) (total-credits uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_NOT_AUTHORIZED)
    (asserts! (> total-credits u0) ERR_INVALID_AMOUNT)
    (map-set projects
      { project-id: project-id }
      {
        name: name,
        location: location,
        methodology: methodology,
        total-credits: total-credits,
        issued-credits: u0,
        verified: false
      }
    )
    (ok project-id)
  )
)

(define-public (verify-project (project-id uint))
  (let ((project (unwrap! (map-get? projects { project-id: project-id }) ERR_PROJECT_NOT_FOUND)))
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_NOT_AUTHORIZED)
    (map-set projects
      { project-id: project-id }
      (merge project { verified: true })
    )
    (ok true)
  )
)

(define-read-only (get-project (project-id uint))
  (ok (map-get? projects { project-id: project-id }))
)

;; Minting function - only admin can mint from verified projects
(define-public (mint-credits (recipient principal) (amount uint) (project-id uint))
  (let (
    (project (unwrap! (map-get? projects { project-id: project-id }) ERR_PROJECT_NOT_FOUND))
    (current-balance (default-to u0 (map-get? balances recipient)))
    (remaining-credits (- (get total-credits project) (get issued-credits project)))
  )
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_NOT_AUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (get verified project) ERR_PROJECT_NOT_VERIFIED)
    (asserts! (>= remaining-credits amount) ERR_INSUFFICIENT_PROJECT_CREDITS)
    
    ;; Update recipient balance
    (map-set balances recipient (+ current-balance amount))
    
    ;; Update total supply
    (var-set total-supply (+ (var-get total-supply) amount))
    
    ;; Update project issued credits
    (map-set projects
      { project-id: project-id }
      (merge project { issued-credits: (+ (get issued-credits project) amount) })
    )
    
    ;; Record minting history
    (map-set mint-history
      { recipient: recipient, project-id: project-id, timestamp: stacks-block-height }
      { amount: amount, block-height: stacks-block-height }
    )
    
    (ok amount)
  )
)

;; Transfer function
(define-public (transfer (amount uint) (sender principal) (recipient principal))
  (let (
    (sender-balance (default-to u0 (map-get? balances sender)))
    (recipient-balance (default-to u0 (map-get? balances recipient)))
  )
    (asserts! (is-eq tx-sender sender) ERR_NOT_AUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (>= sender-balance amount) ERR_INSUFFICIENT_BALANCE)
    (asserts! (not (is-eq sender recipient)) ERR_INVALID_RECIPIENT)
    
    ;; Update balances
    (map-set balances sender (- sender-balance amount))
    (map-set balances recipient (+ recipient-balance amount))
    
    (ok amount)
  )
)

;; Approve allowance
(define-public (approve (spender principal) (amount uint))
  (begin
    (map-set allowances
      { owner: tx-sender, spender: spender }
      amount
    )
    (ok amount)
  )
)

;; Transfer from allowance
(define-public (transfer-from (amount uint) (owner principal) (recipient principal))
  (let (
    (owner-balance (default-to u0 (map-get? balances owner)))
    (recipient-balance (default-to u0 (map-get? balances recipient)))
    (current-allowance (default-to u0 (map-get? allowances { owner: owner, spender: tx-sender })))
  )
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (>= owner-balance amount) ERR_INSUFFICIENT_BALANCE)
    (asserts! (>= current-allowance amount) ERR_NOT_AUTHORIZED)
    (asserts! (not (is-eq owner recipient)) ERR_INVALID_RECIPIENT)
    
    ;; Update balances
    (map-set balances owner (- owner-balance amount))
    (map-set balances recipient (+ recipient-balance amount))
    
    ;; Update allowance
    (map-set allowances
      { owner: owner, spender: tx-sender }
      (- current-allowance amount)
    )
    
    (ok amount)
  )
)

;; Burn credits to claim carbon offset
(define-public (burn-credits (amount uint) (reason (string-ascii 200)))
  (let (
    (current-balance (default-to u0 (map-get? balances tx-sender)))
  )
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (>= current-balance amount) ERR_INSUFFICIENT_BALANCE)
    
    ;; Update sender balance
    (map-set balances tx-sender (- current-balance amount))
    
    ;; Update total burned
    (var-set total-burned (+ (var-get total-burned) amount))
    
    ;; Record burn history
    (map-set burn-history
      { burner: tx-sender, timestamp: stacks-block-height }
      { amount: amount, block-height: stacks-block-height, reason: reason }
    )
    
    (ok amount)
  )
)

;; Query functions for transparency
(define-read-only (get-mint-history (recipient principal) (project-id uint) (timestamp uint))
  (ok (map-get? mint-history { recipient: recipient, project-id: project-id, timestamp: timestamp }))
)

(define-read-only (get-burn-history (burner principal) (timestamp uint))
  (ok (map-get? burn-history { burner: burner, timestamp: timestamp }))
)

;; Helper function to check if project has remaining credits
(define-read-only (get-project-remaining-credits (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok (- (get total-credits project) (get issued-credits project)))
    ERR_PROJECT_NOT_FOUND
  )
)

;; Get project statistics
(define-read-only (get-project-stats (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok {
      total-credits: (get total-credits project),
      issued-credits: (get issued-credits project),
      remaining-credits: (- (get total-credits project) (get issued-credits project)),
      verified: (get verified project)
    })
    ERR_PROJECT_NOT_FOUND
  )
)

;; title: carbon-credits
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

