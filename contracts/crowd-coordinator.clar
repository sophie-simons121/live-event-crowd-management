(define-constant contract-owner tx-sender)

(define-constant err-unauthorized (err u100))
(define-constant err-event-not-found (err u101))
(define-constant err-invalid-parameters (err u102))

(define-data-var total-events uint u0)
(define-data-var total-attendees uint u0)
(define-data-var incidents-recorded uint u0)

(define-map events
  { event-id: uint }
  { organizer: principal, event-name: (string-ascii 60), venue-capacity: uint, status: (string-ascii 15) }
)

(define-map crowd-flow-analysis
  { analysis-id: uint }
  { event-id: uint, entry-points: uint, exit-points: uint, bottleneck-areas: (string-ascii 80) }
)

(define-map security-planning
  { plan-id: uint }
  { event-id: uint, security-personnel: uint, checkpoint-count: uint, access-level: uint }
)

(define-map emergency-response
  { response-id: uint }
  { event-id: uint, response-type: (string-ascii 30), severity: uint, action-taken: (string-ascii 100) }
)

(define-map incident-coordination
  { incident-id: uint }
  { event-id: uint, incident-time: uint, incident-description: (string-ascii 100), resolved: bool }
)

(define-public (create-event (event-id uint) (event-name (string-ascii 60)) (venue-capacity uint))
  (begin
    (asserts! (> venue-capacity u0) err-invalid-parameters)
    (asserts! (is-none (map-get? events { event-id: event-id })) (err u103))
    (map-set events
      { event-id: event-id }
      { organizer: tx-sender, event-name: event-name, venue-capacity: venue-capacity, status: "planned" }
    )
    (var-set total-events (+ (var-get total-events) u1))
    (ok true)
  )
)

(define-public (analyze-crowd-flow (analysis-id uint) (event-id uint) (entry-points uint) (exit-points uint) (bottleneck-areas (string-ascii 80)))
  (begin
    (asserts! (is-some (map-get? events { event-id: event-id })) err-event-not-found)
    (asserts! (and (> entry-points u0) (> exit-points u0)) err-invalid-parameters)
    (map-set crowd-flow-analysis
      { analysis-id: analysis-id }
      { event-id: event-id, entry-points: entry-points, exit-points: exit-points, bottleneck-areas: bottleneck-areas }
    )
    (ok true)
  )
)

(define-public (develop-security-plan (plan-id uint) (event-id uint) (security-personnel uint) (checkpoint-count uint) (access-level uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-some (map-get? events { event-id: event-id })) err-event-not-found)
    (asserts! (and (> security-personnel u0) (<= access-level u100)) err-invalid-parameters)
    (map-set security-planning
      { plan-id: plan-id }
      { event-id: event-id, security-personnel: security-personnel, checkpoint-count: checkpoint-count, access-level: access-level }
    )
    (ok true)
  )
)

(define-public (log-emergency-response (response-id uint) (event-id uint) (response-type (string-ascii 30)) (severity uint) (action-taken (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-some (map-get? events { event-id: event-id })) err-event-not-found)
    (asserts! (<= severity u100) err-invalid-parameters)
    (map-set emergency-response
      { response-id: response-id }
      { event-id: event-id, response-type: response-type, severity: severity, action-taken: action-taken }
    )
    (ok true)
  )
)

(define-public (coordinate-incident (incident-id uint) (event-id uint) (incident-description (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-some (map-get? events { event-id: event-id })) err-event-not-found)
    (map-set incident-coordination
      { incident-id: incident-id }
      { event-id: event-id, incident-time: u0, incident-description: incident-description, resolved: false }
    )
    (var-set incidents-recorded (+ (var-get incidents-recorded) u1))
    (ok true)
  )
)

(define-public (resolve-incident (incident-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (let ((incident (unwrap! (map-get? incident-coordination { incident-id: incident-id }) (err u104))))
      (begin
        (map-set incident-coordination
          { incident-id: incident-id }
          (merge incident { resolved: true })
        )
        (ok true)
      )
    )
  )
)

(define-public (register-attendees (event-id uint) (attendee-count uint))
  (begin
    (asserts! (is-some (map-get? events { event-id: event-id })) err-event-not-found)
    (asserts! (> attendee-count u0) err-invalid-parameters)
    (var-set total-attendees (+ (var-get total-attendees) attendee-count))
    (ok true)
  )
)

(define-public (update-event-status (event-id uint) (new-status (string-ascii 15)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (let ((event (unwrap! (map-get? events { event-id: event-id }) err-event-not-found)))
      (begin
        (map-set events
          { event-id: event-id }
          (merge event { status: new-status })
        )
        (ok true)
      )
    )
  )
)

(define-read-only (get-event (event-id uint))
  (map-get? events { event-id: event-id })
)

(define-read-only (get-crowd-flow-analysis (analysis-id uint))
  (map-get? crowd-flow-analysis { analysis-id: analysis-id })
)

(define-read-only (get-security-plan (plan-id uint))
  (map-get? security-planning { plan-id: plan-id })
)

(define-read-only (get-emergency-response (response-id uint))
  (map-get? emergency-response { response-id: response-id })
)

(define-read-only (get-incident (incident-id uint))
  (map-get? incident-coordination { incident-id: incident-id })
)

(define-read-only (get-total-events)
  (var-get total-events)
)

(define-read-only (get-total-attendees)
  (var-get total-attendees)
)

(define-read-only (get-incidents-recorded)
  (var-get incidents-recorded)
)
