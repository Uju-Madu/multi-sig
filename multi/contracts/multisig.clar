;; Multi-Signature Escrow Service with Enhanced Security
;; Requires multiple signatories for fund release and dispute resolution

(define-constant CONTRACT_ADMIN tx-sender)
(define-constant ERR_ADMIN_ONLY (err u400))
(define-constant ERR_UNAUTHORIZED_SIGNER (err u401))
(define-constant ERR_ESCROW_NOT_FOUND (err u402))
(define-constant ERR_INSUFFICIENT_BALANCE (err u403))
(define-constant ERR_INVALID_AMOUNT (err u404))
(define-constant ERR_ALREADY_FUNDED (err u405))
(define-constant ERR_NOT_FUNDED (err u406))
(define-constant ERR_EXPIRED (err u407))
(define-constant ERR_NOT_EXPIRED (err u408))
(define-constant ERR_ALREADY_RELEASED (err u409))
(define-constant ERR_DISPUTE_ACTIVE (err u410))
(define-constant ERR_NO_DISPUTE (err u411))
(define-constant ERR_INVALID_SIGNER (err u412))
(define-constant ERR_SERVICE_LOCKED (err u413))
(define-constant ERR_INSUFFICIENT_SIGNATURES (err u414))
(define-constant ERR_DUPLICATE_SIGNATURE (err u415))
(define-constant ERR_INVALID_DESCRIPTION (err u416))
(define-constant ERR_INVALID_REASON (err u417))

;; Escrow states
(define-constant STATE_CREATED u1)
(define-constant STATE_FUNDED u2)
(define-constant STATE_RELEASED u3)
(define-constant STATE_REFUNDED u4)
(define-constant STATE_DISPUTED u5)
(define-constant STATE_RESOLVED u6)

;; Configuration constants
(define-constant MAX_DURATION u52560)
(define-constant MIN_DURATION u144)
(define-constant DISPUTE_PERIOD u2016)
(define-constant SERVICE_FEE_BPS u100)
(define-constant REQUIRED_SIGNATURES u2)
(define-constant MAX_SIGNERS u5)
(define-constant DESC_MIN_LEN u5)
(define-constant DESC_MAX_LEN u200)
(define-constant REASON_MIN_LEN u10)

;; Service state variables
(define-data-var service-locked bool false)
(define-data-var next-escrow-id uint u1)
(define-data-var total-escrows uint u0)
(define-data-var total-volume uint u0)
(define-data-var fee-rate uint SERVICE_FEE_BPS)
(define-data-var collected-fees uint u0)

;; Multi-signature escrow data structure
(define-map escrows
  uint
  {
    buyer: principal,
    seller: principal,
    amount: uint,
    service-fee: uint,
    description: (string-ascii 200),
    state: uint,
    created-block: uint,
    expiry-block: uint,
    funded-block: (optional uint),
    released-block: (optional uint),
    dispute-started-block: (optional uint),
    dispute-deadline: (optional uint),
    required-sigs: uint,
    release-signatures: (list 5 principal),
    dispute-signatures: (list 5 principal)
  }
)

;; Dispute tracking
(define-map disputes
  uint
  {
    initiated-by: principal,
    reason: (string-ascii 300),
    evidence-buyer: (optional (string-ascii 500)),
    evidence-seller: (optional (string-ascii 500)),
    resolution: (optional uint),
    resolved-block: (optional uint)
  }
)

;; Authorized signers registry
(define-map authorized-signers
  principal
  {
    active: bool,
    joined-block: uint,
    signatures-count: uint
  }
)

;; User reputation tracking
(define-map user-reputation
  principal
  {
    escrows-count: uint,
    completed-count: uint,
    disputes-count: uint,
    reputation-score: uint
  }
)

;; Security: Check if service is locked
(define-private (is-service-locked)
  (var-get service-locked)
)

;; Security: Verify admin access
(define-private (is-admin)
  (is-eq tx-sender CONTRACT_ADMIN)
)

;; Security: Verify signer authorization
(define-private (is-authorized-signer (signer principal))
  (match (map-get? authorized-signers signer)
    signer-data (get active signer-data)
    false
  )
)

;; Optimization: Calculate service fee
(define-private (calculate-fee (amount uint))
  (/ (* amount (var-get fee-rate)) u10000)
)

