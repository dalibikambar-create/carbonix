;; Carbonix Carbon Registry Contract
;; Manages carbon offset project registration, verification, and metadata

;; Contract constants
(define-constant CONTRACT_OWNER tx-sender)

;; Error constants
(define-constant ERR_NOT_AUTHORIZED (err u200))
(define-constant ERR_PROJECT_ALREADY_EXISTS (err u201))
(define-constant ERR_PROJECT_NOT_FOUND (err u202))
(define-constant ERR_INVALID_PROJECT_DATA (err u203))
(define-constant ERR_PROJECT_ALREADY_VERIFIED (err u204))
(define-constant ERR_INVALID_METHODOLOGY (err u205))
(define-constant ERR_INVALID_CREDITS_AMOUNT (err u206))
(define-constant ERR_PROJECT_SUSPENDED (err u207))
(define-constant ERR_INVALID_STATUS (err u208))

;; Data variables
(define-data-var registry-admin principal tx-sender)
(define-data-var next-project-id uint u1)
(define-data-var total-registered-projects uint u0)
(define-data-var total-verified-projects uint u0)
(define-data-var total-project-credits uint u0)

;; Project status enumeration
(define-constant STATUS_PENDING u0)
(define-constant STATUS_VERIFIED u1)
(define-constant STATUS_SUSPENDED u2)
(define-constant STATUS_REJECTED u3)

;; Methodology types for validation
(define-map valid-methodologies (string-ascii 100) bool)

;; Main project registry
(define-map projects
  { project-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 50),
    country: (string-ascii 30),
    methodology: (string-ascii 100),
    description: (string-ascii 500),
    total-credits: uint,
    issued-credits: uint,
    status: uint,
    registration-date: uint,
    verification-date: (optional uint),
    registrar: principal,
    verifier: (optional principal)
  }
)

;; Project performance tracking
(define-map project-performance
  { project-id: uint, reporting-period: uint }
  {
    credits-generated: uint,
    monitoring-report: (string-ascii 200),
    verification-body: (string-ascii 100),
    report-date: uint
  }
)

;; Verifier management
(define-map authorized-verifiers principal bool)

;; Project categories for organization
(define-map project-categories
  { category: (string-ascii 50) }
  {
    description: (string-ascii 200),
    project-count: uint
  }
)

;; Project to category mapping
(define-map project-category-mapping
  { project-id: uint }
  { category: (string-ascii 50) }
)

;; Initialize valid methodologies
(map-set valid-methodologies "Afforestation/Reforestation" true)
(map-set valid-methodologies "Forest Management" true)
(map-set valid-methodologies "Renewable Energy" true)
(map-set valid-methodologies "Energy Efficiency" true)
(map-set valid-methodologies "Methane Capture" true)
(map-set valid-methodologies "Waste Management" true)
(map-set valid-methodologies "Soil Carbon" true)
(map-set valid-methodologies "Direct Air Capture" true)

;; Initialize project categories
(map-set project-categories { category: "Forestry" } { description: "Forest-based carbon sequestration projects", project-count: u0 })
(map-set project-categories { category: "Renewable Energy" } { description: "Clean energy generation projects", project-count: u0 })
(map-set project-categories { category: "Energy Efficiency" } { description: "Energy consumption reduction projects", project-count: u0 })
(map-set project-categories { category: "Waste Management" } { description: "Waste reduction and processing projects", project-count: u0 })
(map-set project-categories { category: "Agriculture" } { description: "Agricultural carbon sequestration projects", project-count: u0 })
(map-set project-categories { category: "Technology" } { description: "Technology-based carbon capture projects", project-count: u0 })

;; Admin functions
(define-public (set-registry-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get registry-admin)) ERR_NOT_AUTHORIZED)
    (var-set registry-admin new-admin)
    (ok true)
  )
)

(define-read-only (get-registry-admin)
  (ok (var-get registry-admin))
)

;; Verifier management
(define-public (authorize-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender (var-get registry-admin)) ERR_NOT_AUTHORIZED)
    (map-set authorized-verifiers verifier true)
    (ok true)
  )
)

