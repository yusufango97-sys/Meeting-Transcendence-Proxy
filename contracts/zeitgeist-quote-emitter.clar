;; Zeitgeist Quote Emitter Contract
;; Injects calibrated insights like 'let's zoom out' when attention dips

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))

;; Data Variables
(define-data-var quote-counter uint u0)
(define-data-var deployment-counter uint u0)
(define-data-var total-effectiveness-score uint u0)

;; Data Maps

;; Store quotes with metadata
(define-map quotes
  { quote-id: uint }
  {
    content: (string-ascii 256),
    category: (string-ascii 50),
    effectiveness-score: uint,
    usage-count: uint,
    created-by: principal,
    is-active: bool
  }
)

;; Track engagement metrics
(define-map engagement-metrics
  { session-id: uint }
  {
    attention-level: uint,
    participant-count: uint,
    duration-minutes: uint,
    quotes-deployed: uint,
    session-owner: principal
  }
)

;; Quote deployment history
(define-map deployment-history
  { deployment-id: uint }
  {
    quote-id: uint,
    session-id: uint,
    timestamp: uint,
    attention-before: uint,
    attention-after: uint,
    deployer: principal
  }
)

;; Category effectiveness tracking
(define-map category-stats
  { category: (string-ascii 50) }
  {
    total-deployments: uint,
    average-effectiveness: uint,
    last-updated: uint
  }
)

;; User quote library
(define-map user-quotes
  { user: principal, quote-id: uint }
  { favorited: bool }
)

;; Read-only functions

(define-read-only (get-quote (quote-id uint))
  (map-get? quotes { quote-id: quote-id })
)

(define-read-only (get-engagement-metrics (session-id uint))
  (map-get? engagement-metrics { session-id: session-id })
)

(define-read-only (get-deployment (deployment-id uint))
  (map-get? deployment-history { deployment-id: deployment-id })
)

(define-read-only (get-category-stats (category (string-ascii 50)))
  (map-get? category-stats { category: category })
)

(define-read-only (get-quote-counter)
  (ok (var-get quote-counter))
)

(define-read-only (get-deployment-counter)
  (ok (var-get deployment-counter))
)

(define-read-only (get-total-effectiveness)
  (ok (var-get total-effectiveness-score))
)

(define-read-only (is-quote-favorited (user principal) (quote-id uint))
  (match (map-get? user-quotes { user: user, quote-id: quote-id })
    entry (ok (get favorited entry))
    (ok false)
  )
)

;; Calculate effectiveness improvement
(define-read-only (calculate-effectiveness-improvement (deployment-id uint))
  (match (map-get? deployment-history { deployment-id: deployment-id })
    deployment
      (let
        (
          (before (get attention-before deployment))
          (after (get attention-after deployment))
        )
        (if (> after before)
          (ok (- after before))
          (ok u0)
        )
      )
    err-not-found
  )
)

;; Public functions

;; Register a new quote
(define-public (register-quote (content (string-ascii 256)) (category (string-ascii 50)))
  (let
    (
      (new-id (+ (var-get quote-counter) u1))
    )
    (asserts! (> (len content) u0) err-invalid-input)
    (asserts! (> (len category) u0) err-invalid-input)
    (asserts! (is-none (map-get? quotes { quote-id: new-id })) err-already-exists)
    
    (map-set quotes
      { quote-id: new-id }
      {
        content: content,
        category: category,
        effectiveness-score: u0,
        usage-count: u0,
        created-by: tx-sender,
        is-active: true
      }
    )
    
    (var-set quote-counter new-id)
    (ok new-id)
  )
)

