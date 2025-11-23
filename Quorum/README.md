# Quorum

A Bitcoin-powered smart contract protocol for decentralized governance, transparent decision-making, and collective coordination on the Stacks blockchain.

## Overview

Quorum enables communities to coordinate around shared goals through a token-weighted voting mechanism. Participants deposit STX tokens to gain voting power, submit proposals, and collectively decide on community initiatives.

## Key Features

- **Decentralized Proposal System**: Community members can submit governance proposals across multiple categories
- **Token-Weighted Voting**: Voting power is proportional to deposited STX tokens
- **Time-Bound Decisions**: Proposals have a fixed 7-day voting period (~1008 blocks)
- **Transparent Outcomes**: All votes and results are permanently recorded on-chain
- **Flexible Categories**: Support for community grants, development funding, and ecosystem initiatives

## How It Works

### 1. Deposit Tokens
Participants deposit STX tokens to participate in governance:
```clarity
(contract-call? .quorum register-deposit u5000000)
```

### 2. Submit Proposals
Any participant with at least 1,000,000 µSTX deposited can submit proposals:
```clarity
(contract-call? .quorum submit-proposal 
  "Community Grant for DeFi Tools" 
  "Fund development of open-source DeFi primitives for the Stacks ecosystem"
  "community-grant")
```

### 3. Cast Votes
Participants vote to endorse or reject proposals during the active period:
```clarity
(contract-call? .quorum cast-vote u0 "endorse")
```

### 4. Finalize Results
After the voting period expires, anyone can finalize the proposal to record the outcome:
```clarity
(contract-call? .quorum finalize-proposal u0)
```

### 5. Withdraw Deposits
Participants can withdraw their deposits at any time:
```clarity
(contract-call? .quorum withdraw-deposit u5000000)
```

## Proposal Categories

- **community-grant**: Funding for community-driven projects and initiatives
- **development-fund**: Resources allocated to protocol development
- **ecosystem-support**: Support for broader ecosystem growth and adoption

## Technical Specifications

- **Minimum Deposit**: 1,000,000 µSTX (1 STX) to submit proposals
- **Voting Period**: 1,008 blocks (~7 days)
- **Vote Options**: "endorse" or "reject"
- **Outcome Determination**: Simple majority of deposited tokens

## Read-Only Functions

Query contract state without transactions:

- `get-proposal`: Retrieve complete proposal details
- `get-vote`: Check how a participant voted on a proposal
- `get-deposit`: View a participant's deposited amount
- `get-total-deposited`: Total STX deposited across all participants
- `get-total-proposals`: Number of proposals submitted

## Security Considerations

- Participants can only vote once per proposal
- Voting is only allowed during the active period
- Deposits are locked in the contract and withdrawable by participants
- Proposal outcomes cannot be changed once finalized

## Use Cases

- **DAOs**: Decentralized autonomous organizations making collective decisions
- **Community Treasuries**: Allocating pooled funds to worthy initiatives
- **Protocol Governance**: Directing the evolution of blockchain protocols
- **Grant Programs**: Democratic distribution of development funding

## Getting Started

Deploy the contract to Stacks testnet or mainnet, then interact using the Stacks CLI, web wallets, or custom dApps.
