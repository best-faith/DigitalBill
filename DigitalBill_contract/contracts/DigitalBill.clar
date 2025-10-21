;; title: DigitalBill
;; version: 1.0.0
;; summary: Digital goods invoicing system with license key delivery and DRM integration
;; description: This contract manages digital goods sales, invoicing, and license key distribution
;; with DRM (Digital Rights Management) features for sellers and buyers.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-payment-failed (err u105))
(define-constant err-already-paid (err u106))
(define-constant err-invoice-expired (err u107))
(define-constant err-already-activated (err u108))
(define-constant err-invalid-license (err u109))

;; data vars
;;
(define-data-var invoice-nonce uint u0)
(define-data-var license-nonce uint u0)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% (basis points: 250/10000)

;; data maps
;;

;; Store digital products
(define-map products
    { product-id: uint }
    {
        seller: principal,
        name: (string-ascii 100),
        price: uint,
        active: bool,
        total-sales: uint
    }
)

;; Store invoices
(define-map invoices
    { invoice-id: uint }
    {
        product-id: uint,
        buyer: principal,
        seller: principal,
        amount: uint,
        paid: bool,
        created-at: uint,
        expires-at: uint,
        license-issued: bool
    }
)

;; Store license keys
(define-map licenses
    { license-id: uint }
    {
        invoice-id: uint,
        product-id: uint,
        buyer: principal,
        license-key: (string-ascii 64),
        activated: bool,
        activated-at: (optional uint),
        device-id: (optional (string-ascii 64)),
        valid: bool
    }
)

;; Track product inventory
(define-map product-nonce principal uint)

;; Track user purchases
(define-map user-purchases
    { buyer: principal, product-id: uint }
    { license-id: uint, purchased-at: uint }
)

;; public functions
;;

;; Register a new digital product
(define-public (create-product (name (string-ascii 100)) (price uint))
    (let
        (
            (seller tx-sender)
            (current-nonce (default-to u0 (map-get? product-nonce seller)))
            (product-id (+ current-nonce u1))
        )
        (asserts! (> price u0) err-invalid-amount)
        (map-set products
            { product-id: product-id }
            {
                seller: seller,
                name: name,
                price: price,
                active: true,
                total-sales: u0
            }
        )
        (map-set product-nonce seller product-id)
        (ok product-id)
    )
)

