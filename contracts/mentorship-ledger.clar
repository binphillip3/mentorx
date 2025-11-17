;; MentorX - Academic Mentorship Ledger
;; A transparent platform for pairing mentors and mentees

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-mentor-not-found (err u101))
(define-constant err-mentee-not-found (err u102))
(define-constant err-mentorship-exists (err u103))
(define-constant err-mentorship-not-found (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-session-not-found (err u106))
(define-constant err-mentor-not-available (err u107))
(define-constant err-cannot-mentor-yourself (err u108))
(define-constant err-already-registered (err u109))
(define-constant err-invalid-rating (err u110))

;; Status constants
(define-constant status-active u1)
(define-constant status-completed u2)
(define-constant status-inactive u3)

;; Data Variables
(define-data-var next-mentorship-id uint u1)
(define-data-var next-session-id uint u1)
(define-data-var next-feedback-id uint u1)
(define-data-var total-mentors uint u0)
(define-data-var total-mentees uint u0)
(define-data-var total-mentorships uint u0)

;; Data Maps

;; Mentor profiles
(define-map mentors
  principal
  {
    expertise: (string-ascii 100),
    bio: (string-ascii 500),
    is-available: bool,
    total-mentorships: uint,
    completed-sessions: uint,
    average-rating: uint,
    registered-at: uint
  }
)

;; Mentee profiles
(define-map mentees
  principal
  {
    interests: (string-ascii 100),
    goals: (string-ascii 500),
    total-mentorships: uint,
    completed-sessions: uint,
    active-mentorships: uint,
    registered-at: uint
  }
)

;; Mentorship pairs
(define-map mentorships
  uint
  {
    mentor: principal,
    mentee: principal,
    focus-area: (string-ascii 200),
    status: uint,
    created-at: uint,
    ended-at: (optional uint),
    total-sessions: uint
  }
)

;; Map to track active mentorship between specific mentor-mentee pair
(define-map active-mentorship-pairs
  { mentor: principal, mentee: principal }
  uint
)

;; Session records
(define-map sessions
  uint
  {
    mentorship-id: uint,
    session-number: uint,
    duration-minutes: uint,
    topics-covered: (string-ascii 300),
    notes: (string-ascii 500),
    recorded-at: uint,
    recorded-by: principal
  }
)

;; Feedback records
(define-map feedback
  uint
  {
    mentorship-id: uint,
    from-principal: principal,
    to-principal: principal,
    rating: uint,
    comment: (string-ascii 500),
    submitted-at: uint
  }
)

;; Map session IDs to mentorship IDs
(define-map mentorship-sessions
  { mentorship-id: uint, session-number: uint }
  uint
)

;; Public Functions

;; Register as a mentor
(define-public (register-mentor (expertise (string-ascii 100)) (bio (string-ascii 500)) (is-available bool))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? mentors caller)) err-already-registered)
    (map-set mentors caller {
      expertise: expertise,
      bio: bio,
      is-available: is-available,
      total-mentorships: u0,
      completed-sessions: u0,
      average-rating: u0,
      registered-at: stacks-block-height
    })
    (var-set total-mentors (+ (var-get total-mentors) u1))
    (ok true)
  )
)

;; Register as a mentee
(define-public (register-mentee (interests (string-ascii 100)) (goals (string-ascii 500)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? mentees caller)) err-already-registered)
    (map-set mentees caller {
      interests: interests,
      goals: goals,
      total-mentorships: u0,
      completed-sessions: u0,
      active-mentorships: u0,
      registered-at: stacks-block-height
    })
    (var-set total-mentees (+ (var-get total-mentees) u1))
    (ok true)
  )
)

