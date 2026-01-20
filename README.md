# GenerationIndex

Generational wealth transfer tracking system creating tokenized exposure to demographic transition events, age-stratified economic activity, and intergenerational capital flow patterns.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Data Structures](#data-structures)
- [Deployment](#deployment)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

GenerationIndex is a Clarity smart contract deployed on the Stacks blockchain that provides a comprehensive framework for tracking and tokenizing intergenerational wealth transfers. The system classifies users by generational cohorts, records capital flows between generations, and maintains aggregate statistics for demographic and economic analysis.

The contract enables participants to gain tokenized exposure to demographic transition events by:
- Tracking wealth transfers across six generational cohorts
- Monitoring age-stratified economic activity patterns
- Recording and analyzing intergenerational capital flows
- Issuing fungible tokens representing generational index shares

## Features

### Generational Classification
- Automatic classification of users into six generational cohorts based on birth year:
  - Silent Generation (1928-1945)
  - Baby Boomers (1946-1964)
  - Generation X (1965-1980)
  - Millennials (1981-1996)
  - Generation Z (1997-2012)
  - Generation Alpha (2013-present)

### Capital Transfer Tracking
- Record and verify intergenerational wealth transfers
- Track transfer types with customizable labels
- Maintain complete transfer history with timestamps
- Calculate flow ratios between generations

### Age-Stratified Economic Activity
- Five age brackets for economic activity monitoring:
  - Youth (0-17)
  - Young Adult (18-34)
  - Middle (35-54)
  - Mature (55-74)
  - Senior (75+)
- Transaction count and volume tracking per bracket
- Automatic average transaction calculation

### Tokenized Index Exposure
- Fungible token (gen-index-token) representing generational index shares
- Token minting for registered participants
- Standard token transfer functionality
- Balance tracking per user

### Demographic Transition Events
- Record significant demographic events with metadata
- Track event magnitude and affected generations
- Store verification data via data hashes

### Administrative Controls
- Owner-controlled oracle integration
- Authorized operator system for delegated permissions
- Generation economic activity score updates

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Token Standard | SIP-010 Compatible (Fungible Token) |
| Token Name | gen-index-token |

### Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `GEN_SILENT` | u1 | Silent Generation identifier |
| `GEN_BOOMER` | u2 | Baby Boomers identifier |
| `GEN_X` | u3 | Generation X identifier |
| `GEN_MILLENNIAL` | u4 | Millennials identifier |
| `GEN_Z` | u5 | Generation Z identifier |
| `GEN_ALPHA` | u6 | Generation Alpha identifier |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_UNAUTHORIZED | Caller not authorized |
| u101 | ERR_INVALID_AMOUNT | Invalid amount specified |
| u102 | ERR_INVALID_GENERATION | Invalid generation code |
| u103 | ERR_INSUFFICIENT_BALANCE | Insufficient token balance |
| u104 | ERR_TRANSFER_ALREADY_EXISTS | Transfer already recorded |
| u105 | ERR_TRANSFER_NOT_FOUND | Transfer not found |
| u106 | ERR_INVALID_AGE_BRACKET | Invalid age bracket code |
| u107 | ERR_ORACLE_NOT_SET | Oracle address not configured |
| u108 | ERR_INVALID_RECIPIENT | Recipient not registered |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16.0.0 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/GenerationIndex.git
cd GenerationIndex
```

2. Install dependencies:
```bash
cd GenerationIndex_contract
npm install
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage

### User Registration

Before participating in the system, users must register with their birth year:

```clarity
(contract-call? .GenerationIndex register-user u1990)
;; Returns: (ok u4) - Millennial generation
```

### Recording Capital Transfers

Record an intergenerational wealth transfer:

```clarity
(contract-call? .GenerationIndex record-transfer
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u1000000
    "inheritance")
;; Returns: (ok u0) - Transfer ID
```

### Minting Index Tokens

Registered users can mint index tokens:

```clarity
(contract-call? .GenerationIndex mint-index-tokens u100)
;; Returns: (ok u100)
```

### Transferring Tokens

Transfer index tokens to another user:

```clarity
(contract-call? .GenerationIndex transfer-tokens
    u50
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
;; Returns: (ok true)
```

### Querying Data

Get user profile:
```clarity
(contract-call? .GenerationIndex get-user-profile tx-sender)
```

Get generation statistics:
```clarity
(contract-call? .GenerationIndex get-generation-stats u4)
;; Returns Millennial generation stats
```

Get intergenerational flow ratio:
```clarity
(contract-call? .GenerationIndex get-flow-ratio u2)
;; Returns flow ratio for Baby Boomers (scaled by 10000)
```

## Contract Functions

### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-user` | `(birth-year uint)` | Register a new user with generational classification |
| `record-transfer` | `(recipient principal)`, `(amount uint)`, `(transfer-type string-ascii)` | Record an intergenerational capital transfer |
| `mint-index-tokens` | `(amount uint)` | Mint generational index tokens |
| `transfer-tokens` | `(amount uint)`, `(recipient principal)` | Transfer index tokens to another user |
| `record-economic-activity` | `(age-bracket uint)`, `(volume uint)` | Record age-stratified economic activity (authorized only) |
| `record-transition-event` | `(event-id uint)`, `(event-type string-ascii)`, `(from-gen uint)`, `(to-gen uint)`, `(magnitude uint)`, `(data-hash buff)` | Record a demographic transition event (authorized only) |
| `set-oracle` | `(oracle principal)` | Set the oracle address (owner only) |
| `add-operator` | `(operator principal)` | Add an authorized operator (owner only) |
| `remove-operator` | `(operator principal)` | Remove an authorized operator (owner only) |
| `update-economic-score` | `(generation uint)`, `(score uint)` | Update generation economic activity score (authorized only) |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-user-profile` | `(user principal)` | User profile data or none |
| `get-transfer` | `(transfer-id uint)` | Transfer details or none |
| `get-generation-stats` | `(generation uint)` | Generation aggregate statistics |
| `get-age-bracket-activity` | `(age-bracket uint)` | Age bracket activity data |
| `get-transition-event` | `(event-id uint)` | Transition event details |
| `get-total-tracked-capital` | none | Total capital tracked across all transfers |
| `get-transfer-count` | none | Total number of recorded transfers |
| `get-token-balance` | `(user principal)` | User's index token balance |
| `calculate-generation` | `(birth-year uint)` | Generation code for given birth year |
| `is-registered` | `(user principal)` | Whether user is registered |
| `get-oracle` | none | Current oracle address |
| `is-operator` | `(addr principal)` | Whether address is authorized operator |
| `get-flow-ratio` | `(generation uint)` | Intergenerational flow ratio (scaled by 10000) |
| `get-generation-name` | `(generation uint)` | Human-readable generation name |

## Data Structures

### User Profile
```clarity
{
    generation: uint,
    birth-year: uint,
    registered-at: uint,
    total-received: uint,
    total-transferred: uint
}
```

### Capital Transfer
```clarity
{
    from-generation: uint,
    to-generation: uint,
    sender: principal,
    recipient: principal,
    amount: uint,
    transfer-type: (string-ascii 32),
    timestamp: uint,
    confirmed: bool
}
```

### Generation Statistics
```clarity
{
    total-members: uint,
    total-wealth-held: uint,
    total-received: uint,
    total-transferred-out: uint,
    economic-activity-score: uint
}
```

### Age Bracket Activity
```clarity
{
    transaction-count: uint,
    total-volume: uint,
    average-transaction: uint,
    last-updated: uint
}
```

### Transition Event
```clarity
{
    event-type: (string-ascii 64),
    from-generation: uint,
    to-generation: uint,
    magnitude: uint,
    timestamp: uint,
    data-hash: (buff 32)
}
```

## Deployment

### Local Development (Devnet)

1. Start the local Clarinet console:
```bash
cd GenerationIndex_contract
clarinet console
```

2. Deploy and test functions interactively in the REPL.

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment on the [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Deploy using Clarinet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify deployment on the [Stacks Explorer](https://explorer.stacks.co/)

## Security Notes

### Access Control
- The contract owner is set to `tx-sender` at deployment time and cannot be changed
- Only the owner can set the oracle address and manage authorized operators
- Authorized operators can record economic activity, transition events, and update economic scores
- Regular users can only register, record personal transfers, and manage their tokens

### Input Validation
- Birth years are validated to be within the range 1900-2025
- Generation codes are validated against the six defined cohorts
- Age brackets are validated against the five defined brackets
- Transfer amounts must be greater than zero
- Recipients must be registered users

### Token Security
- Token minting requires user registration
- Token transfers verify sufficient balance before execution
- Balance tracking is maintained in both the fungible token and a separate map

### Recommendations
- Conduct a professional security audit before mainnet deployment
- Implement rate limiting for high-frequency operations via authorized operators
- Consider implementing a pause mechanism for emergency situations
- Monitor transfer patterns for unusual activity
- Regularly review and rotate authorized operators

### Known Considerations
- The contract does not implement reentrancy guards (Clarity prevents reentrancy by design)
- Oracle data should be validated off-chain before submission
- Large-scale transfers should be verified through multiple confirmations

## License

This project is licensed under the MIT License - see the LICENSE file for details.

---

Built with Clarity on Stacks
