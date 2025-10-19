;; sBTC Liquid Staking Derivative Contract
;; Robust implementation with full feature set

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-INVALID-AMOUNT (err u400))
(define-constant ERR-INSUFFICIENT-BALANCE (err u402))
(define-constant ERR-INVALID-OPERATION (err u403))
(define-constant ERR-ALREADY-INITIALIZED (err u404))

;; Data Variables
(define-data-var total-staked uint u0)
(define-data-var total-rewards uint u0)
(define-data-var reward-rate uint u500) ;; 5% in basis points
(define-data-var is-initialized bool false)
(define-data-var last-reward-block uint u0)

;; Maps for user data
(define-map user-stakes principal uint)
(define-map user-rewards principal uint)
(define-map user-last-claim principal uint)

;; SIP-010 Token Metadata
(define-fungible-token sBTC)

;; Initialize contract
(define-public (initialize)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (not (var-get is-initialized)) ERR-ALREADY-INITIALIZED)
    (var-set is-initialized true)
    (var-set last-reward-block block-height)
    (ok true)
  )
)

;; Stake BTC and receive sBTC
(define-public (stake (amount uint))
  (begin
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (var-get is-initialized) ERR-INVALID-OPERATION)
    
    ;; Update user stake
    (map-set user-stakes tx-sender 
      (+ (default-to u0 (map-get? user-stakes tx-sender)) amount))
    
    ;; Update total staked
    (var-set total-staked (+ (var-get total-staked) amount))
    
    ;; Initialize last claim block
    (map-set user-last-claim tx-sender block-height)
    
    ;; Mint sBTC tokens (1:1 ratio)
    (ft-mint? sBTC amount tx-sender)
  )
)

;; Unstake sBTC and receive BTC
(define-public (unstake (amount uint))
  (begin
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (var-get is-initialized) ERR-INVALID-OPERATION)
    
    ;; Check user balance
    (let ((user-balance (default-to u0 (map-get? user-stakes tx-sender))))
      (asserts! (>= user-balance amount) ERR-INSUFFICIENT-BALANCE)
      
      ;; Claim pending rewards first
      (try! (claim-rewards))
      
      ;; Update user stake
      (map-set user-stakes tx-sender (- user-balance amount))
      
      ;; Update total staked
      (var-set total-staked (- (var-get total-staked) amount))
      
      ;; Burn sBTC tokens
      (ft-burn? sBTC amount tx-sender)
    )
  )
)

;; Calculate pending rewards for user
(define-read-only (get-pending-rewards (user principal))
  (let (
    (user-stake (default-to u0 (map-get? user-stakes user)))
    (last-claim (default-to u0 (map-get? user-last-claim user)))
    (blocks-elapsed (- block-height last-claim))
    (reward-rate-val (var-get reward-rate))
  )
    (if (> user-stake u0)
      (/ (* user-stake reward-rate-val blocks-elapsed) u1000000)
      u0
    )
  )
)

;; Claim accumulated rewards
(define-public (claim-rewards)
  (begin
    (asserts! (var-get is-initialized) ERR-INVALID-OPERATION)
    
    (let ((pending (get-pending-rewards tx-sender)))
      (asserts! (> pending u0) ERR-INVALID-AMOUNT)
      
      ;; Update user rewards
      (map-set user-rewards tx-sender 
        (+ (default-to u0 (map-get? user-rewards tx-sender)) pending))
      
      ;; Update total rewards
      (var-set total-rewards (+ (var-get total-rewards) pending))
      
      ;; Reset last claim block
      (map-set user-last-claim tx-sender block-height)
      
      ;; Mint reward tokens
      (ft-mint? sBTC pending tx-sender)
    )
  )
)

;; Update reward rate (owner only)
(define-public (set-reward-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (<= new-rate u10000) ERR-INVALID-AMOUNT)
    (var-set reward-rate new-rate)
    (ok true)
  )
)

;; Get user stake balance
(define-read-only (get-user-stake (user principal))
  (default-to u0 (map-get? user-stakes user))
)

;; Get user claimed rewards
(define-read-only (get-user-rewards (user principal))
  (default-to u0 (map-get? user-rewards user))
)

;; Get total staked amount
(define-read-only (get-total-staked)
  (var-get total-staked)
)

;; Get total rewards distributed
(define-read-only (get-total-rewards)
  (var-get total-rewards)
)

;; Get current reward rate
(define-read-only (get-reward-rate)
  (var-get reward-rate)
)

;; Get contract status
(define-read-only (get-contract-status)
  {
    total-staked: (var-get total-staked),
    total-rewards: (var-get total-rewards),
    reward-rate: (var-get reward-rate),
    is-initialized: (var-get is-initialized),
    current-block: block-height
  }
)

;; SIP-010 Token Functions
(define-read-only (get-balance (account principal))
  (ft-get-balance sBTC account)
)

(define-read-only (get-total-supply)
  (ft-get-supply sBTC)
)

(define-public (transfer (amount uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) ERR-UNAUTHORIZED)
    (ft-transfer? sBTC amount sender recipient)
  )
)
