;; title: worker-registry
;; version: 1.0.0
;; summary: Decentralized Worker Profile and Skill Registry
;; description: A comprehensive registry system for managing worker profiles, skills,
;;              portfolios, and verifications in a decentralized and portable manner
;;              that enables workers to maintain their credentials across platforms.

;; constants
(define-constant ERR_UNAUTHORIZED (err u300))
(define-constant ERR_NOT_FOUND (err u301))
(define-constant ERR_ALREADY_EXISTS (err u302))
(define-constant ERR_INVALID_INPUT (err u304))

;; Profile status constants
(define-constant PROFILE_STATUS_ACTIVE u1)

;; data vars
(define-data-var total-profiles uint u0)
(define-data-var next-profile-id uint u1)

;; data maps
(define-map worker-profiles
  { profile-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    bio: (string-ascii 500),
    location: (string-ascii 100),
    contact-info: (string-ascii 200),
    status: uint,
    visibility: bool,
    created-at: uint,
    updated-at: uint,
    total-skills: uint,
    reputation-score: uint
  }
)

(define-map profile-by-address
  { address: principal }
  { profile-id: uint }
)

(define-map worker-skills
  { profile-id: uint, skill-id: uint }
  {
    skill-name: (string-ascii 100),
    skill-category: (string-ascii 50),
    proficiency-level: uint,
    years-experience: uint,
    verified: bool,
    added-at: uint
  }
)

(define-map skill-endorsements
  { profile-id: uint, skill-id: uint, endorser: principal }
  {
    endorsement-date: uint,
    comments: (string-ascii 300)
  }
)

;; public functions

;; Create a new worker profile
(define-public (create-worker-profile (name (string-ascii 100)) (bio (string-ascii 500)) 
                                     (location (string-ascii 100)) (contact-info (string-ascii 200)))
  (let
    (
      (profile-owner tx-sender)
      (current-profile-id (var-get next-profile-id))
    )
    (asserts! (is-none (map-get? profile-by-address { address: profile-owner })) ERR_ALREADY_EXISTS)
    (asserts! (> (len name) u0) ERR_INVALID_INPUT)
    
    ;; Create profile
    (map-set worker-profiles
      { profile-id: current-profile-id }
      {
        owner: profile-owner,
        name: name,
        bio: bio,
        location: location,
        contact-info: contact-info,
        status: PROFILE_STATUS_ACTIVE,
        visibility: true,
        created-at: stacks-block-height,
        updated-at: stacks-block-height,
        total-skills: u0,
        reputation-score: u0
      }
    )
    
    ;; Create reverse lookup
    (map-set profile-by-address
      { address: profile-owner }
      { profile-id: current-profile-id }
    )
    
    ;; Update global counters
    (var-set total-profiles (+ (var-get total-profiles) u1))
    (var-set next-profile-id (+ current-profile-id u1))
    
    (ok current-profile-id)
  )
)

;; Add a skill to worker profile
(define-public (add-skill (skill-name (string-ascii 100)) (skill-category (string-ascii 50))
                         (proficiency-level uint) (years-experience uint))
  (let
    (
      (caller tx-sender)
      (profile-lookup (map-get? profile-by-address { address: caller }))
    )
    (asserts! (is-some profile-lookup) ERR_NOT_FOUND)
    (asserts! (> (len skill-name) u0) ERR_INVALID_INPUT)
    (asserts! (<= proficiency-level u5) ERR_INVALID_INPUT) ;; Max proficiency level
    
    (let
      (
        (profile-id (get profile-id (unwrap! profile-lookup ERR_NOT_FOUND)))
        (profile-data (unwrap! (map-get? worker-profiles { profile-id: profile-id }) ERR_NOT_FOUND))
        (skill-id (+ (get total-skills profile-data) u1))
      )
      ;; Add skill to profile
      (map-set worker-skills
        { profile-id: profile-id, skill-id: skill-id }
        {
          skill-name: skill-name,
          skill-category: skill-category,
          proficiency-level: proficiency-level,
          years-experience: years-experience,
          verified: false,
          added-at: stacks-block-height
        }
      )
      
      ;; Update profile skill count
      (map-set worker-profiles
        { profile-id: profile-id }
        (merge profile-data {
          total-skills: skill-id,
          updated-at: stacks-block-height
        })
      )
      
      (ok skill-id)
    )
  )
)

