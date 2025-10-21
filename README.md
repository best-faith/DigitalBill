# DigitalBill

A comprehensive digital goods invoicing system built on the Stacks blockchain with integrated license key delivery and Digital Rights Management (DRM) capabilities. DigitalBill enables sellers to list digital products, generate invoices, receive payments in STX tokens, and automatically issue license keys to buyers with device-level activation controls.

## Overview

DigitalBill is a smart contract written in Clarity that provides a complete solution for selling and managing digital products on the blockchain. The system handles the entire lifecycle from product listing to payment processing and license activation, ensuring secure transactions and proper DRM enforcement.

## Features

- **Product Management**: Sellers can create and manage digital products with customizable pricing
- **Invoice Generation**: Automated invoice creation with customizable expiration periods
- **Secure Payment Processing**: STX-based payments with automatic fee distribution
- **License Key Delivery**: Automatic license key issuance upon successful payment
- **DRM Integration**: Device-based license activation to prevent unauthorized usage
- **License Revocation**: Sellers and contract owners can revoke licenses when necessary
- **Platform Fee System**: Configurable platform fees with automatic distribution
- **Purchase Tracking**: Complete audit trail of all purchases and licenses
- **Product Status Management**: Sellers can activate/deactivate products as needed
- **Dynamic Pricing**: Sellers can update product prices at any time

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity 3
- **Contract Version**: 1.0.0

### Key Components

#### Data Structures

**Products Map**
- Stores digital product information including seller, name, price, active status, and sales metrics
- Each product has a unique ID associated with the seller's account

**Invoices Map**
- Tracks all generated invoices with product details, buyer/seller information, payment status, and expiration
- Links invoices to products and manages payment lifecycle

**Licenses Map**
- Manages license keys with activation status, device IDs, and validity
- Supports DRM through device-based activation tracking

**User Purchases Map**
- Provides quick lookup of purchase history by buyer and product ID

#### Constants

**Error Codes**
- `err-owner-only (u100)`: Operation restricted to contract owner
- `err-not-found (u101)`: Requested resource does not exist
- `err-already-exists (u102)`: Resource already exists
- `err-unauthorized (u103)`: Caller lacks permission
- `err-invalid-amount (u104)`: Invalid amount specified
- `err-payment-failed (u105)`: Payment transaction failed
- `err-already-paid (u106)`: Invoice already paid
- `err-invoice-expired (u107)`: Invoice past expiration
- `err-already-activated (u108)`: License already activated
- `err-invalid-license (u109)`: License is invalid

