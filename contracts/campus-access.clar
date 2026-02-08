;; CampusNet - Smart Campus Access Contract
;; A comprehensive system for managing campus access credentials and verification
;; Handles user registration, access permissions, and audit logging

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-USER-NOT-FOUND (err u101))
(define-constant ERR-USER-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-ROLE (err u103))
(define-constant ERR-ACCESS-DENIED (err u104))
(define-constant ERR-USER-INACTIVE (err u105))
(define-constant ERR-EXPIRED-ACCESS (err u106))
(define-constant ERR-INVALID-AREA (err u107))
(define-constant ERR-EMERGENCY-LOCKDOWN (err u108))
(define-constant ERR-INVALID-EXPIRY (err u109))
(define-constant ERR-ADMIN-REQUIRED (err u110))

;; Role constants
(define-constant ROLE-STUDENT "student")
(define-constant ROLE-FACULTY "faculty")
(define-constant ROLE-STAFF "staff")
(define-constant ROLE-VISITOR "visitor")
(define-constant ROLE-ADMIN "admin")

;; Access level constants
(define-constant ACCESS-LEVEL-BASIC u1)
(define-constant ACCESS-LEVEL-STANDARD u2)
(define-constant ACCESS-LEVEL-ELEVATED u3)
(define-constant ACCESS-LEVEL-ADMIN u4)
(define-constant ACCESS-LEVEL-EMERGENCY u5)

;; Data Variables
(define-data-var next-user-id uint u1)
(define-data-var total-users uint u0)
(define-data-var total-access-attempts uint u0)
(define-data-var emergency-lockdown bool false)
(define-data-var system-status (string-ascii 20) "active")

;; Data Maps
;; User information storage
(define-map users
  { user-id: uint }
  {
    principal: principal,
    role: (string-ascii 20),
    access-level: uint,
    registration-date: uint,
    expiry-date: uint,
    active: bool,
    last-access: uint
  }
)

;; Principal to user-id mapping
(define-map principal-to-user
  { principal: principal }
  { user-id: uint }
)

;; Area access permissions
(define-map area-access
  { user-id: uint, area: (string-ascii 50) }
  {
    granted: bool,
    granted-by: principal,
    grant-date: uint,
    access-type: (string-ascii 20)
  }
)

;; Access log for audit trail
(define-map access-log
  { log-id: uint }
  {
    user-id: uint,
    area: (string-ascii 50),
    timestamp: uint,
    success: bool,
    access-type: (string-ascii 20),
    ip-info: (optional (string-ascii 50))
  }
)

;; Admin users
(define-map admins
  { admin-principal: principal }
  {
    added-by: principal,
    added-date: uint,
    admin-level: uint
  }
)

;; Valid campus areas
(define-map valid-areas
  { area: (string-ascii 50) }
  {
    description: (string-ascii 100),
    required-level: uint,
    active: bool
  }
)

;; Access attempt counter
(define-data-var log-counter uint u0)

;; Private Functions

;; Check if caller is admin
(define-private (is-caller-admin)
  (or
    (is-eq tx-sender CONTRACT-OWNER)
    (is-some (map-get? admins { admin-principal: tx-sender }))
  )
)

;; Get role access level
(define-private (get-role-level (role (string-ascii 20)))
  (if (is-eq role ROLE-ADMIN)
    ACCESS-LEVEL-ADMIN
    (if (is-eq role ROLE-STAFF)
      ACCESS-LEVEL-ELEVATED
      (if (is-eq role ROLE-FACULTY)
        ACCESS-LEVEL-STANDARD
        (if (is-eq role ROLE-STUDENT)
          ACCESS-LEVEL-BASIC
          u0
        )
      )
    )
  )
)

;; Validate role string
(define-private (is-valid-role (role (string-ascii 20)))
  (or
    (is-eq role ROLE-STUDENT)
    (is-eq role ROLE-FACULTY)
    (is-eq role ROLE-STAFF)
    (is-eq role ROLE-VISITOR)
    (is-eq role ROLE-ADMIN)
  )
)

;; Log access attempt
(define-private (log-access-attempt (user-id uint) (area (string-ascii 50)) (success bool) (access-type (string-ascii 20)))
  (let (
    (log-id (var-get log-counter))
  )
    (var-set log-counter (+ log-id u1))
    (var-set total-access-attempts (+ (var-get total-access-attempts) u1))
    (map-set access-log
      { log-id: log-id }
      {
        user-id: user-id,
        area: area,
        timestamp: stacks-block-height,
        success: success,
        access-type: access-type,
        ip-info: none
      }
    )
    (ok log-id)
  )
)

