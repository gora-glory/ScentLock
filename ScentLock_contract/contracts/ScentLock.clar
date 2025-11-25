;; title: ScentLock
;; version: 1.0.0
;; summary: On-chain trade secret registry for securing perfume and fragrance formula IP
;; description: This contract allows perfumers and fragrance creators to register and protect their
;; intellectual property by storing cryptographic hashes of their formulas on-chain, establishing
;; proof of creation and ownership without revealing the actual formula details.

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-FORMULA-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-REGISTERED (err u102))
(define-constant ERR-INVALID-HASH (err u103))
(define-constant ERR-NOT-OWNER (err u104))
(define-constant ERR-ALREADY-TRANSFERRED (err u105))
(define-constant ERR-INVALID-RECIPIENT (err u106))

;; data vars
(define-data-var formula-id-nonce uint u0)

;; data maps
;; Main registry mapping formula-id to formula details
(define-map formulas
    uint
    {
        formula-hash: (buff 32),
        owner: principal,
        name: (string-ascii 100),
        description: (string-utf8 500),
        registration-block: uint,
        registration-time: uint,
        is-active: bool
    }
)

;; Map formula hash to formula-id to prevent duplicate registrations
(define-map formula-hash-to-id (buff 32) uint)

;; Map owner to their formula IDs
(define-map owner-formulas principal (list 100 uint))

;; Map formula-id to transfer history
(define-map transfer-history
    uint
    (list 50 {from: principal, to: principal, block: uint})
)

;; public functions

;; Register a new fragrance formula
;; @param formula-hash: SHA256 hash of the formula (32 bytes)
;; @param name: Name of the fragrance
;; @param description: Description of the fragrance
;; @returns: formula-id of the newly registered formula
(define-public (register-formula (formula-hash (buff 32)) (name (string-ascii 100)) (description (string-utf8 500)))
    (let
        (
            (new-formula-id (+ (var-get formula-id-nonce) u1))
            (caller tx-sender)
        )
        ;; Validate inputs
        (asserts! (is-eq (len formula-hash) u32) ERR-INVALID-HASH)
        (asserts! (is-none (map-get? formula-hash-to-id formula-hash)) ERR-ALREADY-REGISTERED)

        ;; Store formula data
        (map-set formulas new-formula-id {
            formula-hash: formula-hash,
            owner: caller,
            name: name,
            description: description,
            registration-block: stacks-block-height,
            registration-time: burn-block-height,
            is-active: true
        })

        ;; Map hash to ID
        (map-set formula-hash-to-id formula-hash new-formula-id)

        ;; Add to owner's formula list
        (map-set owner-formulas caller
            (unwrap! (as-max-len? (append (default-to (list) (map-get? owner-formulas caller)) new-formula-id) u100) ERR-NOT-AUTHORIZED)
        )

        ;; Increment nonce
        (var-set formula-id-nonce new-formula-id)

        (ok new-formula-id)
    )
)

;; Transfer ownership of a formula
;; @param formula-id: ID of the formula to transfer
;; @param recipient: New owner of the formula
;; @returns: success response
(define-public (transfer-formula (formula-id uint) (recipient principal))
    (let
        (
            (formula-data (unwrap! (map-get? formulas formula-id) ERR-FORMULA-NOT-FOUND))
            (caller tx-sender)
            (current-history (default-to (list) (map-get? transfer-history formula-id)))
        )
        ;; Validate caller is owner
        (asserts! (is-eq caller (get owner formula-data)) ERR-NOT-OWNER)
        ;; Validate recipient is not same as owner
        (asserts! (not (is-eq caller recipient)) ERR-INVALID-RECIPIENT)
        ;; Validate formula is active
        (asserts! (get is-active formula-data) ERR-NOT-AUTHORIZED)

        ;; Update formula owner
        (map-set formulas formula-id (merge formula-data {owner: recipient}))

        ;; Remove from current owner's list
        (map-set owner-formulas caller
            (get result (filter-formula-id (default-to (list) (map-get? owner-formulas caller)) formula-id))
        )

        ;; Add to new owner's list
        (map-set owner-formulas recipient
            (unwrap! (as-max-len? (append (default-to (list) (map-get? owner-formulas recipient)) formula-id) u100) ERR-NOT-AUTHORIZED)
        )

        ;; Record transfer in history
        (map-set transfer-history formula-id
            (unwrap! (as-max-len? (append current-history {from: caller, to: recipient, block: stacks-block-height}) u50) ERR-NOT-AUTHORIZED)
        )

        (ok true)
    )
)

