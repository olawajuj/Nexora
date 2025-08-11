;; Nexora: Bitcoin-Backed Cosmic Energy Synthetic Assets
;; Core contract that allows users to harvest cosmic energy synthetic assets backed by Bitcoin

(define-constant cosmic-architect tx-sender)
(define-constant err-architect-only (err u300))
(define-constant err-insufficient-energy (err u301))
(define-constant err-minimum-harvest (err u302))
(define-constant err-maximum-harvest (err u303))
(define-constant err-invalid-spectrum (err u304))
(define-constant err-unstable-resonance (err u305))
(define-constant err-nexus-not-found (err u306))
(define-constant err-unauthorized-conduit (err u307))
(define-constant err-outdated-frequency (err u308))
(define-constant err-flux-transfer-failed (err u309))
(define-constant err-nexus-still-charged (err u310))
(define-constant err-invalid-resonance-fee (err u311))
(define-constant err-constellation-only (err u312))
(define-constant err-observer-only (err u313))
(define-constant err-starforge-dormant (err u314))
(define-constant err-charging-cycle (err u315))

;; Define minimum resonance ratio (200%)
(define-constant min-resonance-ratio u200)

;; Define minimum and maximum harvest amounts
(define-constant min-harvest-amount u25000000) ;; 0.25 STX
(define-constant max-harvest-amount u50000000000000) ;; 500,000 STX

;; Frequency calibration time in blocks
(define-constant frequency-calibration-blocks u100) ;; ~16.7 hours

;; Protocol resonance settings (basis points - 100 = 1%)
(define-data-var harvesting-resonance uint u90) ;; 0.9% resonance on harvesting
(define-data-var discharge-resonance uint u60) ;; 0.6% resonance on discharge
(define-data-var instability-penalty uint u800) ;; 8% penalty on instability

;; Protocol energy reserves tracking
(define-data-var total-cosmic-reserves uint u0)

;; StarForge activation control
(define-data-var starforge-dormant bool false)

;; Constellation control
(define-map authorized-constellation 
  { guardian: principal }
  { can-modulate-params: bool }
)

;; Observer control
(define-map authorized-observers
  { observer: principal }
  { can-calibrate-frequencies: bool }
)

;; Charging cycles for operations (in blocks)
(define-data-var discharge-charging-cycle uint u20) ;; ~200 minutes

;; Define supported cosmic spectrums
(define-map supported-spectrums
  { spectrum-id: (string-ascii 10) }
  { 
    is-active: bool,
    wavelength: uint
  }
)

;; Define frequency calibration directly in this contract
(define-map spectrum-frequencies
  { spectrum-id: (string-ascii 10) }
  {
    frequency: uint,
    last-calibrated: uint,
    observer: principal
  }
)

;; Track user energy nexuses
(define-map user-nexuses
  { harvester: principal, spectrum-id: (string-ascii 10) }
  {
    energy-core: uint,
    cosmic-tokens: uint,
    nexus-birth: uint,
    last-resonance: uint
  }
)

;; Keep track of total amounts
(define-map spectrum-totals
  { spectrum-id: (string-ascii 10) }
  {
    total-energy: uint,
    total-tokens: uint
  }
)

;; Contract constellation functions

;; Add a guardian
(define-public (ascend-guardian (guardian principal))
  (begin
    (asserts! (is-eq tx-sender cosmic-architect) err-architect-only)
    (map-set authorized-constellation
      { guardian: guardian }
      { can-modulate-params: true }
    )
    (ok true)
  )
)

;; Remove a guardian
(define-public (descend-guardian (guardian principal))
  (begin
    (asserts! (is-eq tx-sender cosmic-architect) err-architect-only)
    (map-delete authorized-constellation { guardian: guardian })
    (ok true)
  )
)

;; Add an observer
(define-public (commission-observer (observer principal))
  (begin
    (asserts! (is-eq tx-sender cosmic-architect) err-architect-only)
    (map-set authorized-observers
      { observer: observer }
      { can-calibrate-frequencies: true }
    )
    (ok true)
  )
)

;; Remove an observer
(define-public (decommission-observer (observer principal))
  (begin
    (asserts! (is-eq tx-sender cosmic-architect) err-architect-only)
    (map-delete authorized-observers { observer: observer })
    (ok true)
  )
)

;; Emergency dormant starforge
(define-public (set-starforge-state (dormant bool))
  (begin
    (asserts! (is-authorized-guardian) err-constellation-only)
    (var-set starforge-dormant dormant)
    (ok dormant)
  )
)

