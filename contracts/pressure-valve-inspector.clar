;; Pressure Valve Inspector
;; Industrial safety system for pressure relief valve testing and certification

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-pressure (err u104))
(define-constant err-test-failed (err u105))
(define-constant err-expired (err u106))

;; Test interval constants (in days)
(define-constant annual-interval u365)
(define-constant biennial-interval u730)
(define-constant five-year-interval u1825)

;; Data Variables
(define-data-var total-valves uint u0)
(define-data-var total-tests uint u0)
(define-data-var total-certifications uint u0)
(define-data-var facility-compliance-rate uint u100)

;; Data Maps

;; Valve Registry
(define-map valves
    { valve-id: uint }
    {
        tag-number: (string-utf8 50),
        system: (string-utf8 100),
        location: (string-utf8 100),
        valve-type: (string-utf8 50), ;; "spring-loaded", "pilot-operated", "rupture-disc"
        manufacturer: (string-utf8 100),
        model: (string-utf8 100),
        size: (string-utf8 20),
        design-pressure: uint, ;; PSI
        set-pressure: uint, ;; PSI
        capacity: uint, ;; CFM or GPM
        installation-date: uint,
        is-active: bool
    }
)

;; Inspection Schedules
(define-map inspection-schedules
    { valve-id: uint }
    {
        test-interval: uint,
        last-test-date: uint,
        next-due-date: uint,
        is-overdue: bool,
        days-overdue: uint
    }
)

;; Test Records
(define-map test-records
    { test-id: uint }
    {
        valve-id: uint,
        test-date: uint,
        test-standard: (string-utf8 50), ;; "ASME", "API", "ANSI"
        as-found-pressure: uint,
        as-left-pressure: uint,
        set-pressure-tolerance: uint, ;; percentage
        test-passed: bool,
        technician: principal,
        technician-cert: (string-utf8 100),
        test-equipment: (string-utf8 100),
        equipment-cal-date: uint,
        notes: (string-utf8 200)
    }
)

;; Certifications
(define-map certifications
    { cert-id: uint }
    {
        valve-id: uint,
        test-id: uint,
        issue-date: uint,
        expiration-date: uint,
        cert-number: (string-utf8 50),
        is-valid: bool,
        issued-by: principal
    }
)

;; Compliance Tracking
(define-map facility-compliance
    { facility: principal }
    {
        total-valves: uint,
        compliant-valves: uint,
        overdue-valves: uint,
        compliance-percentage: uint,
        last-audit-date: uint
    }
)

;; Access Control
(define-map authorized-technicians { technician: principal } { cert-number: (string-utf8 100), is-authorized: bool })
(define-map facility-managers { manager: principal } { facility: principal, authorized: bool })

;; Read-only functions

(define-read-only (get-valve (valve-id uint))
    (ok (map-get? valves { valve-id: valve-id }))
)

(define-read-only (get-inspection-schedule (valve-id uint))
    (ok (map-get? inspection-schedules { valve-id: valve-id }))
)

(define-read-only (get-test-record (test-id uint))
    (ok (map-get? test-records { test-id: test-id }))
)

(define-read-only (get-certification (cert-id uint))
    (ok (map-get? certifications { cert-id: cert-id }))
)

(define-read-only (get-facility-compliance (facility principal))
    (ok (map-get? facility-compliance { facility: facility }))
)

(define-read-only (is-authorized-technician (technician principal))
    (default-to false (get is-authorized (map-get? authorized-technicians { technician: technician })))
)

(define-read-only (get-total-valves)
    (ok (var-get total-valves))
)

(define-read-only (get-total-tests)
    (ok (var-get total-tests))
)

;; Public functions

;; Register Valve
(define-public (register-valve
    (tag-number (string-utf8 50))
    (system (string-utf8 100))
    (location (string-utf8 100))
    (valve-type (string-utf8 50))
    (manufacturer (string-utf8 100))
    (model (string-utf8 100))
    (size (string-utf8 20))
    (design-pressure uint)
    (set-pressure uint)
    (capacity uint))
    (let
        (
            (valve-id (var-get total-valves))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (is-some (map-get? facility-managers { manager: tx-sender }))) err-unauthorized)
        (asserts! (<= set-pressure design-pressure) err-invalid-pressure)
        (map-set valves
            { valve-id: valve-id }
            {
                tag-number: tag-number,
                system: system,
                location: location,
                valve-type: valve-type,
                manufacturer: manufacturer,
                model: model,
                size: size,
                design-pressure: design-pressure,
                set-pressure: set-pressure,
                capacity: capacity,
                installation-date: stacks-block-height,
                is-active: true
            }
        )
        (var-set total-valves (+ valve-id u1))
        (ok valve-id)
    )
)

;; Schedule Inspection
(define-public (schedule-inspection (valve-id uint) (test-interval uint))
    (let
        (
            (valve-data (unwrap! (map-get? valves { valve-id: valve-id }) err-not-found))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (is-some (map-get? facility-managers { manager: tx-sender }))) err-unauthorized)
        (asserts! (or 
            (is-eq test-interval annual-interval)
            (is-eq test-interval biennial-interval)
            (is-eq test-interval five-year-interval)) err-invalid-pressure)
        (map-set inspection-schedules
            { valve-id: valve-id }
            {
                test-interval: test-interval,
                last-test-date: (get installation-date valve-data),
                next-due-date: (+ (get installation-date valve-data) test-interval),
                is-overdue: false,
                days-overdue: u0
            }
        )
        (ok true)
    )
)