;; Create a new mentorship pairing
(define-public (create-mentorship (mentor-principal principal) (focus-area (string-ascii 200)))
  (let
    (
      (mentee-principal tx-sender)
      (mentorship-id (var-get next-mentorship-id))
      (mentor-data (unwrap! (map-get? mentors mentor-principal) err-mentor-not-found))
      (mentee-data (unwrap! (map-get? mentees mentee-principal) err-mentee-not-found))
    )
    ;; Validate conditions
    (asserts! (not (is-eq mentor-principal mentee-principal)) err-cannot-mentor-yourself)
    (asserts! (get is-available mentor-data) err-mentor-not-available)
    (asserts! (is-none (map-get? active-mentorship-pairs { mentor: mentor-principal, mentee: mentee-principal })) err-mentorship-exists)
    
    ;; Create mentorship
    (map-set mentorships mentorship-id {
      mentor: mentor-principal,
      mentee: mentee-principal,
      focus-area: focus-area,
      status: status-active,
      created-at: stacks-block-height,
      ended-at: none,
      total-sessions: u0
    })
    
    ;; Track active pair
    (map-set active-mentorship-pairs { mentor: mentor-principal, mentee: mentee-principal } mentorship-id)
    
    ;; Update mentor stats
    (map-set mentors mentor-principal (merge mentor-data {
      total-mentorships: (+ (get total-mentorships mentor-data) u1)
    }))
    
    ;; Update mentee stats
    (map-set mentees mentee-principal (merge mentee-data {
      total-mentorships: (+ (get total-mentorships mentee-data) u1),
      active-mentorships: (+ (get active-mentorships mentee-data) u1)
    }))
    
    ;; Increment counters
    (var-set next-mentorship-id (+ mentorship-id u1))
    (var-set total-mentorships (+ (var-get total-mentorships) u1))
    
    (ok mentorship-id)
  )
)

;; Record a mentorship session
(define-public (record-session 
    (mentorship-id uint) 
    (duration-minutes uint) 
    (topics-covered (string-ascii 300)) 
    (notes (string-ascii 500))
  )
  (let
    (
      (caller tx-sender)
      (session-id (var-get next-session-id))
      (mentorship-data (unwrap! (map-get? mentorships mentorship-id) err-mentorship-not-found))
      (mentor-principal (get mentor mentorship-data))
      (mentee-principal (get mentee mentorship-data))
      (new-session-number (+ (get total-sessions mentorship-data) u1))
    )
    ;; Verify caller is part of the mentorship
    (asserts! (or (is-eq caller mentor-principal) (is-eq caller mentee-principal)) err-not-authorized)
    (asserts! (is-eq (get status mentorship-data) status-active) err-invalid-status)
    
    ;; Create session record
    (map-set sessions session-id {
      mentorship-id: mentorship-id,
      session-number: new-session-number,
      duration-minutes: duration-minutes,
      topics-covered: topics-covered,
      notes: notes,
      recorded-at: stacks-block-height,
      recorded-by: caller
    })
    
    ;; Map session to mentorship
    (map-set mentorship-sessions { mentorship-id: mentorship-id, session-number: new-session-number } session-id)
    
    ;; Update mentorship session count
    (map-set mentorships mentorship-id (merge mentorship-data {
      total-sessions: new-session-number
    }))
    
    ;; Update mentor stats
    (let ((mentor-data (unwrap! (map-get? mentors mentor-principal) err-mentor-not-found)))
      (map-set mentors mentor-principal (merge mentor-data {
        completed-sessions: (+ (get completed-sessions mentor-data) u1)
      }))
    )
    
    ;; Update mentee stats
    (let ((mentee-data (unwrap! (map-get? mentees mentee-principal) err-mentee-not-found)))
      (map-set mentees mentee-principal (merge mentee-data {
        completed-sessions: (+ (get completed-sessions mentee-data) u1)
      }))
    )
    
    ;; Increment session counter
    (var-set next-session-id (+ session-id u1))
    
    (ok session-id)
  )
)

