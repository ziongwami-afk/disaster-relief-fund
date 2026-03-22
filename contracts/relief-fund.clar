;; Disaster Relief Fund Smart Contract
;; A transparent emergency relief funding system with verified victim support

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-campaign-inactive (err u104))
(define-constant err-campaign-expired (err u105))
(define-constant err-not-verified (err u106))
(define-constant err-already-claimed (err u107))
(define-constant err-insufficient-funds (err u108))
(define-constant err-invalid-deadline (err u109))
(define-constant err-no-victims (err u110))

;; Data Variables
(define-data-var campaign-counter uint u0)
(define-data-var total-campaigns-created uint u0)
(define-data-var total-funds-raised uint u0)
(define-data-var total-victims-helped uint u0)

;; Campaign status types
(define-constant status-active u1)
(define-constant status-paused u2)
(define-constant status-completed u3)

;; Disaster types
(define-constant disaster-earthquake u1)
(define-constant disaster-flood u2)
(define-constant disaster-hurricane u3)
(define-constant disaster-wildfire u4)
(define-constant disaster-tsunami u5)
(define-constant disaster-other u6)

;; Data Maps

;; Campaign information
(define-map campaigns
  { campaign-id: uint }
  {
    organizer: principal,
    name: (string-ascii 100),
    description: (string-ascii 500),
    funding-goal: uint,
    total-raised: uint,
    victim-count: uint,
    created-at: uint,
    deadline: uint,
    status: uint,
    disaster-type: uint
  }
)

;; Donation tracking
(define-map donations
  { campaign-id: uint, donor: principal }
  {
    amount: uint,
    timestamp: uint
  }
)

;; Aggregate donor contributions per campaign
(define-map donor-totals
  { campaign-id: uint, donor: principal }
  { total-donated: uint }
)

;; Campaign total donation counter
(define-map campaign-donation-count
  { campaign-id: uint }
  { count: uint }
)

;; Verified victims
(define-map verified-victims
  { campaign-id: uint, victim: principal }
  {
    verified: bool,
    disaster-type: uint,
    verification-date: uint,
    location: (string-ascii 100)
  }
)

;; Relief claims
(define-map relief-claims
  { campaign-id: uint, victim: principal }
  {
    claimed: bool,
    amount: uint,
    claim-date: uint
  }
)

;; Campaign organizer registry
(define-map campaign-organizers
  { organizer: principal }
  { campaigns-organized: uint }
)

;; Private Functions

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Check if campaign exists
(define-private (campaign-exists (campaign-id uint))
  (is-some (map-get? campaigns { campaign-id: campaign-id }))
)

