# ScentLock

On-chain trade secret registry for securing perfume and fragrance formula intellectual property on the Stacks blockchain.

## Overview

ScentLock is a Clarity smart contract that enables perfumers and fragrance creators to register and protect their intellectual property by storing cryptographic hashes of their formulas on-chain. This establishes immutable proof of creation and ownership without revealing the actual formula details, providing a secure mechanism for trade secret protection in the fragrance industry.

## Features

- **Formula Registration**: Register fragrance formulas using SHA-256 cryptographic hashes
- **Ownership Proof**: Establish verifiable proof of creation with blockchain timestamps
- **Ownership Transfer**: Transfer formula ownership to other parties with full history tracking
- **Transfer History**: Complete audit trail of ownership changes
- **Formula Management**: Deactivate and reactivate formulas as needed
- **Duplicate Prevention**: Automatic detection and prevention of duplicate formula registrations
- **Privacy Preservation**: Store only hashes on-chain, keeping actual formulas confidential
- **Multi-Formula Support**: Each owner can register up to 100 formulas
- **Ownership Verification**: Query and verify formula ownership at any time

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v3
- **Contract Version**: 1.0.0
- **Hash Algorithm**: SHA-256 (32-byte hashes)
- **Maximum Formulas per Owner**: 100
- **Maximum Transfer History per Formula**: 50 entries
- **Name Length**: Up to 100 ASCII characters
- **Description Length**: Up to 500 UTF-8 characters

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- Node.js v18 or higher
- npm or yarn package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ScentLock
```

2. Install dependencies:
```bash
cd ScentLock_contract
npm install
```

3. Verify the installation:
```bash
clarinet check
```

## Usage Examples

### Registering a Formula

To register a new fragrance formula, you need to provide a SHA-256 hash of your formula, a name, and a description:

```clarity
(contract-call? .ScentLock register-formula
    0x<32-byte-sha256-hash>
    "Rose Garden Supreme"
    u"A sophisticated blend featuring Bulgarian rose absolute with hints of jasmine and sandalwood")