;; Submit feedback for a mentorship
(define-public (submit-feedback 
    (mentorship-id uint) 
    (to-principal principal) 
    (rating uint) 
    (comment (string-ascii 500))
  )
  (let
    (
      (caller tx-sender)
      (feedback-id (var-get next-feedback-id))
      (mentorship-data (unwrap! (map-get? mentorships mentorship-id) err-mentorship-not-found))
      (mentor-principal (get mentor mentorship-data))
      (mentee-principal (get mentee mentorship-data))
    )
    ;; Validate rating range (1-5)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    
    ;; Verify caller is part of the mentorship
    (asserts! (or (is-eq caller mentor-principal) (is-eq caller mentee-principal)) err-not-authorized)
    
    ;; Verify to-principal is the other party
    (asserts! (or 
      (and (is-eq caller mentor-principal) (is-eq to-principal mentee-principal))
      (and (is-eq caller mentee-principal) (is-eq to-principal mentor-principal))
    ) err-not-authorized)
    
    ;; Create feedback record
    (map-set feedback feedback-id {
      mentorship-id: mentorship-id,
      from-principal: caller,
      to-principal: to-principal,
      rating: rating,
      comment: comment,
      submitted-at: stacks-block-height
    })
    
    ;; Update mentor average rating if feedback is for mentor
    (if (is-eq to-principal mentor-principal)
      (let ((mentor-data (unwrap! (map-get? mentors mentor-principal) err-mentor-not-found)))
        (let ((current-avg (get average-rating mentor-data))
              (total-feedbacks (get total-mentorships mentor-data)))
          (if (is-eq current-avg u0)
            (map-set mentors mentor-principal (merge mentor-data { average-rating: rating }))
            (map-set mentors mentor-principal (merge mentor-data { 
              average-rating: (/ (+ (* current-avg total-feedbacks) rating) (+ total-feedbacks u1))
            }))
          )
        )
      )
      true
    )
    
    ;; Increment feedback counter
    (var-set next-feedback-id (+ feedback-id u1))
    
    (ok feedback-id)
  )
)

;; End a mentorship
(define-public (end-mentorship (mentorship-id uint) (final-status uint))
  (let
    (
      (caller tx-sender)
      (mentorship-data (unwrap! (map-get? mentorships mentorship-id) err-mentorship-not-found))
      (mentor-principal (get mentor mentorship-data))
      (mentee-principal (get mentee mentorship-data))
    )
    ;; Verify caller is part of the mentorship
    (asserts! (or (is-eq caller mentor-principal) (is-eq caller mentee-principal)) err-not-authorized)
    (asserts! (is-eq (get status mentorship-data) status-active) err-invalid-status)
    (asserts! (or (is-eq final-status status-completed) (is-eq final-status status-inactive)) err-invalid-status)
    
    ;; Update mentorship status
    (map-set mentorships mentorship-id (merge mentorship-data {
      status: final-status,
      ended-at: (some stacks-block-height)
    }))
    
    ;; Remove from active pairs
    (map-delete active-mentorship-pairs { mentor: mentor-principal, mentee: mentee-principal })
    
    ;; Update mentee active count
    (let ((mentee-data (unwrap! (map-get? mentees mentee-principal) err-mentee-not-found)))
      (map-set mentees mentee-principal (merge mentee-data {
        active-mentorships: (if (> (get active-mentorships mentee-data) u0) 
          (- (get active-mentorships mentee-data) u1) 
          u0)
      }))
    )
    
    (ok true)
  )
)

;; Update mentor availability
(define-public (update-availability (is-available bool))
  (let
    (
      (caller tx-sender)
      (mentor-data (unwrap! (map-get? mentors caller) err-mentor-not-found))
    )
    (map-set mentors caller (merge mentor-data {
      is-available: is-available
    }))
    (ok true)
  )
)

;; Update mentor profile
(define-public (update-mentor-profile (expertise (string-ascii 100)) (bio (string-ascii 500)))
  (let
    (
      (caller tx-sender)
      (mentor-data (unwrap! (map-get? mentors caller) err-mentor-not-found))
    )
    (map-set mentors caller (merge mentor-data {
      expertise: expertise,
      bio: bio
    }))
    (ok true)
  )
)