(define-public (revoke-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender (var-get registry-admin)) ERR_NOT_AUTHORIZED)
    (map-set authorized-verifiers verifier false)
    (ok true)
  )
)

(define-read-only (is-authorized-verifier (verifier principal))
  (ok (default-to false (map-get? authorized-verifiers verifier)))
)

;; Methodology management
(define-public (add-valid-methodology (methodology (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender (var-get registry-admin)) ERR_NOT_AUTHORIZED)
    (map-set valid-methodologies methodology true)
    (ok true)
  )
)

(define-read-only (is-valid-methodology (methodology (string-ascii 100)))
  (ok (default-to false (map-get? valid-methodologies methodology)))
)

;; Project registration function
(define-public (register-project 
  (name (string-ascii 100)) 
  (location (string-ascii 50))
  (country (string-ascii 30))
  (methodology (string-ascii 100))
  (description (string-ascii 500))
  (total-credits uint)
  (category (string-ascii 50)))
  (let 
    (
      (project-id (var-get next-project-id))
      (current-category (map-get? project-categories { category: category }))
    )
    ;; Validation checks
    (asserts! (> (len name) u0) ERR_INVALID_PROJECT_DATA)
    (asserts! (> (len location) u0) ERR_INVALID_PROJECT_DATA)
    (asserts! (> (len country) u0) ERR_INVALID_PROJECT_DATA)
    (asserts! (> (len description) u0) ERR_INVALID_PROJECT_DATA)
    (asserts! (> total-credits u0) ERR_INVALID_CREDITS_AMOUNT)
    (asserts! (default-to false (map-get? valid-methodologies methodology)) ERR_INVALID_METHODOLOGY)
    (asserts! (is-some current-category) ERR_INVALID_PROJECT_DATA)
    
    ;; Create project record
    (map-set projects
      { project-id: project-id }
      {
        name: name,
        location: location,
        country: country,
        methodology: methodology,
        description: description,
        total-credits: total-credits,
        issued-credits: u0,
        status: STATUS_PENDING,
        registration-date: stacks-block-height,
        verification-date: none,
        registrar: tx-sender,
        verifier: none
      }
    )
    
    ;; Set project category
    (map-set project-category-mapping
      { project-id: project-id }
      { category: category }
    )
    
    ;; Update category project count
    (map-set project-categories
      { category: category }
      (merge (unwrap-panic current-category) { project-count: (+ (get project-count (unwrap-panic current-category)) u1) })
    )
    
    ;; Update counters
    (var-set next-project-id (+ project-id u1))
    (var-set total-registered-projects (+ (var-get total-registered-projects) u1))
    (var-set total-project-credits (+ (var-get total-project-credits) total-credits))
    
    (ok project-id)
  )
)

;; Project verification function
(define-public (verify-project (project-id uint))
  (let 
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) ERR_PROJECT_NOT_FOUND))
    )
    ;; Check authorization
    (asserts! (or 
      (is-eq tx-sender (var-get registry-admin))
      (default-to false (map-get? authorized-verifiers tx-sender))
    ) ERR_NOT_AUTHORIZED)
    
    ;; Check current status
    (asserts! (is-eq (get status project) STATUS_PENDING) ERR_PROJECT_ALREADY_VERIFIED)
    
    ;; Update project status
    (map-set projects
      { project-id: project-id }
      (merge project {
        status: STATUS_VERIFIED,
        verification-date: (some stacks-block-height),
        verifier: (some tx-sender)
      })
    )
    
    ;; Update verified projects counter
    (var-set total-verified-projects (+ (var-get total-verified-projects) u1))
    
    (ok project-id)
  )
)