;; Update protocol resonances
(define-public (modulate-cosmic-resonances (new-harvesting-resonance uint) (new-discharge-resonance uint) (new-instability-penalty uint))
  (begin
    (asserts! (is-authorized-guardian) err-constellation-only)
    ;; Validate resonance ranges (max 9% for regular fees, max 15% for instability)
    (asserts! (and (<= new-harvesting-resonance u900) (<= new-discharge-resonance u900)) err-invalid-resonance-fee)
    (asserts! (<= new-instability-penalty u1500) err-invalid-resonance-fee)
    
    (var-set harvesting-resonance new-harvesting-resonance)
    (var-set discharge-resonance new-discharge-resonance)
    (var-set instability-penalty new-instability-penalty)
    (ok true)
  )
)

;; Update charging cycles
(define-public (adjust-charging-cycles (new-discharge-charging-cycle uint))
  (begin
    (asserts! (is-authorized-guardian) err-constellation-only)
    (var-set discharge-charging-cycle new-discharge-charging-cycle)
    (ok true)
  )
)

;; Withdraw cosmic reserves
(define-public (harvest-cosmic-reserves (recipient principal))
  (let
    (
      (reserve-amount (var-get total-cosmic-reserves))
    )
    (asserts! (is-eq tx-sender cosmic-architect) err-architect-only)
    (asserts! (> reserve-amount u0) err-insufficient-energy)
    
    ;; Reset reserves
    (var-set total-cosmic-reserves u0)
    
    ;; Transfer reserves to recipient
    (try! (as-contract (stx-transfer? reserve-amount (as-contract tx-sender) recipient)))
    
    (ok reserve-amount)
  )
)

;; Initialize supported cosmic spectrums
(define-public (attune-spectrum (spectrum-id (string-ascii 10)) (wavelength uint))
  (begin
    (asserts! (is-eq tx-sender cosmic-architect) err-architect-only)
    (map-set supported-spectrums
      { spectrum-id: spectrum-id }
      {
        is-active: true,
        wavelength: wavelength
      }
    )
    (map-set spectrum-totals
      { spectrum-id: spectrum-id }
      {
        total-energy: u0,
        total-tokens: u0
      }
    )
    (ok true)
  )
)

;; Update frequency calibration (can be done by cosmic architect or authorized observers)
(define-public (calibrate-frequency (spectrum-id (string-ascii 10)) (frequency uint))
  (let
    (
      (spectrum (unwrap! (get-spectrum-info spectrum-id) err-invalid-spectrum))
      (current-frequency-data (default-to 
                            { frequency: u0, last-calibrated: u0, observer: cosmic-architect }
                            (map-get? spectrum-frequencies { spectrum-id: spectrum-id })))
    )
    ;; Check if observer is authorized
    (asserts! (is-authorized-observer) err-observer-only)
    (asserts! (is-eq (get is-active spectrum) true) err-invalid-spectrum)
    
    ;; Set the new frequency
    (map-set spectrum-frequencies
      { spectrum-id: spectrum-id }
      {
        frequency: frequency,
        last-calibrated: stacks-block-height,
        observer: tx-sender
      }
    )
    
    (ok frequency)
  )
)

;; Get frequency from the internal calibration feed
(define-read-only (get-spectrum-frequency (spectrum-id (string-ascii 10)))
  (let
    (
      (frequency-data (unwrap! (map-get? spectrum-frequencies { spectrum-id: spectrum-id }) err-invalid-spectrum))
      (last-calibrated (get last-calibrated frequency-data))
      (calibration-age (- stacks-block-height last-calibrated))
    )
    ;; Check if frequency is fresh enough
    (asserts! (< calibration-age frequency-calibration-blocks) err-outdated-frequency)
    
    (ok {
      frequency: (get frequency frequency-data),
      last-calibrated: last-calibrated
    })
  )
)

;; Helper to calculate resonance fee
(define-read-only (calculate-resonance-fee (amount uint) (resonance-rate uint))
  (/ (* amount resonance-rate) u10000)
)

