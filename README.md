# sBTC Liquid Staking Derivative Smart Contract

## Overview

A robust Clarity smart contract implementing a liquid staking derivative for Bitcoin (sBTC) on the Stacks blockchain. Users can stake BTC and receive sBTC tokens while earning block-based rewards, with the ability to unstake and claim rewards at any time.

## Features

### Core Functionality
- **Liquid Staking**: Stake BTC 1:1 and receive sBTC tokens immediately
- **Reward Accrual**: Earn rewards based on staked amount and configurable reward rate
- **Unstaking**: Withdraw staked BTC with automatic reward claiming
- **SIP-010 Compliance**: Full fungible token standard implementation
- **Access Control**: Owner-only administrative functions with proper authorization

### Security Features
- Input validation on all amounts
- Balance verification to prevent overdrafts
- Initialization guard to ensure proper setup
- Safe arithmetic operations using Clarity built-ins
- Comprehensive error handling with distinct error codes

## Contract State

### Data Maps
- `stakes`: Tracks staked BTC amount per user
- `rewards`: Tracks accumulated rewards per user
- `last-reward-block`: Records last block where rewards were calculated per user

### Contract Variables
- `contract-owner`: Address of contract administrator
- `reward-rate`: Reward percentage in basis points (100 = 1%)
- `total-staked`: Total BTC currently staked in contract
- `initialized`: Boolean flag ensuring one-time initialization

## Function Reference

### Public Functions

#### `stake(amount: uint)`
Stake BTC and receive sBTC tokens.
- **Parameters**: `amount` - BTC amount to stake (must be > 0)
- **Returns**: `(ok true)` on success
- **Errors**: 
  - `ERR_INVALID_AMOUNT` (1): Amount must be greater than 0
  - `ERR_INSUFFICIENT_BALANCE` (2): User doesn't have enough BTC

#### `unstake(amount: uint)`
Unstake BTC and claim accumulated rewards.
- **Parameters**: `amount` - sBTC amount to unstake (must be > 0)
- **Returns**: `(ok true)` on success
- **Errors**:
  - `ERR_INVALID_AMOUNT` (1): Amount must be greater than 0
  - `ERR_INSUFFICIENT_STAKE` (3): User doesn't have enough staked BTC

#### `claim-rewards()`
Claim accumulated rewards without unstaking.
- **Returns**: `(ok reward-amount)` - Amount of rewards claimed
- **Errors**: None (returns 0 if no rewards)

### Read-Only Functions

#### `get-pending-rewards(user: principal)`
Calculate pending rewards for a user.
- **Parameters**: `user` - User's principal address
- **Returns**: Pending reward amount in satoshis

#### `get-user-stake(user: principal)`
Get user's current staked amount.
- **Parameters**: `user` - User's principal address
- **Returns**: Staked BTC amount

#### `get-balance(user: principal)`
Get user's sBTC token balance (SIP-010).
- **Parameters**: `user` - User's principal address
- **Returns**: sBTC token balance

#### `get-contract-status()`
Get complete contract state snapshot.
- **Returns**: Object containing:
  - `total-staked`: Total BTC staked
  - `reward-rate`: Current reward rate (basis points)
  - `initialized`: Contract initialization status

### Admin Functions

#### `initialize(initial-reward-rate: uint)`
One-time contract initialization (owner-only).
- **Parameters**: `initial-reward-rate` - Reward rate in basis points
- **Returns**: `(ok true)` on success
- **Errors**: `ERR_ALREADY_INITIALIZED` (5): Contract already initialized

#### `set-reward-rate(new-rate: uint)`
Update reward rate (owner-only).
- **Parameters**: `new-rate` - New reward rate in basis points
- **Returns**: `(ok true)` on success
- **Errors**: `ERR_UNAUTHORIZED` (4): Caller is not contract owner

## Error Codes

| Code | Name | Description |
|------|------|-------------|
| 1 | `ERR_INVALID_AMOUNT` | Amount must be greater than 0 |
| 2 | `ERR_INSUFFICIENT_BALANCE` | Insufficient BTC balance |
| 3 | `ERR_INSUFFICIENT_STAKE` | Insufficient staked amount |
| 4 | `ERR_UNAUTHORIZED` | Caller is not authorized |
| 5 | `ERR_ALREADY_INITIALIZED` | Contract already initialized |
| 6 | `ERR_NOT_INITIALIZED` | Contract not initialized |

## Usage Example

```clarity
;; Initialize contract with 5% reward rate (500 basis points)
(contract-call? .sbtc-liquid-staking initialize u500)

;; Stake 1 BTC (1,000,000 satoshis)
(contract-call? .sbtc-liquid-staking stake u1000000)

;; Check pending rewards
(contract-call? .sbtc-liquid-staking get-pending-rewards tx-sender)

;; Claim rewards
(contract-call? .sbtc-liquid-staking claim-rewards)

;; Unstake 0.5 BTC
(contract-call? .sbtc-liquid-staking unstake u500000)

;; Update reward rate to 10% (1000 basis points)
(contract-call? .sbtc-liquid-staking set-reward-rate u1000)
