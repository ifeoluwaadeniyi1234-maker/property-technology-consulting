
(define-constant ASSESSMENT_FEE u5000)
(define-constant IMPLEMENTATION_DEPOSIT u10000)
(define-constant MAX_VENDORS u50)

(define-data-var consultant-id-nonce uint u0)
(define-data-var assessment-id-nonce uint u0)
(define-data-var vendor-id-nonce uint u0)
(define-data-var completed-projects uint u0)

(define-map consultants
  { id: uint }
  {
    principal: principal,
    name: (string-ascii 64),
    specialization: (string-ascii 256),
    assessments-completed: uint,
    success-rate: uint
  }
)

(define-map tech-assessments
  { id: uint }
  {
    client: principal,
    consultant: principal,
    tech-stack: (string-ascii 256),
    assessment-date: uint,
    recommendations-count: uint,
    status: (string-ascii 32)
  }
)

(define-map vendors
  { id: uint }
  {
    name: (string-ascii 64),
    category: (string-ascii 32),
    rating: uint,
    integrations: uint,
    verified: bool
  }
)

(define-map implementation-plans
  { assessment-id: uint }
  {
    phase-count: uint,
    estimated-duration-days: uint,
    budget-allocated: uint,
    start-date: uint,
    status: (string-ascii 32)
  }
)

(define-map vendor-selections
  { implementation-id: uint, vendor-id: uint }
  {
    selected-at: uint,
    contract-value: uint,
    deployment-status: (string-ascii 32)
  }
)

(define-public (register-consultant (name (string-ascii 64)) (specialization (string-ascii 256)))
  (let ((consultant-id (var-get consultant-id-nonce)))
    (map-insert consultants
      { id: consultant-id }
      {
        principal: tx-sender,
        name: name,
        specialization: specialization,
        assessments-completed: u0,
        success-rate: u0
      }
    )
    (var-set consultant-id-nonce (+ consultant-id u1))
    (ok consultant-id)
  )
)

(define-public (conduct-assessment (client principal) (tech-stack (string-ascii 256)))
  (let ((assessment-id (var-get assessment-id-nonce)))
    (map-insert tech-assessments
      { id: assessment-id }
      {
        client: client,
        consultant: tx-sender,
        tech-stack: tech-stack,
        assessment-date: u0,
        recommendations-count: u0,
        status: "in-progress"
      }
    )
    (var-set assessment-id-nonce (+ assessment-id u1))
    (ok assessment-id)
  )
)

(define-public (register-vendor (name (string-ascii 64)) (category (string-ascii 32)))
  (let ((vendor-id (var-get vendor-id-nonce)))
    (map-insert vendors
      { id: vendor-id }
      {
        name: name,
        category: category,
        rating: u0,
        integrations: u0,
        verified: false
      }
    )
    (var-set vendor-id-nonce (+ vendor-id u1))
    (ok vendor-id)
  )
)

(define-public (verify-vendor (vendor-id uint))
  (match (map-get? vendors { id: vendor-id })
    vendor-data
      (begin
        (map-set vendors
          { id: vendor-id }
          (merge vendor-data { verified: true })
        )
        (ok true)
      )
    (err u1)
  )
)

(define-public (create-implementation-plan (assessment-id uint) (phase-count uint) (duration-days uint) (budget uint))
  (match (map-get? tech-assessments { id: assessment-id })
    assessment-data
      (if (is-eq (get consultant assessment-data) tx-sender)
        (begin
          (map-insert implementation-plans
            { assessment-id: assessment-id }
            {
              phase-count: phase-count,
              estimated-duration-days: duration-days,
              budget-allocated: budget,
              start-date: u0,
              status: "planned"
            }
          )
          (map-set tech-assessments
            { id: assessment-id }
            (merge assessment-data { status: "planning" })
          )
          (ok true)
        )
        (err u2)
      )
    (err u3)
  )
)

(define-public (select-vendor-for-implementation (implementation-id uint) (vendor-id uint) (contract-value uint))
  (match (map-get? vendors { id: vendor-id })
    vendor-data
      (if (get verified vendor-data)
        (begin
          (map-insert vendor-selections
            { implementation-id: implementation-id, vendor-id: vendor-id }
            {
              selected-at: u0,
              contract-value: contract-value,
              deployment-status: "pending"
            }
          )
          (ok true)
        )
        (err u4)
      )
    (err u5)
  )
)

(define-public (mark-implementation-complete (assessment-id uint))
  (match (map-get? implementation-plans { assessment-id: assessment-id })
    plan-data
      (begin
        (map-set implementation-plans
          { assessment-id: assessment-id }
          (merge plan-data { status: "completed" })
        )
        (var-set completed-projects (+ (var-get completed-projects) u1))
        (ok true)
      )
    (err u6)
  )
)

(define-public (get-assessment (assessment-id uint))
  (match (map-get? tech-assessments { id: assessment-id })
    assessment-data (ok assessment-data)
    (err u7)
  )
)

(define-read-only (get-completed-projects) (var-get completed-projects))