;; Harvest new synthetic cosmic energy position
(define-public (harvest-cosmic-tokens 
    (spectrum-id (string-ascii 10)) 
    (energy-amount uint) 
    (token-amount uint))
  (let
    (
      (spectrum (unwrap! (get-spectrum-info spectrum-id) err-invalid-spectrum))
      (frequency-result (unwrap! (get-spectrum-frequency spectrum-id) err-invalid-spectrum))
      (spectrum-frequency (get frequency frequency-result))
      (resonance-amount (calculate-resonance-fee energy-amount (var-get harvesting-resonance)))
      (effective-energy (- energy-amount resonance-amount))
      (energy-value (* effective-energy u100000000))
      (token-value (* token-amount spectrum-frequency))
      (resonance-ratio (/ (* energy-value u100) token-value))
      (harvester-key { harvester: tx-sender, spectrum-id: spectrum-id })
      (spectrum-key { spectrum-id: spectrum-id })
      (existing-totals (default-to { total-energy: u0, total-tokens: u0 } 
                      (map-get? spectrum-totals spectrum-key)))
      (existing-nexus (map-get? user-nexuses harvester-key))
    )
    ;; Check if starforge is dormant
    (asserts! (not (var-get starforge-dormant)) err-starforge-dormant)
    
    ;; Check if token position would be valid
    (asserts! (>= token-amount min-harvest-amount) err-minimum-harvest)
    (asserts! (<= token-amount max-harvest-amount) err-maximum-harvest)
    (asserts! (>= resonance-ratio min-resonance-ratio) err-insufficient-energy)
    (asserts! (is-eq (get is-active spectrum) true) err-invalid-spectrum)
    
    ;; Transfer energy from user to contract
    (try! (stx-transfer? energy-amount tx-sender (as-contract tx-sender)))
    
    ;; Update cosmic reserves
    (var-set total-cosmic-reserves (+ (var-get total-cosmic-reserves) resonance-amount))
    
    ;; Create or update nexus
    (match existing-nexus
      existing-pos ;; Update existing nexus
      (map-set user-nexuses
        harvester-key
        {
          energy-core: (+ (get energy-core existing-pos) effective-energy),
          cosmic-tokens: (+ (get cosmic-tokens existing-pos) token-amount),
          nexus-birth: (get nexus-birth existing-pos),
          last-resonance: stacks-block-height
        }
      )
      ;; Create new nexus
      (map-set user-nexuses
        harvester-key
        {
          energy-core: effective-energy,
          cosmic-tokens: token-amount,
          nexus-birth: stacks-block-height,
          last-resonance: stacks-block-height
        }
      )
    )
    
    ;; Update spectrum totals
    (map-set spectrum-totals
      spectrum-key
      {
        total-energy: (+ (get total-energy existing-totals) effective-energy),
        total-tokens: (+ (get total-tokens existing-totals) token-amount)
      }
    )
    
    ;; Return success
    (ok token-amount)
  )
)

;; Add energy to an existing nexus
(define-public (amplify-nexus (spectrum-id (string-ascii 10)) (amount uint))
  (let
    (
      (harvester-key { harvester: tx-sender, spectrum-id: spectrum-id })
      (nexus (unwrap! (map-get? user-nexuses harvester-key) err-nexus-not-found))
      (spectrum-key { spectrum-id: spectrum-id })
      (existing-totals (default-to { total-energy: u0, total-tokens: u0 }
                      (map-get? spectrum-totals spectrum-key)))
      (new-energy-core (+ (get energy-core nexus) amount))
    )
    ;; Check if starforge is dormant
    (asserts! (not (var-get starforge-dormant)) err-starforge-dormant)
    
    ;; Transfer additional energy
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update nexus
    (map-set user-nexuses
      harvester-key
      {
        energy-core: new-energy-core,
        cosmic-tokens: (get cosmic-tokens nexus),
        nexus-birth: (get nexus-birth nexus),
        last-resonance: stacks-block-height
      }
    )
    
    ;; Update spectrum totals
    (map-set spectrum-totals
      spectrum-key
      {
        total-energy: (+ (get total-energy existing-totals) amount),
        total-tokens: (get total-tokens existing-totals)
      }
    )
    
    (ok new-energy-core)
  )
)

;; Discharge cosmic tokens and reclaim energy
(define-public (discharge-cosmic-tokens (spectrum-id (string-ascii 10)) (token-amount uint))
  (let
    (
      (harvester-key { harvester: tx-sender, spectrum-id: spectrum-id })
      (nexus (unwrap! (map-get? user-nexuses harvester-key) err-nexus-not-found))
      (spectrum-key { spectrum-id: spectrum-id })
      (existing-totals (default-to { total-energy: u0, total-tokens: u0 }
                       (map-get? spectrum-totals spectrum-key)))
      (nexus-tokens (get cosmic-tokens nexus))
      (nexus-energy (get energy-core nexus))
      (last-resonance (get last-resonance nexus))
      (blocks-since-resonance (- stacks-block-height last-resonance))
    )
    ;; Check if starforge is dormant
    (asserts! (not (var-get starforge-dormant)) err-starforge-dormant)
    
    ;; Check discharge charging cycle
    (asserts! (>= blocks-since-resonance (var-get discharge-charging-cycle)) err-charging-cycle)
    
    ;; Check if user has enough tokens
    (asserts! (<= token-amount nexus-tokens) err-insufficient-energy)
    
    ;; Calculate energy to return based on the proportion of tokens being discharged
    (let
      (
        (discharge-ratio (/ (* token-amount u100000000) nexus-tokens))
        (energy-to-return (/ (* nexus-energy discharge-ratio) u100000000))
        (resonance-amount (calculate-resonance-fee energy-to-return (var-get discharge-resonance)))
        (net-energy-return (- energy-to-return resonance-amount))
        (remaining-tokens (- nexus-tokens token-amount))
        (remaining-energy (- nexus-energy energy-to-return))
      )
      ;; Update cosmic reserves
      (var-set total-cosmic-reserves (+ (var-get total-cosmic-reserves) resonance-amount))
      
      ;; If discharging all, delete the nexus
      (if (is-eq remaining-tokens u0)
        (begin
          (map-delete user-nexuses harvester-key)
          
          ;; Update spectrum totals
          (map-set spectrum-totals
            spectrum-key
            {
              total-energy: (- (get total-energy existing-totals) nexus-energy),
              total-tokens: (- (get total-tokens existing-totals) nexus-tokens)
            }
          )
        )
        (begin
          ;; Update nexus with remaining amounts
          (map-set user-nexuses
            harvester-key
            {
              energy-core: remaining-energy,
              cosmic-tokens: remaining-tokens,
              nexus-birth: (get nexus-birth nexus),
              last-resonance: stacks-block-height
            }
          )
          
          ;; Update spectrum totals
          (map-set spectrum-totals
            spectrum-key
            {
              total-energy: (- (get total-energy existing-totals) energy-to-return),
              total-tokens: (- (get total-tokens existing-totals) token-amount)
            }
          )
        )
      )
      
      ;; Transfer energy back to user
      (try! (as-contract (stx-transfer? net-energy-return (as-contract tx-sender) tx-sender)))
      
      (ok {
        tokens-discharged: token-amount,
        energy-returned: net-energy-return,
        resonance-paid: resonance-amount
      })
    )
  )
)

