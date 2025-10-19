# Bug Bounty Management System

A comprehensive Clarity smart contract for managing decentralized bug bounty programs on the Stacks blockchain.

## Overview

This smart contract enables organizations to create and manage bug bounty programs with automated bounty calculations, secure fund management, and transparent bug reporting workflows.

## Features

### 🎯 Program Management
- **Create Programs**: Launch bounty programs with custom reward pools
- **Flexible Rewards**: Set minimum and maximum bounty amounts
- **Admin Management**: Add multiple administrators to manage programs
- **Program Control**: Toggle program status (active/inactive)
- **Fund Management**: Add funds to existing programs anytime

### 🐛 Bug Reporting
- **Structured Submissions**: Submit bugs with title, severity, description, and reproduction steps
- **Severity Levels**: Four levels - Critical, High, Medium, Low
- **Automatic Bounty Calculation**:
  - Critical: 100% of max bounty
  - High: 75% of max bounty
  - Medium: 50% of max bounty
  - Low: Minimum bounty amount
- **Timestamp Tracking**: Records submission block height

### ✅ Review & Approval
- **Authorization**: Only program owners/admins can review submissions
- **Status Workflow**: Pending → Verified/Rejected
- **Reviewer Attribution**: Tracks who reviewed each bug
- **Transparent Process**: All reviews recorded on-chain

### 💰 Bounty Claims
- **Secure Claims**: Only reporters of verified bugs can claim
- **Double-Claim Protection**: Prevents duplicate payouts
- **Automatic Transfer**: Direct STX transfer from program pool to reporter
- **Fund Validation**: Ensures sufficient funds before claim

### 📊 Reporter Statistics
- **Total Bugs**: Count of all submissions
- **Verified Bugs**: Successfully validated reports
- **Total Earnings**: Cumulative bounty rewards
- **Reputation Building**: Track record for future programs

## Contract Functions

### Public Functions

#### Program Operations
```clarity
(create-program (name (string-ascii 50)) (initial-pool uint) (min-bounty uint) (max-bounty uint))
```
Create a new bug bounty program with initial funding.

```clarity
(add-program-admin (program-id uint) (admin principal))
```
Authorize additional admins to manage program reviews.

```clarity
(fund-program (program-id uint) (amount uint))
```
Add more STX to an existing program pool.

```clarity
(toggle-program-status (program-id uint))
```
Activate or deactivate a program.

#### Bug Operations
```clarity
(submit-bug (program-id uint) (title (string-ascii 100)) (severity (string-ascii 10)) (description (string-ascii 500)) (reproduction-steps (string-ascii 500)))
```
Submit a new bug report to a program.

```clarity
(review-bug (bug-id uint) (approved bool))
```
Review and approve/reject a bug submission (admin only).

```clarity
(claim-bounty (bug-id uint))
```
Claim reward for a verified bug (reporter only).

### Read-Only Functions

```clarity
(get-program (program-id uint))
(get-bug (bug-id uint))
(get-bug-report (bug-id uint))
(get-reporter-stats (reporter principal))
(is-program-admin (program-id uint) (admin principal))
(get-bug-counter)
(get-program-counter)
```

## Severity Levels

| Severity | Bounty Percentage | Description |
|----------|------------------|-------------|
| **critical** | 100% | Critical vulnerabilities requiring immediate attention |
| **high** | 75% | High-impact security issues |
| **medium** | 50% | Moderate security concerns |
| **low** | Min Bounty | Low-impact issues |

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | err-owner-only | Only contract/program owner can perform action |
| u101 | err-not-found | Program or bug not found |
| u102 | err-unauthorized | User not authorized for this action |
| u103 | err-invalid-status | Invalid status transition |
| u104 | err-already-exists | Resource already exists |
| u105 | err-insufficient-funds | Insufficient funds in pool |
| u106 | err-invalid-severity | Invalid severity level |
| u107 | err-already-claimed | Bounty already claimed |

## Workflow Example

### 1. Create Program
```clarity
(contract-call? .bug-bounty create-program "MyApp Security" u10000000 u100000 u1000000)
;; Creates program with 10 STX pool, 0.1-1 STX bounty range
```

### 2. Submit Bug
```clarity
(contract-call? .bug-bounty submit-bug u1 "SQL Injection" "critical" "Description..." "Steps...")
;; Submits critical bug, automatically assigned 1 STX bounty
```

### 3. Review Bug
```clarity
(contract-call? .bug-bounty review-bug u1 true)
;; Admin approves bug, status changes to "verified"
```

### 4. Claim Bounty
```clarity
(contract-call? .bug-bounty claim-bounty u1)
;; Reporter claims 1 STX reward
```

## Security Features

- ✅ **Access Control**: Owner and admin-only functions
- ✅ **Fund Safety**: All transfers validated before execution
- ✅ **State Protection**: Prevents invalid status transitions
- ✅ **Double-Spend Prevention**: Claims tracked to prevent duplicates
- ✅ **Balance Validation**: Ensures sufficient program funds

## Data Storage

### Programs Map
Stores program details: name, owner, pool amounts, bounty limits, active status

### Bugs Map
Stores bug details: program, reporter, severity, status, bounty, reviewer

### Bug Reports Map
Stores detailed descriptions and reproduction steps

### Reporter Stats Map
Tracks reporter reputation and earnings

## Use Cases

- **DeFi Protocols**: Secure smart contract vulnerabilities
- **Web3 Applications**: Frontend and backend security issues
- **NFT Projects**: Marketplace and contract exploits
- **DAOs**: Governance and voting vulnerabilities
- **Infrastructure**: Node and network security

