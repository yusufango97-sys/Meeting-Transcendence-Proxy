;; Action Item Distiller Contract
;; Extracts next steps from hour-long meanders with 92% confidence

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-invalid-status (err u205))

;; Priority levels
(define-constant priority-low u1)
(define-constant priority-medium u2)
(define-constant priority-high u3)
(define-constant priority-critical u4)

;; Status types
(define-constant status-pending u1)
(define-constant status-in-progress u2)
(define-constant status-completed u3)
(define-constant status-blocked u4)

;; Data Variables
(define-data-var action-item-counter uint u0)
(define-data-var meeting-counter uint u0)
(define-data-var total-confidence-score uint u0)
(define-data-var completed-items-count uint u0)

;; Data Maps

;; Store action items
(define-map action-items
  { item-id: uint }
  {
    description: (string-ascii 256),
    meeting-id: uint,
    assigned-to: principal,
    priority: uint,
    status: uint,
    confidence-score: uint,
    deadline: uint,
    created-by: principal,
    created-at: uint
  }
)

;; Meeting records
(define-map meetings
  { meeting-id: uint }
  {
    title: (string-ascii 128),
    duration-minutes: uint,
    participant-count: uint,
    items-extracted: uint,
    average-confidence: uint,
    organizer: principal,
    timestamp: uint
  }
)

;; Task assignments by user
(define-map user-tasks
  { user: principal, item-id: uint }
  {
    accepted: bool,
    started-at: uint,
    notes: (string-ascii 256)
  }
)

;; Completion tracking
(define-map completion-records
  { item-id: uint }
  {
    completed-by: principal,
    completed-at: uint,
    verification-status: bool,
    verifier: (optional principal)
  }
)

;; Priority statistics
(define-map priority-stats
  { priority: uint }
  {
    total-items: uint,
    completed-items: uint,
    average-completion-time: uint
  }
)

;; Meeting analytics
(define-map meeting-analytics
  { meeting-id: uint }
  {
    extraction-accuracy: uint,
    completion-rate: uint,
    average-task-duration: uint
  }
)

;; Read-only functions

(define-read-only (get-action-item (item-id uint))
  (map-get? action-items { item-id: item-id })
)

(define-read-only (get-meeting (meeting-id uint))
  (map-get? meetings { meeting-id: meeting-id })
)

(define-read-only (get-user-task (user principal) (item-id uint))
  (map-get? user-tasks { user: user, item-id: item-id })
)

(define-read-only (get-completion-record (item-id uint))
  (map-get? completion-records { item-id: item-id })
)

(define-read-only (get-priority-stats (priority uint))
  (map-get? priority-stats { priority: priority })
)

(define-read-only (get-meeting-analytics (meeting-id uint))
  (map-get? meeting-analytics { meeting-id: meeting-id })
)

(define-read-only (get-action-item-counter)
  (ok (var-get action-item-counter))
)

(define-read-only (get-meeting-counter)
  (ok (var-get meeting-counter))
)

(define-read-only (get-total-confidence)
  (ok (var-get total-confidence-score))
)

(define-read-only (get-completed-count)
  (ok (var-get completed-items-count))
)

;; Calculate completion percentage
(define-read-only (calculate-completion-rate (meeting-id uint))
  (match (map-get? meetings { meeting-id: meeting-id })
    meeting
      (match (map-get? meeting-analytics { meeting-id: meeting-id })
        analytics
          (ok (get completion-rate analytics))
        (ok u0)
      )
    err-not-found
  )
)

;; Check if task is overdue
(define-read-only (is-task-overdue (item-id uint) (current-time uint))
  (match (map-get? action-items { item-id: item-id })
    item
      (if (and 
            (< (get deadline item) current-time)
            (not (is-eq (get status item) status-completed)))
        (ok true)
        (ok false)
      )
    err-not-found
  )
)

;; Public functions

;; Create a meeting record
(define-public (create-meeting
    (meeting-id uint)
    (title (string-ascii 128))
    (duration uint)
    (participants uint)
    (timestamp uint))
  (begin
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> participants u0) err-invalid-input)
    (asserts! (is-none (map-get? meetings { meeting-id: meeting-id })) err-already-exists)
    
    (map-set meetings
      { meeting-id: meeting-id }
      {
        title: title,
        duration-minutes: duration,
        participant-count: participants,
        items-extracted: u0,
        average-confidence: u0,
        organizer: tx-sender,
        timestamp: timestamp
      }
    )
    
    (var-set meeting-counter (+ (var-get meeting-counter) u1))
    (ok meeting-id)
  )
)