;; Enhanced validation: Escrow parameters
(define-private (validate-escrow-params 
  (amount uint) 
  (expiry-block uint) 
  (description (string-ascii 200))
)
  (and
    (> amount u0)
    (<= amount u1000000000000)
    (> expiry-block stacks-block-height)
    (<= (- expiry-block stacks-block-height) MAX_DURATION)
    (>= (- expiry-block stacks-block-height) MIN_DURATION)
    (>= (len description) DESC_MIN_LEN)
    (<= (len description) DESC_MAX_LEN)
  )
)

;; Enhanced validation: Reason parameter
(define-private (validate-reason (reason (string-ascii 300)))
  (and
    (>= (len reason) REASON_MIN_LEN)
    (<= (len reason) u300)
  )
)

;; Security: Check if principal is escrow participant
(define-private (is-participant (escrow-id uint) (user principal))
  (match (map-get? escrows escrow-id)
    escrow
    (or 
      (is-eq user (get buyer escrow))
      (is-eq user (get seller escrow))
    )
    false
  )
)

;; Security: Check for duplicate signatures
(define-private (has-duplicate-sig (sigs (list 5 principal)) (signer principal))
  (is-some (index-of? sigs signer))
)

;; Public: Create escrow
(define-public (create-escrow
  (seller principal)
  (amount uint)
  (expiry-block uint)
  (description (string-ascii 200))
)
  (let (
    (escrow-id (var-get next-escrow-id))
    (service-fee (calculate-fee amount))
  )
    (begin
      (asserts! (not (is-service-locked)) ERR_SERVICE_LOCKED)
      (asserts! (validate-escrow-params amount expiry-block description) ERR_INVALID_AMOUNT)
      (asserts! (not (is-eq tx-sender seller)) ERR_UNAUTHORIZED_SIGNER)
      
      (map-set escrows escrow-id {
        buyer: tx-sender,
        seller: seller,
        amount: amount,
        service-fee: service-fee,
        description: description,
        state: STATE_CREATED,
        created-block: stacks-block-height,
        expiry-block: expiry-block,
        funded-block: none,
        released-block: none,
        dispute-started-block: none,
        dispute-deadline: none,
        required-sigs: REQUIRED_SIGNATURES,
        release-signatures: (list),
        dispute-signatures: (list)
      })
      
      (var-set next-escrow-id (+ escrow-id u1))
      (var-set total-escrows (+ (var-get total-escrows) u1))
      
      (print {
        action: "create-escrow",
        escrow-id: escrow-id,
        buyer: tx-sender,
        seller: seller,
        amount: amount
      })
      
      (ok escrow-id)
    )
  )
)

;; Public: Fund escrow
(define-public (fund-escrow (escrow-id uint))
  (let (
    (escrow (unwrap! (map-get? escrows escrow-id) ERR_ESCROW_NOT_FOUND))
  )
    (begin
      (asserts! (not (is-service-locked)) ERR_SERVICE_LOCKED)
      (asserts! (is-eq tx-sender (get buyer escrow)) ERR_UNAUTHORIZED_SIGNER)
      (asserts! (is-eq (get state escrow) STATE_CREATED) ERR_ALREADY_FUNDED)
      (asserts! (<= stacks-block-height (get expiry-block escrow)) ERR_EXPIRED)
      
      (let (
        (total-amount (+ (get amount escrow) (get service-fee escrow)))
      )
        (try! (stx-transfer? total-amount tx-sender (as-contract tx-sender)))
        
        (map-set escrows escrow-id 
          (merge escrow {
            state: STATE_FUNDED,
            funded-block: (some stacks-block-height)
          }))
        
        (var-set total-volume (+ (var-get total-volume) (get amount escrow)))
        
        (print {
          action: "fund-escrow",
          escrow-id: escrow-id,
          amount: (get amount escrow)
        })
        
        (ok true)
      )
    )
  )
)