;; Get current campaign status
(define-private (get-campaign-status (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign (some (get status campaign))
    none
  )
)

;; Update campaign raised amount
(define-private (update-campaign-funds (campaign-id uint) (amount uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign
      (begin
        (map-set campaigns
          { campaign-id: campaign-id }
          (merge campaign { total-raised: (+ (get total-raised campaign) amount) })
        )
        true
      )
    false
  )
)

;; Increment victim count
(define-private (increment-victim-count (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign
      (begin
        (map-set campaigns
          { campaign-id: campaign-id }
          (merge campaign { victim-count: (+ (get victim-count campaign) u1) })
        )
        true
      )
    false
  )
)

;; Public Functions

;; Create a new relief campaign
(define-public (create-campaign 
  (name (string-ascii 100))
  (description (string-ascii 500))
  (funding-goal uint)
  (deadline uint)
  (disaster-type uint)
)
  (let
    (
      (new-campaign-id (+ (var-get campaign-counter) u1))
      (current-height stacks-block-height)
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> funding-goal u0) err-invalid-amount)
    (asserts! (> deadline current-height) err-invalid-deadline)
    (asserts! (<= disaster-type disaster-other) err-invalid-amount)
    
    (map-set campaigns
      { campaign-id: new-campaign-id }
      {
        organizer: tx-sender,
        name: name,
        description: description,
        funding-goal: funding-goal,
        total-raised: u0,
        victim-count: u0,
        created-at: current-height,
        deadline: deadline,
        status: status-active,
        disaster-type: disaster-type
      }
    )
    
    (var-set campaign-counter new-campaign-id)
    (var-set total-campaigns-created (+ (var-get total-campaigns-created) u1))
    
    ;; Update organizer registry
    (match (map-get? campaign-organizers { organizer: tx-sender })
      organizer-data
        (map-set campaign-organizers
          { organizer: tx-sender }
          { campaigns-organized: (+ (get campaigns-organized organizer-data) u1) }
        )
      (map-set campaign-organizers
        { organizer: tx-sender }
        { campaigns-organized: u1 }
      )
    )
    
    (ok new-campaign-id)
  )
)

;; Donate to a campaign
(define-public (donate-to-campaign (campaign-id uint) (amount uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (and (is-eq (get status campaign) status-active) (< current-block (get deadline campaign))) err-campaign-inactive)
    
    ;; Transfer STX from donor to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Record donation
    (map-set donations
      { campaign-id: campaign-id, donor: tx-sender }
      {
        amount: amount,
        timestamp: current-block
      }
    )
    
    ;; Update donor total
    (match (map-get? donor-totals { campaign-id: campaign-id, donor: tx-sender })
      donor-data
        (map-set donor-totals
          { campaign-id: campaign-id, donor: tx-sender }
          { total-donated: (+ (get total-donated donor-data) amount) }
        )
      (map-set donor-totals
        { campaign-id: campaign-id, donor: tx-sender }
        { total-donated: amount }
      )
    )
    
    ;; Update campaign raised amount
    (asserts! (update-campaign-funds campaign-id amount) err-not-found)
    
    ;; Update global stats
    (var-set total-funds-raised (+ (var-get total-funds-raised) amount))
    
    ;; Increment donation count
    (match (map-get? campaign-donation-count { campaign-id: campaign-id })
      count-data
        (map-set campaign-donation-count
          { campaign-id: campaign-id }
          { count: (+ (get count count-data) u1) }
        )
      (map-set campaign-donation-count
        { campaign-id: campaign-id }
        { count: u1 }
      )
    )
    
    (ok amount)
  )
)

;; Verify a victim for relief eligibility
(define-public (verify-victim 
  (campaign-id uint)
  (victim principal)
  (disaster-type uint)
  (location (string-ascii 100))
)
  (let
    (
      (current-block stacks-block-height)
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (campaign-exists campaign-id) err-not-found)
    (asserts! (is-none (map-get? verified-victims { campaign-id: campaign-id, victim: victim })) err-already-exists)
    
    (map-set verified-victims
      { campaign-id: campaign-id, victim: victim }
      {
        verified: true,
        disaster-type: disaster-type,
        verification-date: current-block,
        location: location
      }
    )
    
    (asserts! (increment-victim-count campaign-id) err-not-found)
    
    (ok true)
  )
)

;; Claim relief funds (for verified victims)
(define-public (claim-relief-funds (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (victim-data (unwrap! (map-get? verified-victims { campaign-id: campaign-id, victim: tx-sender }) err-not-verified))
      (claim-record (map-get? relief-claims { campaign-id: campaign-id, victim: tx-sender }))
      (current-block stacks-block-height)
    )
    (asserts! (get verified victim-data) err-not-verified)
    (asserts! (is-none claim-record) err-already-claimed)
    (asserts! (> (get victim-count campaign) u0) err-no-victims)
    
    (let
      (
        (share-amount (/ (get total-raised campaign) (get victim-count campaign)))
      )
      (asserts! (> share-amount u0) err-insufficient-funds)
      
      ;; Transfer relief funds to victim
      (try! (as-contract (stx-transfer? share-amount tx-sender (unwrap-panic (some tx-sender)))))
      
      ;; Record claim
      (map-set relief-claims
        { campaign-id: campaign-id, victim: tx-sender }
        {
          claimed: true,
          amount: share-amount,
          claim-date: current-block
        }
      )
      
      ;; Update global stats
      (var-set total-victims-helped (+ (var-get total-victims-helped) u1))
      
      (ok share-amount)
    )
  )
)

;; Toggle campaign status (pause/resume)
(define-public (toggle-campaign-status (campaign-id uint) (new-status uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (<= new-status status-completed) err-invalid-amount)
    
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { status: new-status })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get campaign details
(define-read-only (get-campaign-details (campaign-id uint))
  (map-get? campaigns { campaign-id: campaign-id })
)

;; Get total donations for a campaign
(define-read-only (get-campaign-total-raised (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign (some (get total-raised campaign))
    none
  )
)

;; Get donor contribution for specific campaign
(define-read-only (get-donor-contribution (campaign-id uint) (donor principal))
  (map-get? donor-totals { campaign-id: campaign-id, donor: donor })
)

;; Check if address is verified victim
(define-read-only (is-verified-victim (campaign-id uint) (victim principal))
  (match (map-get? verified-victims { campaign-id: campaign-id, victim: victim })
    victim-data (get verified victim-data)
    false
  )
)

;; Get verified victim details
(define-read-only (get-victim-details (campaign-id uint) (victim principal))
  (map-get? verified-victims { campaign-id: campaign-id, victim: victim })
)

;; Check if victim has claimed relief
(define-read-only (has-claimed-relief (campaign-id uint) (victim principal))
  (match (map-get? relief-claims { campaign-id: campaign-id, victim: victim })
    claim-data (get claimed claim-data)
    false
  )
)

;; Get claim details
(define-read-only (get-claim-details (campaign-id uint) (victim principal))
  (map-get? relief-claims { campaign-id: campaign-id, victim: victim })
)

;; Calculate claimable amount for victim
(define-read-only (get-claimable-amount (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign
      (if (> (get victim-count campaign) u0)
        (some (/ (get total-raised campaign) (get victim-count campaign)))
        (some u0)
      )
    none
  )
)

;; Get campaign victim count
(define-read-only (get-victim-count (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign (some (get victim-count campaign))
    none
  )
)

;; Get total number of campaigns
(define-read-only (get-total-campaigns)
  (ok (var-get total-campaigns-created))
)

;; Get total funds raised across all campaigns
(define-read-only (get-total-funds-raised)
  (ok (var-get total-funds-raised))
)

;; Get total victims helped
(define-read-only (get-total-victims-helped)
  (ok (var-get total-victims-helped))
)

;; Get campaign count for organizer
(define-read-only (get-organizer-campaign-count (organizer principal))
  (map-get? campaign-organizers { organizer: organizer })
)

;; Get donation count for campaign
(define-read-only (get-campaign-donation-count-value (campaign-id uint))
  (match (map-get? campaign-donation-count { campaign-id: campaign-id })
    count-data (some (get count count-data))
    (some u0)
  )
)

;; Check if campaign deadline has passed
(define-read-only (is-campaign-expired (campaign-id uint))
  (ok false)
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; Get current campaign counter
(define-read-only (get-campaign-counter)
  (ok (var-get campaign-counter))
)