;; Check if user access is expired
(define-private (is-access-expired (user-id uint))
  (match (map-get? users { user-id: user-id })
    user-data
    (> stacks-block-height (get expiry-date user-data))
    true
  )
)

;; Update user last access time
(define-private (update-last-access (user-id uint))
  (match (map-get? users { user-id: user-id })
    user-data
    (map-set users
      { user-id: user-id }
      (merge user-data { last-access: stacks-block-height })
    )
    false
  )
)

;; Public Functions

;; Initialize system with default areas
(define-public (initialize-system)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    ;; Add default campus areas
    (map-set valid-areas { area: "library" } { description: "Main Campus Library", required-level: ACCESS-LEVEL-BASIC, active: true })
    (map-set valid-areas { area: "laboratory" } { description: "Research Laboratories", required-level: ACCESS-LEVEL-STANDARD, active: true })
    (map-set valid-areas { area: "admin-office" } { description: "Administrative Offices", required-level: ACCESS-LEVEL-ELEVATED, active: true })
    (map-set valid-areas { area: "server-room" } { description: "IT Server Room", required-level: ACCESS-LEVEL-ADMIN, active: true })
    (map-set valid-areas { area: "emergency-exit" } { description: "Emergency Exit Systems", required-level: ACCESS-LEVEL-EMERGENCY, active: true })
    (ok true)
  )
)

;; Register a new user
(define-public (register-user (user-principal principal) (role (string-ascii 20)) (expiry-date uint))
  (let (
    (user-id (var-get next-user-id))
    (current-time stacks-block-height)
  )
    (asserts! (is-caller-admin) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? principal-to-user { principal: user-principal })) ERR-USER-ALREADY-EXISTS)
    (asserts! (is-valid-role role) ERR-INVALID-ROLE)
    (asserts! (> expiry-date current-time) ERR-INVALID-EXPIRY)
    
    ;; Create user record
    (map-set users
      { user-id: user-id }
      {
        principal: user-principal,
        role: role,
        access-level: (get-role-level role),
        registration-date: current-time,
        expiry-date: expiry-date,
        active: true,
        last-access: u0
      }
    )
    
    ;; Map principal to user-id
    (map-set principal-to-user
      { principal: user-principal }
      { user-id: user-id }
    )
    
    ;; Update counters
    (var-set next-user-id (+ user-id u1))
    (var-set total-users (+ (var-get total-users) u1))
    
    (ok user-id)
  )
)

;; Grant access to a specific area
(define-public (grant-access (user-id uint) (area (string-ascii 50)) (access-type (string-ascii 20)))
  (begin
    (asserts! (is-caller-admin) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? users { user-id: user-id })) ERR-USER-NOT-FOUND)
    (asserts! (is-some (map-get? valid-areas { area: area })) ERR-INVALID-AREA)
    
    (map-set area-access
      { user-id: user-id, area: area }
      {
        granted: true,
        granted-by: tx-sender,
        grant-date: stacks-block-height,
        access-type: access-type
      }
    )
    
    (ok true)
  )
)

;; Revoke access to a specific area
(define-public (revoke-access (user-id uint) (area (string-ascii 50)))
  (begin
    (asserts! (is-caller-admin) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? users { user-id: user-id })) ERR-USER-NOT-FOUND)
    
    (map-delete area-access { user-id: user-id, area: area })
    
    (ok true)
  )
)

;; Verify access to an area
(define-public (verify-access (user-id uint) (area (string-ascii 50)))
  (let (
    (user-data (unwrap! (map-get? users { user-id: user-id }) ERR-USER-NOT-FOUND))
    (area-data (unwrap! (map-get? valid-areas { area: area }) ERR-INVALID-AREA))
    (access-data (map-get? area-access { user-id: user-id, area: area }))
  )
    ;; Check emergency lockdown
    (asserts! (not (var-get emergency-lockdown)) ERR-EMERGENCY-LOCKDOWN)
    
    ;; Check if user is active
    (asserts! (get active user-data) ERR-USER-INACTIVE)
    
    ;; Check if access is expired
    (asserts! (not (is-access-expired user-id)) ERR-EXPIRED-ACCESS)
    
    ;; Check area is active
    (asserts! (get active area-data) ERR-INVALID-AREA)
    
    (let (
      (has-specific-access (and (is-some access-data) (get granted (unwrap-panic access-data))))
      (has-level-access (>= (get access-level user-data) (get required-level area-data)))
      (access-granted (or has-specific-access has-level-access))
    )
      ;; Log the access attempt
      (unwrap-panic (log-access-attempt user-id area access-granted "verification"))
      
      ;; Update last access if successful
      (if access-granted
        (update-last-access user-id)
        false
      )
      
      (if access-granted
        (ok true)
        ERR-ACCESS-DENIED
      )
    )
  )
)