;; Create engagement session
(define-public (create-engagement-session 
    (session-id uint) 
    (participant-count uint) 
    (initial-attention uint))
  (begin
    (asserts! (> participant-count u0) err-invalid-input)
    (asserts! (<= initial-attention u100) err-invalid-input)
    (asserts! (is-none (map-get? engagement-metrics { session-id: session-id })) err-already-exists)
    
    (map-set engagement-metrics
      { session-id: session-id }
      {
        attention-level: initial-attention,
        participant-count: participant-count,
        duration-minutes: u0,
        quotes-deployed: u0,
        session-owner: tx-sender
      }
    )
    (ok true)
  )
)

;; Deploy a quote during a session
(define-public (deploy-quote 
    (quote-id uint) 
    (session-id uint) 
    (current-attention uint)
    (timestamp uint))
  (let
    (
      (quote (unwrap! (map-get? quotes { quote-id: quote-id }) err-not-found))
      (session (unwrap! (map-get? engagement-metrics { session-id: session-id }) err-not-found))
      (deployment-id (+ (var-get deployment-counter) u1))
      (prev-attention (get attention-level session))
    )
    (asserts! (get is-active quote) err-invalid-input)
    (asserts! (<= current-attention u100) err-invalid-input)
    
    ;; Record deployment
    (map-set deployment-history
      { deployment-id: deployment-id }
      {
        quote-id: quote-id,
        session-id: session-id,
        timestamp: timestamp,
        attention-before: prev-attention,
        attention-after: current-attention,
        deployer: tx-sender
      }
    )
    
    ;; Update quote usage
    (map-set quotes
      { quote-id: quote-id }
      (merge quote { usage-count: (+ (get usage-count quote) u1) })
    )
    
    ;; Update session
    (map-set engagement-metrics
      { session-id: session-id }
      (merge session 
        { 
          attention-level: current-attention,
          quotes-deployed: (+ (get quotes-deployed session) u1)
        }
      )
    )
    
    (var-set deployment-counter deployment-id)
    (ok deployment-id)
  )
)

;; Update quote effectiveness score
(define-public (update-effectiveness (quote-id uint) (new-score uint))
  (let
    (
      (quote (unwrap! (map-get? quotes { quote-id: quote-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get created-by quote)) err-unauthorized)
    (asserts! (<= new-score u100) err-invalid-input)
    
    (map-set quotes
      { quote-id: quote-id }
      (merge quote { effectiveness-score: new-score })
    )
    
    (var-set total-effectiveness-score 
      (+ (var-get total-effectiveness-score) new-score)
    )
    (ok true)
  )
)

;; Toggle quote active status
(define-public (toggle-quote-status (quote-id uint))
  (let
    (
      (quote (unwrap! (map-get? quotes { quote-id: quote-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get created-by quote)) err-unauthorized)
    
    (map-set quotes
      { quote-id: quote-id }
      (merge quote { is-active: (not (get is-active quote)) })
    )
    (ok true)
  )
)

;; Update session duration
(define-public (update-session-duration (session-id uint) (duration uint))
  (let
    (
      (session (unwrap! (map-get? engagement-metrics { session-id: session-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get session-owner session)) err-unauthorized)
    
    (map-set engagement-metrics
      { session-id: session-id }
      (merge session { duration-minutes: duration })
    )
    (ok true)
  )
)

;; Favorite a quote
(define-public (favorite-quote (quote-id uint))
  (begin
    (asserts! (is-some (map-get? quotes { quote-id: quote-id })) err-not-found)
    
    (map-set user-quotes
      { user: tx-sender, quote-id: quote-id }
      { favorited: true }
    )
    (ok true)
  )
)

;; Update category statistics
(define-public (update-category-stats 
    (category (string-ascii 50))
    (deployments uint)
    (effectiveness uint)
    (block-time uint))
  (begin
    (asserts! (> (len category) u0) err-invalid-input)
    (asserts! (<= effectiveness u100) err-invalid-input)
    
    (map-set category-stats
      { category: category }
      {
        total-deployments: deployments,
        average-effectiveness: effectiveness,
        last-updated: block-time
      }
    )
    (ok true)
  )
)

;; title: zeitgeist-quote-emitter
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

