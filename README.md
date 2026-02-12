# StackGrants 

A decentralized Bitcoin-backed grant funding platform built on Stacks blockchain, enabling transparent and community-governed funding for open-source projects, public goods, and innovative ideas in the Bitcoin ecosystem.

##  Overview

StackGrants leverages the security of Bitcoin and the smart contract capabilities of Stacks to create a trustless grant funding platform where:

- **Proposers** can submit funding proposals for their projects
- **Community** votes on which proposals deserve funding
- **Contributors** fund approved proposals with STX tokens
- **Milestones** ensure accountability through staged fund releases

##  Features

### Core Functionality

- **Proposal Creation**: Anyone can submit a grant proposal with detailed descriptions and funding goals
- **Democratic Voting**: Community-driven approval process with configurable voting periods
- **Transparent Funding**: Track contributions and funding progress in real-time
- **Milestone-Based Releases**: Funds released incrementally as project milestones are completed
- **Bitcoin Security**: Leverages Stacks' connection to Bitcoin for settlement and security

### Smart Contract Features

-  Create and manage grant proposals
-  Community voting with weighted votes
-  Secure fund collection and distribution
-  Milestone tracking and fund release
-  Proposal status management (Active, Approved, Funded, Completed)
-  Anti-double-voting protection
-  Contribution tracking per user
-  Quorum and approval threshold checks

##  Architecture

### Contract Structure
```
stackgrants.clar
├── Constants & Error Codes
├── Data Variables (proposal count, voting parameters)
├── Data Maps
│   ├── proposals: Core proposal data
│   ├── votes: Individual vote records
│   ├── contributions: Funding contributions
│   └── milestones: Project milestone tracking
├── Read-Only Functions
│   ├── get-proposal
│   ├── get-vote
│   ├── get-contribution
│   └── get-milestone
└── Public Functions
    ├── create-proposal
    ├── vote
    ├── finalize-voting
    ├── contribute
    ├── add-milestone
    ├── complete-milestone
    └── release-milestone-funds
```

### Proposal Lifecycle
```
┌─────────────┐
│   Created   │
└──────┬──────┘
       │
       v
┌─────────────┐     Voting Period Ends
│   Active    ├────────────────────┐
│  (Voting)   │                    │
└─────────────┘                    v
                            ┌──────────────┐
                            │  Approved /  │
                            │  Rejected    │
                            └──────┬───────┘
                                   │
                                   v (if approved)
                            ┌──────────────┐
                            │   Funding    │
                            │ In Progress  │
                            └──────┬───────┘
                                   │
                                   v (goal reached)
                            ┌──────────────┐
                            │    Funded    │
                            └──────┬───────┘
                                   │
                                   v (all milestones done)
                            ┌──────────────┐
                            │  Completed   │
                            └──────────────┘
```

##  Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0+
- [Node.js](https://nodejs.org/) v14+
- [Stacks Wallet](https://www.hiro.so/wallet)

### Installation

1. Clone the repository:
```bash
git clone https://github.com/onyinye560/StackGrants.git
cd stackgrants
```

2. Install dependencies:
```bash
clarinet install
```

3. Run tests:
```bash
clarinet test
```

4. Check the contract:
```bash
clarinet check
```

### Local Development

Start the Clarinet console:
```bash
clarinet console
```

Example interactions:
```clarity
;; Create a proposal
(contract-call? .stackgrants create-proposal 
  "DeFi Protocol" 
  u"Building a decentralized exchange" 
  u1000000 
  u200)

;; Vote on proposal #1
(contract-call? .stackgrants vote u1 true u100)

;; Check proposal details
(contract-call? .stackgrants get-proposal u1)
```

##  Usage Examples

### Creating a Proposal
```clarity
(contract-call? .stackgrants create-proposal
  "Open Source Wallet"
  u"Developing a user-friendly Bitcoin wallet for Stacks"
  u5000000  ;; 5 STX funding goal
  u1008     ;; ~7 days voting period
)
```

### Voting on a Proposal
```clarity
;; Vote YES with weight of 100
(contract-call? .stackgrants vote 
  u1     ;; proposal-id
  true   ;; yes vote
  u100   ;; vote weight
)
```

### Contributing Funds
```clarity
;; After proposal is approved
(contract-call? .stackgrants contribute
  u1        ;; proposal-id
  u1000000  ;; 1 STX contribution
)
```

### Managing Milestones
```clarity
;; Add milestone (proposer only)
(contract-call? .stackgrants add-milestone
  u1
  u"Complete smart contract audit"
  u2000000  ;; 2 STX for this milestone
)

;; Mark milestone complete
(contract-call? .stackgrants complete-milestone u1 u1)

;; Release milestone funds
(contract-call? .stackgrants release-milestone-funds u1 u1)
```

##  Roadmap

- [ ] Core grant proposal functionality
- [ ] Voting mechanism
- [ ] Milestone-based fund release
- [ ] Quadratic voting support
- [ ] Multi-signature proposal approval
- [ ] Integration with Bitcoin DeFi protocols
- [ ] Frontend web interface
- [ ] Reputation system for proposers
- [ ] Grant categories and tags
- [ ] Advanced analytics dashboard