;; Suspend project function
(define-public (suspend-project (project-id uint))
  (let 
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) ERR_PROJECT_NOT_FOUND))
    )
    ;; Only admin can suspend
    (asserts! (is-eq tx-sender (var-get registry-admin)) ERR_NOT_AUTHORIZED)
    
    ;; Update project status
    (map-set projects
      { project-id: project-id }
      (merge project { status: STATUS_SUSPENDED })
    )
    
    ;; Decrease verified count if it was verified
    (if (is-eq (get status project) STATUS_VERIFIED)
      (var-set total-verified-projects (- (var-get total-verified-projects) u1))
      true
    )
    
    (ok project-id)
  )
)

;; Update project credits (for issued tracking)
(define-public (update-issued-credits (project-id uint) (issued-amount uint))
  (let 
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) ERR_PROJECT_NOT_FOUND))
    )
    ;; Only admin can update
    (asserts! (is-eq tx-sender (var-get registry-admin)) ERR_NOT_AUTHORIZED)
    ;; Project must be verified
    (asserts! (is-eq (get status project) STATUS_VERIFIED) ERR_PROJECT_SUSPENDED)
    ;; Can't issue more than total
    (asserts! (<= (+ (get issued-credits project) issued-amount) (get total-credits project)) ERR_INVALID_CREDITS_AMOUNT)
    
    ;; Update issued credits
    (map-set projects
      { project-id: project-id }
      (merge project { issued-credits: (+ (get issued-credits project) issued-amount) })
    )
    
    (ok true)
  )
)

;; Report project performance
(define-public (report-performance 
  (project-id uint) 
  (reporting-period uint)
  (credits-generated uint)
  (monitoring-report (string-ascii 200))
  (verification-body (string-ascii 100)))
  (let 
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) ERR_PROJECT_NOT_FOUND))
    )
    ;; Only project registrar or admin can report
    (asserts! (or 
      (is-eq tx-sender (get registrar project))
      (is-eq tx-sender (var-get registry-admin))
    ) ERR_NOT_AUTHORIZED)
    
    ;; Project must be verified
    (asserts! (is-eq (get status project) STATUS_VERIFIED) ERR_PROJECT_SUSPENDED)
    
    ;; Record performance data
    (map-set project-performance
      { project-id: project-id, reporting-period: reporting-period }
      {
        credits-generated: credits-generated,
        monitoring-report: monitoring-report,
        verification-body: verification-body,
        report-date: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Read-only functions for querying data

(define-read-only (get-project (project-id uint))
  (ok (map-get? projects { project-id: project-id }))
)

(define-read-only (get-project-category (project-id uint))
  (ok (map-get? project-category-mapping { project-id: project-id }))
)

(define-read-only (get-project-performance (project-id uint) (reporting-period uint))
  (ok (map-get? project-performance { project-id: project-id, reporting-period: reporting-period }))
)

(define-read-only (get-category-info (category (string-ascii 50)))
  (ok (map-get? project-categories { category: category }))
)

(define-read-only (get-registry-stats)
  (ok {
    total-registered: (var-get total-registered-projects),
    total-verified: (var-get total-verified-projects),
    total-project-credits: (var-get total-project-credits),
    next-project-id: (var-get next-project-id)
  })
)

;; Project status checking
(define-read-only (is-project-verified (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok (is-eq (get status project) STATUS_VERIFIED))
    ERR_PROJECT_NOT_FOUND
  )
)

(define-read-only (is-project-suspended (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok (is-eq (get status project) STATUS_SUSPENDED))
    ERR_PROJECT_NOT_FOUND
  )
)

;; Get projects by status
(define-read-only (get-project-status (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok (get status project))
    ERR_PROJECT_NOT_FOUND
  )
)

;; Get available credits for a project
(define-read-only (get-available-credits (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok (- (get total-credits project) (get issued-credits project)))
    ERR_PROJECT_NOT_FOUND
  )
)

;; List all methodologies
(define-read-only (get-methodologies-list)
  (ok (list
    "Afforestation/Reforestation"
    "Forest Management"
    "Renewable Energy"
    "Energy Efficiency"
    "Methane Capture"
    "Waste Management"
    "Soil Carbon"
    "Direct Air Capture"
  ))
)

;; title: carbon-registry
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