;; Update mentee profile
(define-public (update-mentee-profile (interests (string-ascii 100)) (goals (string-ascii 500)))
  (let
    (
      (caller tx-sender)
      (mentee-data (unwrap! (map-get? mentees caller) err-mentee-not-found))
    )
    (map-set mentees caller (merge mentee-data {
      interests: interests,
      goals: goals
    }))
    (ok true)
  )
)

;; Read-Only Functions

;; Get mentor profile
(define-read-only (get-mentor-profile (mentor-principal principal))
  (ok (map-get? mentors mentor-principal))
)

;; Get mentee profile
(define-read-only (get-mentee-profile (mentee-principal principal))
  (ok (map-get? mentees mentee-principal))
)

;; Get mentorship details
(define-read-only (get-mentorship-details (mentorship-id uint))
  (ok (map-get? mentorships mentorship-id))
)

;; Get session details
(define-read-only (get-session-details (session-id uint))
  (ok (map-get? sessions session-id))
)

;; Get feedback details
(define-read-only (get-feedback-details (feedback-id uint))
  (ok (map-get? feedback feedback-id))
)

;; Get active mentorship between specific pair
(define-read-only (get-active-pair-mentorship (mentor-principal principal) (mentee-principal principal))
  (ok (map-get? active-mentorship-pairs { mentor: mentor-principal, mentee: mentee-principal }))
)

;; Get session by mentorship and session number
(define-read-only (get-mentorship-session (mentorship-id uint) (session-number uint))
  (ok (map-get? mentorship-sessions { mentorship-id: mentorship-id, session-number: session-number }))
)

;; Calculate mentor reputation score
(define-read-only (get-mentor-reputation (mentor-principal principal))
  (let
    (
      (mentor-data (unwrap! (map-get? mentors mentor-principal) err-mentor-not-found))
    )
    (ok {
      total-mentorships: (get total-mentorships mentor-data),
      completed-sessions: (get completed-sessions mentor-data),
      average-rating: (get average-rating mentor-data),
      reputation-score: (+ 
        (* (get total-mentorships mentor-data) u10)
        (* (get completed-sessions mentor-data) u5)
        (* (get average-rating mentor-data) u20)
      )
    })
  )
)

;; Calculate mentee engagement metrics
(define-read-only (get-mentee-engagement (mentee-principal principal))
  (let
    (
      (mentee-data (unwrap! (map-get? mentees mentee-principal) err-mentee-not-found))
    )
    (ok {
      total-mentorships: (get total-mentorships mentee-data),
      active-mentorships: (get active-mentorships mentee-data),
      completed-sessions: (get completed-sessions mentee-data),
      engagement-score: (+ 
        (* (get total-mentorships mentee-data) u15)
        (* (get completed-sessions mentee-data) u10)
      )
    })
  )
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  (ok {
    total-mentors: (var-get total-mentors),
    total-mentees: (var-get total-mentees),
    total-mentorships: (var-get total-mentorships),
    next-mentorship-id: (var-get next-mentorship-id),
    next-session-id: (var-get next-session-id),
    next-feedback-id: (var-get next-feedback-id)
  })
)

;; Check if principal is registered as mentor
(define-read-only (is-mentor (principal-to-check principal))
  (ok (is-some (map-get? mentors principal-to-check)))
)

;; Check if principal is registered as mentee
(define-read-only (is-mentee (principal-to-check principal))
  (ok (is-some (map-get? mentees principal-to-check)))
)

;; Get mentorship status
(define-read-only (get-mentorship-status (mentorship-id uint))
  (let
    (
      (mentorship-data (unwrap! (map-get? mentorships mentorship-id) err-mentorship-not-found))
    )
    (ok (get status mentorship-data))
  )
)

;; title: mentorship-ledger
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