;; Update user role and access level
(define-public (update-user-role (user-id uint) (new-role (string-ascii 20)))
  (let (
    (user-data (unwrap! (map-get? users { user-id: user-id }) ERR-USER-NOT-FOUND))
  )
    (asserts! (is-caller-admin) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-role new-role) ERR-INVALID-ROLE)
    
    (map-set users
      { user-id: user-id }
      (merge user-data {
        role: new-role,
        access-level: (get-role-level new-role)
      })
    )
    
    (ok true)
  )
)

;; Deactivate user
(define-public (deactivate-user (user-id uint))
  (let (
    (user-data (unwrap! (map-get? users { user-id: user-id }) ERR-USER-NOT-FOUND))
  )
    (asserts! (is-caller-admin) ERR-NOT-AUTHORIZED)
    
    (map-set users
      { user-id: user-id }
      (merge user-data { active: false })
    )
    
    (ok true)
  )
)

;; Reactivate user
(define-public (reactivate-user (user-id uint))
  (let (
    (user-data (unwrap! (map-get? users { user-id: user-id }) ERR-USER-NOT-FOUND))
  )
    (asserts! (is-caller-admin) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-access-expired user-id)) ERR-EXPIRED-ACCESS)
    
    (map-set users
      { user-id: user-id }
      (merge user-data { active: true })
    )
    
    (ok true)
  )
)

;; Add new administrator
(define-public (add-admin (new-admin principal) (admin-level uint))
  (begin
    (asserts! (is-caller-admin) ERR-NOT-AUTHORIZED)
    (asserts! (<= admin-level u3) ERR-INVALID-ROLE)
    
    (map-set admins
      { admin-principal: new-admin }
      {
        added-by: tx-sender,
        added-date: stacks-block-height,
        admin-level: admin-level
      }
    )
    
    (ok true)
  )
)

;; Remove administrator
(define-public (remove-admin (admin-principal principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq admin-principal CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
    
    (map-delete admins { admin-principal: admin-principal })
    
    (ok true)
  )
)

;; Emergency lockdown
(define-public (set-emergency-lockdown (enable bool))
  (begin
    (asserts! (is-caller-admin) ERR-NOT-AUTHORIZED)
    
    (var-set emergency-lockdown enable)
    (var-set system-status (if enable "lockdown" "active"))
    
    (ok true)
  )
)

;; Add or update campus area
(define-public (manage-area (area (string-ascii 50)) (description (string-ascii 100)) (required-level uint) (active bool))
  (begin
    (asserts! (is-caller-admin) ERR-NOT-AUTHORIZED)
    (asserts! (<= required-level ACCESS-LEVEL-EMERGENCY) ERR-INVALID-ROLE)
    
    (map-set valid-areas
      { area: area }
      {
        description: description,
        required-level: required-level,
        active: active
      }
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get user information by user-id
(define-read-only (get-user-info (user-id uint))
  (map-get? users { user-id: user-id })
)

;; Get user information by principal
(define-read-only (get-user-by-principal (user-principal principal))
  (match (map-get? principal-to-user { principal: user-principal })
    user-mapping
    (map-get? users { user-id: (get user-id user-mapping) })
    none
  )
)

;; Check if principal is admin
(define-read-only (is-admin (check-principal principal))
  (or
    (is-eq check-principal CONTRACT-OWNER)
    (is-some (map-get? admins { admin-principal: check-principal }))
  )
)

;; Get access information for user and area
(define-read-only (get-access-info (user-id uint) (area (string-ascii 50)))
  (map-get? area-access { user-id: user-id, area: area })
)

;; Get area information
(define-read-only (get-area-info (area (string-ascii 50)))
  (map-get? valid-areas { area: area })
)

;; Get access log entry
(define-read-only (get-access-log (log-id uint))
  (map-get? access-log { log-id: log-id })
)

;; Get total users count
(define-read-only (get-total-users)
  (var-get total-users)
)

;; Get total access attempts
(define-read-only (get-total-access-attempts)
  (var-get total-access-attempts)
)

;; Get system status
(define-read-only (get-system-status)
  {
    status: (var-get system-status),
    emergency-lockdown: (var-get emergency-lockdown),
    total-users: (var-get total-users),
    total-access-attempts: (var-get total-access-attempts),
    contract-owner: CONTRACT-OWNER
  }
)

;; Get next user ID
(define-read-only (get-next-user-id)
  (var-get next-user-id)
)

;; Check if user exists by principal
(define-read-only (user-exists (user-principal principal))
  (is-some (map-get? principal-to-user { principal: user-principal }))
)

