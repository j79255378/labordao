# Labordao - Union Voting DAO

A decentralized autonomous organization (DAO) built on the Stacks blockchain using Clarity smart contracts, specifically designed for labor union decision-making and democratic governance. Labordao empowers union members with transparent, secure, and immutable voting mechanisms for critical labor decisions.

## 🚀 Overview

Labordao addresses the need for transparent and democratic decision-making within labor unions. The system enables union members to participate in governance through:

- **Transparent Voting**: All votes are recorded on-chain for complete transparency
- **Democratic Governance**: Equal participation rights for all verified union members
- **Secure Ballots**: Cryptographically secure voting with prevention of double voting
- **Proposal Management**: Structured proposal creation and lifecycle management
- **Quorum Requirements**: Configurable participation thresholds for valid decisions
- **Time-bound Voting**: Defined voting periods for structured decision-making

## 🔧 Core Features

- **Member Registration**: Secure onboarding of verified union members
- **Proposal Creation**: Submit proposals for union votes (contract negotiations, strike actions, leadership elections)
- **Democratic Voting**: One-member-one-vote system with secret ballot options
- **Quorum Management**: Configurable minimum participation requirements
- **Vote Tallying**: Automated and transparent vote counting
- **Proposal Status Tracking**: Real-time status updates (pending, active, passed, rejected)
- **Time Management**: Automatic voting period enforcement
- **Results Publication**: Immutable voting results available to all members

## 📋 Smart Contracts

### `union-dao.clar`
Core DAO contract managing member registration, governance rights, and union administration.

### `voting-system.clar`
Advanced voting mechanism handling proposal creation, ballot management, and vote tallying.

## 🛠 Technology Stack

- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest + TypeScript

## 📦 Project Structure

```
labordao/
├── contracts/           # Clarity smart contracts
├── tests/              # Contract tests
├── settings/           # Network configuration
├── Clarinet.toml       # Project configuration
└── package.json        # Dependencies and scripts
```

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js for running tests

### Installation
```bash
git clone <repository-url>
cd labordao
npm install
```

### Testing
```bash
clarinet check          # Validate contract syntax
npm test                # Run full test suite
```

### Local Development
```bash
clarinet console        # Interactive Clarity console
clarinet integrate      # Integration testing
```

## 📈 Contract Usage Examples

### Registering as Union Member
```clarity
;; Register as a verified union member
(contract-call? .union-dao register-member
  "John Worker"
  "Local 123"
  "john.worker@email.com")
```

### Creating a Proposal
```clarity
;; Submit a new proposal for union vote
(contract-call? .voting-system create-proposal
  "Contract Negotiation 2024"
  "Approve new collective bargaining agreement with 5% wage increase"
  u7)  ;; 7 days voting period
```

### Casting a Vote
```clarity
;; Vote on an active proposal
(contract-call? .voting-system cast-vote
  u1    ;; proposal-id
  true  ;; vote (true = yes, false = no))
```

## 🎯 Use Cases

### For Union Members
- **Democratic Participation**: Vote on important union decisions
- **Transparent Governance**: View all proposals and voting results
- **Equal Voice**: One-member-one-vote ensures equal representation
- **Secure Process**: Cryptographic security prevents vote manipulation

### For Union Leadership
- **Efficient Governance**: Streamlined proposal and voting processes
- **Transparent Decision Making**: Build trust through open voting records
- **Automated Administration**: Reduce manual vote counting and administration
- **Compliance**: Maintain auditable records of all union decisions

### For Labor Relations
- **Contract Ratification**: Democratic approval of collective bargaining agreements
- **Strike Authorization**: Secure voting on labor action decisions
- **Leadership Elections**: Fair and transparent union officer elections
- **Policy Decisions**: Member input on union policies and initiatives

## 🔄 Types of Union Decisions

### Contract Negotiations
- Collective bargaining agreement ratification
- Wage increase proposals
- Benefits package changes
- Working conditions improvements

### Labor Actions
- Strike authorization votes
- Work slowdown decisions
- Solidarity actions
- Boycott campaigns

### Union Governance
- Officer elections
- Constitutional amendments
- Dues adjustments
- Merger/affiliation decisions

## 🛡️ Security Features

- **Member Verification**: Only registered members can vote
- **Double Voting Prevention**: One vote per member per proposal
- **Immutable Records**: All votes permanently recorded on blockchain
- **Transparent Counting**: Open-source vote tallying algorithms
- **Quorum Requirements**: Minimum participation thresholds

## 🔄 Future Enhancements

While this implementation provides a solid foundation, potential extensions include:
- **Delegation Systems**: Proxy voting for absent members
- **Multi-Choice Voting**: Support for ranked choice and multi-option ballots
- **Secret Ballots**: Privacy-preserving voting mechanisms
- **Mobile Integration**: Smartphone apps for easier member participation
- **Multi-Union Support**: Federation-level decision making

## 🤝 Contributing

This project demonstrates Clarity smart contract development patterns for democratic governance and organizational decision-making systems.

## 📄 License

MIT License - see LICENSE file for details.

## 🔗 Resources

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://docs.hiro.so/clarinet/)