;; Update product status (active/inactive)
(define-public (toggle-product-status (product-id uint))
    (let
        (
            (product (unwrap! (map-get? products { product-id: product-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get seller product)) err-unauthorized)
        (map-set products
            { product-id: product-id }
            (merge product { active: (not (get active product)) })
        )
        (ok true)
    )
)

;; Update product price
(define-public (update-product-price (product-id uint) (new-price uint))
    (let
        (
            (product (unwrap! (map-get? products { product-id: product-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get seller product)) err-unauthorized)
        (asserts! (> new-price u0) err-invalid-amount)
        (map-set products
            { product-id: product-id }
            (merge product { price: new-price })
        )
        (ok true)
    )
)

;; Create an invoice for a product purchase
(define-public (create-invoice (product-id uint) (expiration-blocks uint))
    (let
        (
            (product (unwrap! (map-get? products { product-id: product-id }) err-not-found))
            (new-invoice-id (+ (var-get invoice-nonce) u1))
            (expires-at (+ stacks-block-height expiration-blocks))
        )
        (asserts! (get active product) err-unauthorized)
        (map-set invoices
            { invoice-id: new-invoice-id }
            {
                product-id: product-id,
                buyer: tx-sender,
                seller: (get seller product),
                amount: (get price product),
                paid: false,
                created-at: stacks-block-height,
                expires-at: expires-at,
                license-issued: false
            }
        )
        (var-set invoice-nonce new-invoice-id)
        (ok new-invoice-id)
    )
)

;; Pay an invoice and receive license key
(define-public (pay-invoice (invoice-id uint) (license-key (string-ascii 64)))
    (let
        (
            (invoice (unwrap! (map-get? invoices { invoice-id: invoice-id }) err-not-found))
            (product (unwrap! (map-get? products { product-id: (get product-id invoice) }) err-not-found))
            (amount (get amount invoice))
            (platform-fee (/ (* amount (var-get platform-fee-percentage)) u10000))
            (seller-amount (- amount platform-fee))
        )
        (asserts! (is-eq tx-sender (get buyer invoice)) err-unauthorized)
        (asserts! (not (get paid invoice)) err-already-paid)
        (asserts! (<= stacks-block-height (get expires-at invoice)) err-invoice-expired)

        ;; Transfer payment to seller
        (unwrap! (stx-transfer? seller-amount tx-sender (get seller invoice)) err-payment-failed)

        ;; Transfer platform fee to contract owner
        (unwrap! (stx-transfer? platform-fee tx-sender contract-owner) err-payment-failed)

        ;; Mark invoice as paid
        (map-set invoices
            { invoice-id: invoice-id }
            (merge invoice { paid: true, license-issued: true })
        )

        ;; Issue license
        (unwrap! (issue-license invoice-id (get product-id invoice) tx-sender license-key) err-payment-failed)

        ;; Update product sales count
        (map-set products
            { product-id: (get product-id invoice) }
            (merge product { total-sales: (+ (get total-sales product) u1) })
        )

        (ok true)
    )
)

;; Activate a license with device ID (DRM)
(define-public (activate-license (license-id uint) (device-id (string-ascii 64)))
    (let
        (
            (license (unwrap! (map-get? licenses { license-id: license-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get buyer license)) err-unauthorized)
        (asserts! (not (get activated license)) err-already-activated)
        (asserts! (get valid license) err-invalid-license)

        (map-set licenses
            { license-id: license-id }
            (merge license {
                activated: true,
                activated-at: (some stacks-block-height),
                device-id: (some device-id)
            })
        )
        (ok true)
    )
)

;; Revoke a license (seller or contract owner only)
(define-public (revoke-license (license-id uint))
    (let
        (
            (license (unwrap! (map-get? licenses { license-id: license-id }) err-not-found))
            (product (unwrap! (map-get? products { product-id: (get product-id license) }) err-not-found))
        )
        (asserts! (or
            (is-eq tx-sender (get seller product))
            (is-eq tx-sender contract-owner)
        ) err-unauthorized)

        (map-set licenses
            { license-id: license-id }
            (merge license { valid: false })
        )
        (ok true)
    )
)

;; Update platform fee (contract owner only)
(define-public (set-platform-fee (new-fee-percentage uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee-percentage u1000) err-invalid-amount) ;; Max 10%
        (var-set platform-fee-percentage new-fee-percentage)
        (ok true)
    )
)

;; read only functions
;;

;; Get product details
(define-read-only (get-product (product-id uint))
    (map-get? products { product-id: product-id })
)

;; Get invoice details
(define-read-only (get-invoice (invoice-id uint))
    (map-get? invoices { invoice-id: invoice-id })
)

;; Get license details
(define-read-only (get-license (license-id uint))
    (map-get? licenses { license-id: license-id })
)

;; Get user purchase info
(define-read-only (get-user-purchase (buyer principal) (product-id uint))
    (map-get? user-purchases { buyer: buyer, product-id: product-id })
)

;; Check if license is valid
(define-read-only (is-license-valid (license-id uint))
    (match (map-get? licenses { license-id: license-id })
        license (ok (get valid license))
        err-not-found
    )
)

;; Get platform fee percentage
(define-read-only (get-platform-fee)
    (ok (var-get platform-fee-percentage))
)

;; Get current invoice nonce
(define-read-only (get-invoice-nonce)
    (ok (var-get invoice-nonce))
)

;; Get current license nonce
(define-read-only (get-license-nonce)
    (ok (var-get license-nonce))
)

;; private functions
;;

;; Issue a license key to a buyer
(define-private (issue-license (invoice-id uint) (product-id uint) (buyer principal) (license-key (string-ascii 64)))
    (let
        (
            (new-license-id (+ (var-get license-nonce) u1))
        )
        (map-set licenses
            { license-id: new-license-id }
            {
                invoice-id: invoice-id,
                product-id: product-id,
                buyer: buyer,
                license-key: license-key,
                activated: false,
                activated-at: none,
                device-id: none,
                valid: true
            }
        )
        (map-set user-purchases
            { buyer: buyer, product-id: product-id }
            { license-id: new-license-id, purchased-at: stacks-block-height }
        )
        (var-set license-nonce new-license-id)
        (ok new-license-id)
    )
)