;; Endorse a skill
(define-public (endorse-skill (profile-id uint) (skill-id uint) (comments (string-ascii 300)))
  (let
    (
      (endorser tx-sender)
      (skill-data (unwrap! (map-get? worker-skills { profile-id: profile-id, skill-id: skill-id }) ERR_NOT_FOUND))
    )
    ;; Record endorsement
    (map-set skill-endorsements
      { profile-id: profile-id, skill-id: skill-id, endorser: endorser }
      {
        endorsement-date: stacks-block-height,
        comments: comments
      }
    )
    
    (ok true)
  )
)

;; Update profile information
(define-public (update-profile (bio (string-ascii 500)) (location (string-ascii 100)) (contact-info (string-ascii 200)))
  (let
    (
      (caller tx-sender)
      (profile-lookup (map-get? profile-by-address { address: caller }))
    )
    (asserts! (is-some profile-lookup) ERR_NOT_FOUND)
    
    (let
      (
        (profile-id (get profile-id (unwrap! profile-lookup ERR_NOT_FOUND)))
        (profile-data (unwrap! (map-get? worker-profiles { profile-id: profile-id }) ERR_NOT_FOUND))
      )
      (map-set worker-profiles
        { profile-id: profile-id }
        (merge profile-data {
          bio: bio,
          location: location,
          contact-info: contact-info,
          updated-at: stacks-block-height
        })
      )
      
      (ok true)
    )
  )
)

;; Set profile visibility (public/private)
(define-public (set-profile-visibility (visible bool))
  (let
    (
      (caller tx-sender)
      (profile-lookup (map-get? profile-by-address { address: caller }))
    )
    (asserts! (is-some profile-lookup) ERR_NOT_FOUND)
    
    (let
      (
        (profile-id (get profile-id (unwrap! profile-lookup ERR_NOT_FOUND)))
        (profile-data (unwrap! (map-get? worker-profiles { profile-id: profile-id }) ERR_NOT_FOUND))
      )
      (map-set worker-profiles
        { profile-id: profile-id }
        (merge profile-data {
          visibility: visible,
          updated-at: stacks-block-height
        })
      )
      
      (ok true)
    )
  )
)

;; read only functions

;; Get worker profile by address
(define-read-only (get-profile-by-address (address principal))
  (match (map-get? profile-by-address { address: address })
    profile-lookup (let
      (
        (profile-id (get profile-id profile-lookup))
        (profile-data (map-get? worker-profiles { profile-id: profile-id }))
      )
      (if (is-some profile-data)
        (if (get visibility (unwrap-panic profile-data))
          profile-data
          none)
        none)
    )
    none
  )
)

;; Get worker profile by ID
(define-read-only (get-profile-by-id (profile-id uint))
  (match (map-get? worker-profiles { profile-id: profile-id })
    profile-data (if (get visibility profile-data)
      (some profile-data)
      none)
    none
  )
)

;; Get skill information
(define-read-only (get-skill-info (profile-id uint) (skill-id uint))
  (map-get? worker-skills { profile-id: profile-id, skill-id: skill-id })
)

;; Get skill endorsement
(define-read-only (get-skill-endorsement (profile-id uint) (skill-id uint) (endorser principal))
  (map-get? skill-endorsements { profile-id: profile-id, skill-id: skill-id, endorser: endorser })
)

;; Get registry statistics
(define-read-only (get-registry-stats)
  {
    total-profiles: (var-get total-profiles),
    next-profile-id: (var-get next-profile-id)
  }
)

;; Get total count of profiles
(define-read-only (get-total-profiles)
  (var-get total-profiles)
)

;; Check if profile exists for address
(define-read-only (has-profile (address principal))
  (is-some (map-get? profile-by-address { address: address }))
)