;; Record Test
(define-public (record-test
    (valve-id uint)
    (test-standard (string-utf8 50))
    (as-found-pressure uint)
    (as-left-pressure uint)
    (set-pressure-tolerance uint)
    (technician-cert (string-utf8 100))
    (test-equipment (string-utf8 100))
    (equipment-cal-date uint)
    (notes (string-utf8 200)))
    (let
        (
            (valve-data (unwrap! (map-get? valves { valve-id: valve-id }) err-not-found))
            (test-id (var-get total-tests))
            (target-pressure (get set-pressure valve-data))
            (tolerance-psi (/ (* target-pressure set-pressure-tolerance) u100))
            (lower-limit (- target-pressure tolerance-psi))
            (upper-limit (+ target-pressure tolerance-psi))
            (test-passed (and (>= as-left-pressure lower-limit) (<= as-left-pressure upper-limit)))
        )
        (asserts! (is-authorized-technician tx-sender) err-unauthorized)
        (map-set test-records
            { test-id: test-id }
            {
                valve-id: valve-id,
                test-date: stacks-block-height,
                test-standard: test-standard,
                as-found-pressure: as-found-pressure,
                as-left-pressure: as-left-pressure,
                set-pressure-tolerance: set-pressure-tolerance,
                test-passed: test-passed,
                technician: tx-sender,
                technician-cert: technician-cert,
                test-equipment: test-equipment,
                equipment-cal-date: equipment-cal-date,
                notes: notes
            }
        )
        (var-set total-tests (+ test-id u1))
        (ok test-id)
    )
)

;; Issue Certification
(define-public (issue-certification
    (valve-id uint)
    (test-id uint)
    (cert-number (string-utf8 50))
    (validity-period uint))
    (let
        (
            (test-data (unwrap! (map-get? test-records { test-id: test-id }) err-not-found))
            (schedule-data (unwrap! (map-get? inspection-schedules { valve-id: valve-id }) err-not-found))
            (cert-id (var-get total-certifications))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (is-some (map-get? facility-managers { manager: tx-sender }))) err-unauthorized)
        (asserts! (get test-passed test-data) err-test-failed)
        (map-set certifications
            { cert-id: cert-id }
            {
                valve-id: valve-id,
                test-id: test-id,
                issue-date: stacks-block-height,
                expiration-date: (+ stacks-block-height validity-period),
                cert-number: cert-number,
                is-valid: true,
                issued-by: tx-sender
            }
        )
        (map-set inspection-schedules
            { valve-id: valve-id }
            (merge schedule-data {
                last-test-date: stacks-block-height,
                next-due-date: (+ stacks-block-height (get test-interval schedule-data)),
                is-overdue: false,
                days-overdue: u0
            })
        )
        (var-set total-certifications (+ cert-id u1))
        (ok cert-id)
    )
)

;; Mark Valve Overdue
(define-public (mark-valve-overdue (valve-id uint) (days-overdue uint))
    (let
        (
            (schedule-data (unwrap! (map-get? inspection-schedules { valve-id: valve-id }) err-not-found))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (is-some (map-get? facility-managers { manager: tx-sender }))) err-unauthorized)
        (ok (map-set inspection-schedules
            { valve-id: valve-id }
            (merge schedule-data { is-overdue: true, days-overdue: days-overdue })
        ))
    )
)

;; Update Compliance Tracking
(define-public (update-compliance-tracking
    (facility principal)
    (facility-total-valves uint)
    (facility-compliant-valves uint)
    (facility-overdue-valves uint))
    (let
        (
            (compliance-percentage (if (> facility-total-valves u0)
                (/ (* facility-compliant-valves u100) facility-total-valves)
                u100))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender facility)) err-unauthorized)
        (ok (map-set facility-compliance
            { facility: facility }
            {
                total-valves: facility-total-valves,
                compliant-valves: facility-compliant-valves,
                overdue-valves: facility-overdue-valves,
                compliance-percentage: compliance-percentage,
                last-audit-date: stacks-block-height
            }
        ))
    )
)

;; Administrative functions

(define-public (add-technician (technician principal) (cert-number (string-utf8 100)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-technicians { technician: technician } { cert-number: cert-number, is-authorized: true }))
    )
)

(define-public (add-facility-manager (manager principal) (facility principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set facility-managers { manager: manager } { facility: facility, authorized: true }))
    )
)

(define-public (deactivate-valve (valve-id uint))
    (let
        (
            (valve-data (unwrap! (map-get? valves { valve-id: valve-id }) err-not-found))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (is-some (map-get? facility-managers { manager: tx-sender }))) err-unauthorized)
        (ok (map-set valves
            { valve-id: valve-id }
            (merge valve-data { is-active: false })
        ))
    )
)