;; Deactivate a formula (soft delete - keeps record but marks as inactive)
;; @param formula-id: ID of the formula to deactivate
;; @returns: success response
(define-public (deactivate-formula (formula-id uint))
    (let
        (
            (formula-data (unwrap! (map-get? formulas formula-id) ERR-FORMULA-NOT-FOUND))
            (caller tx-sender)
        )
        ;; Validate caller is owner
        (asserts! (is-eq caller (get owner formula-data)) ERR-NOT-OWNER)
        ;; Validate formula is currently active
        (asserts! (get is-active formula-data) ERR-NOT-AUTHORIZED)

        ;; Deactivate formula
        (map-set formulas formula-id (merge formula-data {is-active: false}))

        (ok true)
    )
)

;; Reactivate a previously deactivated formula
;; @param formula-id: ID of the formula to reactivate
;; @returns: success response
(define-public (reactivate-formula (formula-id uint))
    (let
        (
            (formula-data (unwrap! (map-get? formulas formula-id) ERR-FORMULA-NOT-FOUND))
            (caller tx-sender)
        )
        ;; Validate caller is owner
        (asserts! (is-eq caller (get owner formula-data)) ERR-NOT-OWNER)
        ;; Validate formula is currently inactive
        (asserts! (not (get is-active formula-data)) ERR-NOT-AUTHORIZED)

        ;; Reactivate formula
        (map-set formulas formula-id (merge formula-data {is-active: true}))

        (ok true)
    )
)

;; read only functions

;; Get formula details by ID
;; @param formula-id: ID of the formula
;; @returns: formula data
(define-read-only (get-formula (formula-id uint))
    (ok (map-get? formulas formula-id))
)

;; Get formula ID by hash
;; @param formula-hash: Hash of the formula
;; @returns: formula ID
(define-read-only (get-formula-id-by-hash (formula-hash (buff 32)))
    (ok (map-get? formula-hash-to-id formula-hash))
)

;; Get all formula IDs owned by an address
;; @param owner: Address of the owner
;; @returns: list of formula IDs
(define-read-only (get-formulas-by-owner (owner principal))
    (ok (map-get? owner-formulas owner))
)

;; Get transfer history for a formula
;; @param formula-id: ID of the formula
;; @returns: list of transfer records
(define-read-only (get-transfer-history (formula-id uint))
    (ok (map-get? transfer-history formula-id))
)

;; Verify if a formula hash is registered
;; @param formula-hash: Hash to verify
;; @returns: true if registered, false otherwise
(define-read-only (is-formula-registered (formula-hash (buff 32)))
    (ok (is-some (map-get? formula-hash-to-id formula-hash)))
)

;; Get current formula ID nonce (total number of formulas registered)
;; @returns: current nonce value
(define-read-only (get-formula-count)
    (ok (var-get formula-id-nonce))
)

;; Verify ownership of a formula
;; @param formula-id: ID of the formula
;; @param claimed-owner: Address claiming ownership
;; @returns: true if claimed-owner owns the formula, false otherwise
(define-read-only (verify-ownership (formula-id uint) (claimed-owner principal))
    (match (map-get? formulas formula-id)
        formula-data (ok (is-eq (get owner formula-data) claimed-owner))
        (ok false)
    )
)

;; private functions

;; Filter out a specific formula-id from a list using fold
;; @param formula-list: List of formula IDs
;; @param id-to-remove: ID to filter out
;; @returns: filtered list
(define-private (filter-formula-id (formula-list (list 100 uint)) (id-to-remove uint))
    (fold filter-helper formula-list {target: id-to-remove, result: (list)})
)

;; Helper function for filtering - builds a list excluding the target ID
(define-private (filter-helper
    (id uint)
    (ctx {target: uint, result: (list 100 uint)}))
    (if (is-eq id (get target ctx))
        ctx
        {
            target: (get target ctx),
            result: (unwrap-panic (as-max-len? (append (get result ctx) id) u100))
        }
    )
)