;; Public: Sign release (multi-sig)
(define-public (sign-release (escrow-id uint))
  (let (
    (escrow (unwrap! (map-get? escrows escrow-id) ERR_ESCROW_NOT_FOUND))
  )
    (begin
      (asserts! (not (is-service-locked)) ERR_SERVICE_LOCKED)
      (asserts! (is-authorized-signer tx-sender) ERR_INVALID_SIGNER)
      (asserts! (is-eq (get state escrow) STATE_FUNDED) ERR_NOT_FUNDED)
      (asserts! (not (has-duplicate-sig (get release-signatures escrow) tx-sender)) ERR_DUPLICATE_SIGNATURE)
      
      (let (
        (updated-sigs (unwrap! (as-max-len? (append (get release-signatures escrow) tx-sender) u5) ERR_INSUFFICIENT_SIGNATURES))
      )
        (map-set escrows escrow-id 
          (merge escrow {
            release-signatures: updated-sigs
          }))
        
        (if (>= (len updated-sigs) (get required-sigs escrow))
          (begin
            (try! (as-contract (stx-transfer? (get amount escrow) tx-sender (get seller escrow))))
            (try! (as-contract (stx-transfer? (get service-fee escrow) tx-sender CONTRACT_ADMIN)))
            (var-set collected-fees (+ (var-get collected-fees) (get service-fee escrow)))
            
            (map-set escrows escrow-id 
              (merge escrow {
                state: STATE_RELEASED,
                released-block: (some stacks-block-height)
              }))
            
            (print {action: "release-funds", escrow-id: escrow-id})
          )
          (print {action: "sign-release", escrow-id: escrow-id, signer: tx-sender})
        )
        
        (ok true)
      )
    )
  )
)

;; Public: Initiate dispute
(define-public (initiate-dispute (escrow-id uint) (reason (string-ascii 300)))
  (let (
    (escrow (unwrap! (map-get? escrows escrow-id) ERR_ESCROW_NOT_FOUND))
  )
    (begin
      (asserts! (not (is-service-locked)) ERR_SERVICE_LOCKED)
      (asserts! (is-eq (get state escrow) STATE_FUNDED) ERR_NOT_FUNDED)
      (asserts! (is-participant escrow-id tx-sender) ERR_UNAUTHORIZED_SIGNER)
      (asserts! (is-none (get dispute-started-block escrow)) ERR_DISPUTE_ACTIVE)
      (asserts! (validate-reason reason) ERR_INVALID_REASON)
      
      (map-set disputes escrow-id {
        initiated-by: tx-sender,
        reason: reason,
        evidence-buyer: none,
        evidence-seller: none,
        resolution: none,
        resolved-block: none
      })
      
      (map-set escrows escrow-id 
        (merge escrow {
          state: STATE_DISPUTED,
          dispute-started-block: (some stacks-block-height),
          dispute-deadline: (some (+ stacks-block-height DISPUTE_PERIOD))
        }))
      
      (print {action: "initiate-dispute", escrow-id: escrow-id})
      (ok true)
    )
  )
)

;; Admin: Register signer
(define-public (register-signer (signer principal))
  (begin
    (asserts! (is-admin) ERR_ADMIN_ONLY)
    (asserts! (not (is-eq signer CONTRACT_ADMIN)) ERR_INVALID_SIGNER)
    
    (map-set authorized-signers signer {
      active: true,
      joined-block: stacks-block-height,
      signatures-count: u0
    })
    
    (print {action: "register-signer", signer: signer})
    (ok true)
  )
)

;; Admin: Lock service
(define-public (lock-service)
  (begin
    (asserts! (is-admin) ERR_ADMIN_ONLY)
    (var-set service-locked true)
    (print {action: "lock-service"})
    (ok true)
  )
)

;; Admin: Unlock service
(define-public (unlock-service)
  (begin
    (asserts! (is-admin) ERR_ADMIN_ONLY)
    (var-set service-locked false)
    (print {action: "unlock-service"})
    (ok true)
  )
)

;; Read-only: Get escrow
(define-read-only (get-escrow (escrow-id uint))
  (map-get? escrows escrow-id)
)

;; Read-only: Get dispute
(define-read-only (get-dispute (escrow-id uint))
  (map-get? disputes escrow-id)
)

;; Read-only: Get service stats
(define-read-only (get-service-stats)
  {
    total-escrows: (var-get total-escrows),
    total-volume: (var-get total-volume),
    collected-fees: (var-get collected-fees),
    is-locked: (is-service-locked)
  }
)