**Configuration**
- Default platform fee: 2.5% (250 basis points)
- Maximum platform fee: 10% (1000 basis points)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- [Node.js](https://nodejs.org/) (optional, for additional tooling)
- [Stacks CLI](https://docs.stacks.co/stacks-cli/overview) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd DigitalBill
```

2. Navigate to the contract directory:
```bash
cd DigitalBill_contract
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### For Sellers

#### 1. Create a Digital Product

```clarity
;; Create a product with name and price in microSTX
(contract-call? .DigitalBill create-product "Premium Software License" u1000000)
;; Returns: (ok u1) - product ID
```

#### 2. Update Product Price

```clarity
;; Update price for product ID 1 to 1.5 STX
(contract-call? .DigitalBill update-product-price u1 u1500000)
;; Returns: (ok true)
```

#### 3. Toggle Product Status

```clarity
;; Deactivate product ID 1
(contract-call? .DigitalBill toggle-product-status u1)
;; Returns: (ok true)
```

#### 4. Revoke a License

```clarity
;; Revoke license ID 5 (seller or owner only)
(contract-call? .DigitalBill revoke-license u5)
;; Returns: (ok true)
```

### For Buyers

#### 1. Create an Invoice

```clarity
;; Create invoice for product ID 1 with 144 blocks expiration (~24 hours)
(contract-call? .DigitalBill create-invoice u1 u144)
;; Returns: (ok u1) - invoice ID
```

#### 2. Pay Invoice and Receive License

```clarity
;; Pay invoice ID 1 with a license key
(contract-call? .DigitalBill pay-invoice u1 "XXXX-XXXX-XXXX-XXXX-XXXX-XXXX-XXXX-XXXX")
;; Returns: (ok true)
;; Automatically issues license to buyer
```

#### 3. Activate License on Device

```clarity
;; Activate license ID 1 with device identifier
(contract-call? .DigitalBill activate-license u1 "device-unique-id-12345")
;; Returns: (ok true)
```

### Read-Only Queries

#### Get Product Information

```clarity
(contract-call? .DigitalBill get-product u1)
;; Returns product details or none
```

#### Get Invoice Details

```clarity
(contract-call? .DigitalBill get-invoice u1)
;; Returns invoice details or none
```

#### Get License Information

```clarity
(contract-call? .DigitalBill get-license u1)
;; Returns license details or none
```

#### Check License Validity

```clarity
(contract-call? .DigitalBill is-license-valid u1)
;; Returns: (ok true) or (ok false)
```

#### Get User Purchase History

```clarity
(contract-call? .DigitalBill get-user-purchase 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)
;; Returns purchase details or none
```

#### Get Platform Fee

```clarity
(contract-call? .DigitalBill get-platform-fee)
;; Returns: (ok u250) - 2.5%
```

### For Contract Owner

#### Update Platform Fee

```clarity
;; Set platform fee to 3% (300 basis points)
(contract-call? .DigitalBill set-platform-fee u300)
;; Returns: (ok true)
```

## Contract Functions Documentation

### Public Functions

#### `create-product`
**Parameters:**
- `name` (string-ascii 100): Product name
- `price` (uint): Price in microSTX

**Returns:** `(ok uint)` - Product ID

**Description:** Creates a new digital product listing. Each seller can create multiple products with unique IDs.

---

#### `toggle-product-status`
**Parameters:**
- `product-id` (uint): Product identifier

**Returns:** `(ok bool)`

**Description:** Toggles product active/inactive status. Only the product seller can modify status.

---

#### `update-product-price`
**Parameters:**
- `product-id` (uint): Product identifier
- `new-price` (uint): New price in microSTX

**Returns:** `(ok bool)`

**Description:** Updates the price of an existing product. Only the product seller can update pricing.

---

#### `create-invoice`
**Parameters:**
- `product-id` (uint): Product identifier
- `expiration-blocks` (uint): Number of blocks until expiration

**Returns:** `(ok uint)` - Invoice ID

**Description:** Generates an invoice for purchasing a product. Invoice expires after the specified number of blocks.

---

#### `pay-invoice`
**Parameters:**
- `invoice-id` (uint): Invoice identifier
- `license-key` (string-ascii 64): License key to issue

**Returns:** `(ok bool)`

**Description:** Processes payment for an invoice. Transfers STX to seller (minus platform fee), marks invoice as paid, and automatically issues a license key to the buyer.

**Payment Distribution:**
- Seller receives: `amount - platform_fee`
- Contract owner receives: `platform_fee`

---

#### `activate-license`
**Parameters:**
- `license-id` (uint): License identifier
- `device-id` (string-ascii 64): Unique device identifier

**Returns:** `(ok bool)`

**Description:** Activates a license on a specific device. Implements DRM by binding the license to a device ID. Only the license buyer can activate.

---

#### `revoke-license`
**Parameters:**
- `license-id` (uint): License identifier

**Returns:** `(ok bool)`

**Description:** Revokes a license, making it invalid. Only the product seller or contract owner can revoke licenses.

---

#### `set-platform-fee`
**Parameters:**
- `new-fee-percentage` (uint): Fee in basis points (max 1000 = 10%)

**Returns:** `(ok bool)`

**Description:** Updates the platform fee percentage. Only the contract owner can modify this setting.

---

### Read-Only Functions

#### `get-product`
**Parameters:** `product-id` (uint)

**Returns:** Product details or none

---

#### `get-invoice`
**Parameters:** `invoice-id` (uint)

**Returns:** Invoice details or none

---

#### `get-license`
**Parameters:** `license-id` (uint)

**Returns:** License details or none

---

#### `get-user-purchase`
**Parameters:** `buyer` (principal), `product-id` (uint)

**Returns:** Purchase details or none

---

#### `is-license-valid`
**Parameters:** `license-id` (uint)

**Returns:** `(ok bool)` or error

---

#### `get-platform-fee`
**Returns:** `(ok uint)` - Current platform fee in basis points

---

#### `get-invoice-nonce`
**Returns:** `(ok uint)` - Current invoice counter

---

#### `get-license-nonce`
**Returns:** `(ok uint)` - Current license counter

---

### Private Functions

#### `issue-license`
Issues a license key to a buyer after successful payment. This function is called internally by `pay-invoice` and cannot be called directly by users.

## Deployment Guide

### Local Development with Clarinet

1. Initialize the Clarinet console:
```bash
clarinet console
```

2. Test contract functions interactively:
```clarity
(contract-call? .DigitalBill create-product "Test Product" u1000000)
```

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Generate deployment plan:
```bash
clarinet deployment generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployment apply --testnet
```

### Mainnet Deployment

1. Review and audit the contract thoroughly

2. Generate mainnet deployment plan:
```bash
clarinet deployment generate --mainnet
```

3. Deploy to mainnet:
```bash
clarinet deployment apply --mainnet
```

4. Verify the contract deployment on a Stacks explorer

### Post-Deployment Configuration

After deployment, the contract owner should:

1. Set appropriate platform fee percentage
2. Monitor initial transactions
3. Document the contract address for frontend integration

## Security Notes

### Access Control

- **Product Management**: Only product sellers can modify their own products
- **License Revocation**: Restricted to product sellers and contract owner
- **Platform Fee Updates**: Only contract owner can modify fees
- **Payment Processing**: Buyers can only pay their own invoices
- **License Activation**: Only license owners can activate their licenses

### Important Considerations

1. **Invoice Expiration**: Invoices expire after the specified block height. Ensure buyers complete payment before expiration.

2. **One-Time Activation**: Licenses can only be activated once on a single device. Plan device transfers carefully.

3. **Price Changes**: Price updates do not affect existing invoices, only new purchases.

4. **Payment Atomicity**: Payment processing is atomic - either the full transaction succeeds or fails entirely.

5. **Platform Fee Limits**: Maximum platform fee is capped at 10% to prevent excessive fees.

6. **License Keys**: License keys are stored on-chain. Consider using encrypted or hashed keys for additional security.

7. **STX Transfer Requirements**: Buyers must have sufficient STX balance to cover the full product price (including platform fee).

8. **No Refunds**: The contract does not include refund functionality. Implement off-chain dispute resolution if needed.

### Best Practices

- **For Sellers:**
  - Set reasonable expiration periods for invoices (144 blocks ≈ 24 hours recommended)
  - Monitor license activations and revoke suspicious activity
  - Keep products inactive when not ready for sale
  - Test products thoroughly before listing

- **For Buyers:**
  - Verify product details before creating invoices
  - Pay invoices promptly to avoid expiration
  - Store license keys securely
  - Note device ID used for activation

- **For Contract Owner:**
  - Set competitive platform fees to encourage usage
  - Monitor for fraudulent activity
  - Maintain transparency in fee structure
  - Consider implementing additional governance mechanisms

### Audit Recommendations

Before mainnet deployment, consider:

1. Professional smart contract audit
2. Extensive testing on testnet
3. Economic model validation
4. Gas cost optimization
5. Edge case scenario testing
6. Integration testing with frontend applications

## License

This project is available under standard open-source licensing terms. Review the LICENSE file for details.

## Support

For issues, questions, or contributions, please refer to the project repository and documentation.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language.