;; Extract and create action item
(define-public (extract-action-item
    (description (string-ascii 256))
    (meeting-id uint)
    (assigned-to principal)
    (priority uint)
    (confidence uint)
    (deadline uint)
    (created-at uint))
  (let
    (
      (new-id (+ (var-get action-item-counter) u1))
      (meeting (unwrap! (map-get? meetings { meeting-id: meeting-id }) err-not-found))
    )
    (asserts! (> (len description) u0) err-invalid-input)
    (asserts! (and (>= priority priority-low) (<= priority priority-critical)) err-invalid-input)
    (asserts! (<= confidence u100) err-invalid-input)
    (asserts! (> deadline created-at) err-invalid-input)
    
    ;; Create action item
    (map-set action-items
      { item-id: new-id }
      {
        description: description,
        meeting-id: meeting-id,
        assigned-to: assigned-to,
        priority: priority,
        status: status-pending,
        confidence-score: confidence,
        deadline: deadline,
        created-by: tx-sender,
        created-at: created-at
      }
    )
    
    ;; Update meeting stats
    (map-set meetings
      { meeting-id: meeting-id }
      (merge meeting 
        { 
          items-extracted: (+ (get items-extracted meeting) u1),
          average-confidence: (/ (+ (* (get average-confidence meeting) (get items-extracted meeting)) confidence)
                                  (+ (get items-extracted meeting) u1))
        }
      )
    )
    
    ;; Update counters
    (var-set action-item-counter new-id)
    (var-set total-confidence-score (+ (var-get total-confidence-score) confidence))
    
    (ok new-id)
  )
)

;; Accept task assignment
(define-public (accept-task (item-id uint) (start-time uint) (notes (string-ascii 256)))
  (let
    (
      (item (unwrap! (map-get? action-items { item-id: item-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get assigned-to item)) err-unauthorized)
    
    (map-set user-tasks
      { user: tx-sender, item-id: item-id }
      {
        accepted: true,
        started-at: start-time,
        notes: notes
      }
    )
    (ok true)
  )
)

;; Update task status
(define-public (update-task-status (item-id uint) (new-status uint))
  (let
    (
      (item (unwrap! (map-get? action-items { item-id: item-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get assigned-to item)) err-unauthorized)
    (asserts! (and (>= new-status status-pending) (<= new-status status-blocked)) err-invalid-status)
    
    (map-set action-items
      { item-id: item-id }
      (merge item { status: new-status })
    )
    (ok true)
  )
)

;; Mark task as completed
(define-public (complete-task (item-id uint) (completion-time uint))
  (let
    (
      (item (unwrap! (map-get? action-items { item-id: item-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get assigned-to item)) err-unauthorized)
    (asserts! (not (is-eq (get status item) status-completed)) err-invalid-status)
    
    ;; Update item status
    (map-set action-items
      { item-id: item-id }
      (merge item { status: status-completed })
    )
    
    ;; Record completion
    (map-set completion-records
      { item-id: item-id }
      {
        completed-by: tx-sender,
        completed-at: completion-time,
        verification-status: false,
        verifier: none
      }
    )
    
    (var-set completed-items-count (+ (var-get completed-items-count) u1))
    (ok true)
  )
)

;; Verify task completion
(define-public (verify-completion (item-id uint))
  (let
    (
      (item (unwrap! (map-get? action-items { item-id: item-id }) err-not-found))
      (completion (unwrap! (map-get? completion-records { item-id: item-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get created-by item)) err-unauthorized)
    (asserts! (is-eq (get status item) status-completed) err-invalid-status)
    
    (map-set completion-records
      { item-id: item-id }
      (merge completion 
        {
          verification-status: true,
          verifier: (some tx-sender)
        }
      )
    )
    (ok true)
  )
)

;; Update priority statistics
(define-public (update-priority-stats
    (priority uint)
    (total uint)
    (completed uint)
    (avg-time uint))
  (begin
    (asserts! (and (>= priority priority-low) (<= priority priority-critical)) err-invalid-input)
    
    (map-set priority-stats
      { priority: priority }
      {
        total-items: total,
        completed-items: completed,
        average-completion-time: avg-time
      }
    )
    (ok true)
  )
)

;; Update meeting analytics
(define-public (update-meeting-analytics
    (meeting-id uint)
    (accuracy uint)
    (completion uint)
    (avg-duration uint))
  (begin
    (asserts! (is-some (map-get? meetings { meeting-id: meeting-id })) err-not-found)
    (asserts! (<= accuracy u100) err-invalid-input)
    (asserts! (<= completion u100) err-invalid-input)
    
    (map-set meeting-analytics
      { meeting-id: meeting-id }
      {
        extraction-accuracy: accuracy,
        completion-rate: completion,
        average-task-duration: avg-duration
      }
    )
    (ok true)
  )
)

;; Reassign task
(define-public (reassign-task (item-id uint) (new-assignee principal))
  (let
    (
      (item (unwrap! (map-get? action-items { item-id: item-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get created-by item)) err-unauthorized)
    (asserts! (not (is-eq (get status item) status-completed)) err-invalid-status)
    
    (map-set action-items
      { item-id: item-id }
      (merge item { assigned-to: new-assignee })
    )
    (ok true)
  )
)

;; Update deadline
(define-public (update-deadline (item-id uint) (new-deadline uint))
  (let
    (
      (item (unwrap! (map-get? action-items { item-id: item-id }) err-not-found))
    )
    (asserts! (or 
      (is-eq tx-sender (get created-by item))
      (is-eq tx-sender (get assigned-to item))
    ) err-unauthorized)
    (asserts! (> new-deadline (get created-at item)) err-invalid-input)
    
    (map-set action-items
      { item-id: item-id }
      (merge item { deadline: new-deadline })
    )
    (ok true)
  )
)

;; title: action-item-distiller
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