;; Get resonance ratio helper function
(define-read-only (calculate-resonance-ratio (energy-amount uint) (token-amount uint) (spectrum-frequency uint))
  (let
    (
      (energy-value (* energy-amount u100000000))
      (token-value (* token-amount spectrum-frequency))
    )
    (/ (* energy-value u100) token-value)
  )
)

;; Helper functions for internal authorization checks
(define-read-only (is-authorized-guardian)
  (or 
    (is-eq tx-sender cosmic-architect)
    (is-some (map-get? authorized-constellation { guardian: tx-sender }))
  )
)

(define-read-only (is-authorized-observer)
  (or 
    (is-eq tx-sender cosmic-architect)
    (is-some (map-get? authorized-observers { observer: tx-sender }))
  )
)

;; Read-only functions for UI
(define-read-only (get-nexus (harvester principal) (spectrum-id (string-ascii 10)))
  (map-get? user-nexuses { harvester: harvester, spectrum-id: spectrum-id })
)

;; Get nexus info for a harvester
(define-read-only (get-nexus-info (harvester principal) (spectrum-id (string-ascii 10)))
  (let
    (
      (nexus (unwrap! (map-get? user-nexuses { harvester: harvester, spectrum-id: spectrum-id }) err-nexus-not-found))
    )
    (ok {
      energy-core: (get energy-core nexus),
      cosmic-tokens: (get cosmic-tokens nexus),
      nexus-birth: (get nexus-birth nexus),
      last-resonance: (get last-resonance nexus)
    })
  )
)

;; Public function that can be called to check the resonance ratio
(define-public (check-resonance-ratio (harvester principal) (spectrum-id (string-ascii 10)))
  (let
    (
      (nexus (unwrap! (map-get? user-nexuses { harvester: harvester, spectrum-id: spectrum-id }) err-nexus-not-found))
      (frequency-result (unwrap! (get-spectrum-frequency spectrum-id) err-invalid-spectrum))
      (spectrum-frequency (get frequency frequency-result))
    )
    (ok (calculate-resonance-ratio 
          (get energy-core nexus) 
          (get cosmic-tokens nexus) 
          spectrum-frequency))
  )
)

(define-read-only (get-spectrum-info (spectrum-id (string-ascii 10)))
  (map-get? supported-spectrums { spectrum-id: spectrum-id })
)

(define-read-only (get-spectrum-stats (spectrum-id (string-ascii 10)))
  (map-get? spectrum-totals { spectrum-id: spectrum-id })
)

(define-read-only (get-current-frequency (spectrum-id (string-ascii 10)))
  (map-get? spectrum-frequencies { spectrum-id: spectrum-id })
)

;; Protocol info functions
(define-read-only (get-cosmic-reserves)
  (var-get total-cosmic-reserves)
)

(define-read-only (get-resonance-rates)
  {
    harvesting-resonance: (var-get harvesting-resonance),
    discharge-resonance: (var-get discharge-resonance),
    instability-penalty: (var-get instability-penalty)
  }
)

(define-read-only (get-starforge-settings)
  {
    dormant: (var-get starforge-dormant),
    min-resonance-ratio: min-resonance-ratio,
    discharge-charging-cycle: (var-get discharge-charging-cycle),
    frequency-calibration: frequency-calibration-blocks
  }
)