```

**Returns**: `(ok u1)` where `u1` is the unique formula ID

### Transferring Formula Ownership

Transfer ownership of a registered formula to another principal:

```clarity
(contract-call? .ScentLock transfer-formula
    u1
    'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC)
```

**Returns**: `(ok true)` on successful transfer

### Deactivating a Formula

Mark a formula as inactive while preserving the registration record:

```clarity
(contract-call? .ScentLock deactivate-formula u1)
```

**Returns**: `(ok true)` on successful deactivation

### Reactivating a Formula

Restore a previously deactivated formula:

```clarity
(contract-call? .ScentLock reactivate-formula u1)
```

**Returns**: `(ok true)` on successful reactivation

### Querying Formula Details

Retrieve complete information about a registered formula:

```clarity
(contract-call? .ScentLock get-formula u1)
```

**Returns**: Formula data including hash, owner, name, description, timestamps, and status

### Checking Formula Registration

Verify if a specific formula hash is already registered:

```clarity
(contract-call? .ScentLock is-formula-registered 0x<32-byte-hash>)
```

**Returns**: `(ok true)` if registered, `(ok false)` otherwise

### Getting Formulas by Owner

Retrieve all formula IDs owned by a specific address:

```clarity
(contract-call? .ScentLock get-formulas-by-owner 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

**Returns**: `(ok (some (list u1 u2 u3)))` with formula IDs or `(ok none)`

### Viewing Transfer History

Get the complete ownership transfer history for a formula:

```clarity
(contract-call? .ScentLock get-transfer-history u1)
```

**Returns**: List of transfer records with from/to addresses and block heights

### Verifying Ownership

Confirm if a principal owns a specific formula:

```clarity
(contract-call? .ScentLock verify-ownership
    u1
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

**Returns**: `(ok true)` if the principal is the owner, `(ok false)` otherwise

## Contract Functions Documentation

### Public Functions

#### register-formula
```clarity
(define-public (register-formula
    (formula-hash (buff 32))
    (name (string-ascii 100))
    (description (string-utf8 500)))
```
Registers a new fragrance formula on the blockchain.

**Parameters**:
- `formula-hash`: 32-byte SHA-256 hash of the formula
- `name`: ASCII string name (max 100 characters)
- `description`: UTF-8 description (max 500 characters)

**Returns**: `(ok uint)` with the new formula ID

**Errors**:
- `ERR-INVALID-HASH (u103)`: Hash is not exactly 32 bytes
- `ERR-ALREADY-REGISTERED (u102)`: Formula hash already exists
- `ERR-NOT-AUTHORIZED (u100)`: List capacity exceeded

#### transfer-formula
```clarity
(define-public (transfer-formula
    (formula-id uint)
    (recipient principal))
```
Transfers ownership of a formula to a new owner.

**Parameters**:
- `formula-id`: ID of the formula to transfer
- `recipient`: Principal address of the new owner

**Returns**: `(ok true)` on success

**Errors**:
- `ERR-FORMULA-NOT-FOUND (u101)`: Formula ID does not exist
- `ERR-NOT-OWNER (u104)`: Caller is not the current owner
- `ERR-INVALID-RECIPIENT (u106)`: Recipient is the same as current owner
- `ERR-NOT-AUTHORIZED (u100)`: Formula is inactive

#### deactivate-formula
```clarity
(define-public (deactivate-formula (formula-id uint))
```
Deactivates a formula while preserving its registration record.

**Parameters**:
- `formula-id`: ID of the formula to deactivate

**Returns**: `(ok true)` on success

**Errors**:
- `ERR-FORMULA-NOT-FOUND (u101)`: Formula ID does not exist
- `ERR-NOT-OWNER (u104)`: Caller is not the owner
- `ERR-NOT-AUTHORIZED (u100)`: Formula is already inactive

#### reactivate-formula
```clarity
(define-public (reactivate-formula (formula-id uint))
```
Reactivates a previously deactivated formula.

**Parameters**:
- `formula-id`: ID of the formula to reactivate

**Returns**: `(ok true)` on success

**Errors**:
- `ERR-FORMULA-NOT-FOUND (u101)`: Formula ID does not exist
- `ERR-NOT-OWNER (u104)`: Caller is not the owner
- `ERR-NOT-AUTHORIZED (u100)`: Formula is already active

### Read-Only Functions

#### get-formula
```clarity
(define-read-only (get-formula (formula-id uint))
```
Retrieves complete formula data by ID.

**Returns**: Formula object or none

#### get-formula-id-by-hash
```clarity
(define-read-only (get-formula-id-by-hash (formula-hash (buff 32)))
```
Looks up a formula ID using its hash.

**Returns**: Formula ID or none

#### get-formulas-by-owner
```clarity
(define-read-only (get-formulas-by-owner (owner principal))
```
Gets all formula IDs owned by an address.

**Returns**: List of formula IDs or none

#### get-transfer-history
```clarity
(define-read-only (get-transfer-history (formula-id uint))
```
Retrieves the transfer history for a formula.

**Returns**: List of transfer records or none

#### is-formula-registered
```clarity
(define-read-only (is-formula-registered (formula-hash (buff 32)))
```
Checks if a formula hash is registered.

**Returns**: `(ok true)` or `(ok false)`

#### get-formula-count
```clarity
(define-read-only (get-formula-count)
```
Returns the total number of registered formulas.

**Returns**: `(ok uint)` with the count

#### verify-ownership
```clarity
(define-read-only (verify-ownership
    (formula-id uint)
    (claimed-owner principal))
```
Verifies if a principal owns a specific formula.

**Returns**: `(ok true)` or `(ok false)`

## Deployment Guide

### Local Development

1. Start the Clarinet console:
```bash
cd ScentLock_contract
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract ScentLock contracts/ScentLock.clar
```

### Testing

Run the test suite:
```bash
npm test
```

Run tests with coverage and cost analysis:
```bash
npm run test:report
```

Run tests in watch mode:
```bash
npm run test:watch
```

### Testnet Deployment

1. Configure your testnet settings in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Configure mainnet settings in `Clarinet.toml`

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Security Notes

### Best Practices

1. **Hash Generation**: Always use SHA-256 for formula hashing. Generate hashes off-chain to maintain formula confidentiality.

2. **Formula Storage**: Never store the actual formula on-chain or in transaction data. Only the hash should be submitted.

3. **Key Management**: Secure your private keys properly. Loss of keys means loss of formula ownership control.

4. **Hash Security**: Use sufficient entropy in your formulas. Simple or easily guessable formulas may be vulnerable to rainbow table attacks.

5. **Timestamp Accuracy**: Registration timestamps use both Stacks block height and Bitcoin block height for maximum reliability.

6. **Transfer Verification**: Always verify transfer transactions before approving ownership changes.

### Known Limitations

1. **List Capacity**: Each owner can register a maximum of 100 formulas. Consider using multiple addresses if you need more capacity.

2. **Transfer History**: Each formula can store up to 50 transfer records. Older records will be lost if this limit is exceeded.

3. **Irreversible Registration**: Once a formula hash is registered, it cannot be unregistered, only deactivated.

4. **No Built-in Dispute Resolution**: The contract does not include arbitration mechanisms. Consider additional legal protections.

5. **Hash Collisions**: While SHA-256 collisions are computationally infeasible, the contract enforces unique hash registration.

### Audit Status

This contract has not undergone a formal security audit. Users should conduct their own security review before using it for critical applications.

### Error Codes

- `u100`: ERR-NOT-AUTHORIZED - General authorization failure
- `u101`: ERR-FORMULA-NOT-FOUND - Formula ID does not exist
- `u102`: ERR-ALREADY-REGISTERED - Formula hash already registered
- `u103`: ERR-INVALID-HASH - Hash is not 32 bytes
- `u104`: ERR-NOT-OWNER - Caller is not the formula owner
- `u105`: ERR-ALREADY-TRANSFERRED - (Reserved for future use)
- `u106`: ERR-INVALID-RECIPIENT - Invalid transfer recipient

## Data Structure

### Formula Record
```clarity
{
    formula-hash: (buff 32),        // SHA-256 hash of the formula
    owner: principal,                // Current owner address
    name: (string-ascii 100),        // Formula name
    description: (string-utf8 500),  // Formula description
    registration-block: uint,        // Stacks block height at registration
    registration-time: uint,         // Bitcoin block height at registration
    is-active: bool                  // Active status flag
}
```

### Transfer Record
```clarity
{
    from: principal,    // Previous owner
    to: principal,      // New owner
    block: uint        // Block height of transfer
}
```

## License

This project is licensed under the ISC License.

## Contributing

Contributions are welcome. Please ensure all tests pass and follow the existing code style.

## Support

For issues, questions, or contributions, please open an issue in the project repository.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language.