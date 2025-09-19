# DAO Governance Smart Contract

A comprehensive decentralized governance system built on the Stacks blockchain for managing Decentralized Autonomous Organizations (DAOs). This smart contract enables democratic decision-making, treasury management, and member participation through a robust voting mechanism.

## Features

### Core Governance Features
- **Proposal Creation**: Members can create proposals with various types and requirements
- **Democratic Voting**: Weighted voting based on token holdings or delegated power
- **Treasury Management**: Automated execution of approved treasury proposals
- **Delegation System**: Members can delegate their voting power to trusted representatives
- **Execution Delays**: Time-locked execution for security and transparency
- **Quorum Requirements**: Configurable participation thresholds for valid votes

### Proposal Types Supported
- Treasury Proposals (`TYPE-TREASURY`) - Fund allocation and spending
- Governance Proposals (`TYPE-GOVERNANCE`) - Protocol parameter changes
- Membership Proposals (`TYPE-MEMBERSHIP`) - Member admission and removal
- Parameter Proposals (`TYPE-PARAMETER`) - System configuration updates

### Voting & Status Management
- **Vote Types**: Yes, No, Abstain options with weighted power
- **Proposal Status**: Active, Passed, Failed, Executed, Cancelled
- **Real-time Tracking**: Live vote counting and outcome calculation
- **Transparency**: Full audit trail of all votes and decisions

## System Architecture

### Core Components

1. **Proposals Map**: Complete proposal data including voting results and execution status
2. **Member Voting Power**: Token-based voting weights with delegation support
3. **Vote Records**: Individual vote tracking with timestamps and power amounts
4. **Treasury Management**: Automated fund management and transaction logging
5. **Delegation System**: Power delegation with revocation capabilities

### Security & Validation

- Comprehensive input validation for all parameters
- Role-based access control (DAO admin, members)
- Time-locked execution with configurable delays
- Anti-double voting mechanisms
- Principal validation to prevent invalid addresses
- Safe math operations for vote counting

## Installation & Setup

### Prerequisites
- Stacks CLI installed
- Clarity development environment
- STX tokens for deployment and operations

### Deployment
```bash
# Deploy to local testnet
stacks deploy contracts/dao-governance.clar

# Deploy to Stacks mainnet
stacks deploy contracts/dao-governance.clar --network mainnet
```

### Initial Configuration
```clarity
;; Set initial voting power for founding members
(contract-call? .dao-governance set-voting-power 'SP123...MEMBER u1000000)

;; Configure quorum threshold (50% = 5000 basis points)
(contract-call? .dao-governance set-quorum-threshold u5000)

;; Set proposal creation threshold
(contract-call? .dao-governance set-voting-power-threshold u100000)
```

## Usage Examples

### Creating a Treasury Proposal

```clarity
(contract-call? .dao-governance create-proposal
  u1                             ;; TYPE-TREASURY
  "Fund Development Team"        ;; title
  "Allocate 50 STX for Q4 development milestones and bug bounties" ;; description
  u1008                          ;; 7 days voting duration
  u50000000                      ;; 50 STX in microSTX
  (some 'SP456...RECIPIENT)      ;; recipient principal
)
```

### Voting on Proposals

```clarity
;; Vote YES on proposal #1
(contract-call? .dao-governance vote-on-proposal u1 u1)

;; Vote NO on proposal #2  
(contract-call? .dao-governance vote-on-proposal u2 u2)

;; Abstain from proposal #3
(contract-call? .dao-governance vote-on-proposal u3 u3)
```

### Delegating Voting Power

```clarity
;; Delegate voting power to a trusted member
(contract-call? .dao-governance delegate-voting-power 'SP789...DELEGATE)

;; Revoke delegation
(contract-call? .dao-governance revoke-delegation)
```

### Treasury Operations

```clarity
;; Deposit funds to DAO treasury
(contract-call? .dao-governance deposit-to-treasury u10000000) ;; 10 STX

;; Check treasury balance
(contract-call? .dao-governance get-dao-treasury)
```

## Governance Process

### 1. Proposal Lifecycle
1. **Creation**: Members with sufficient voting power create proposals
2. **Voting Period**: Active voting for specified duration
3. **Finalization**: Calculate results after voting ends
4. **Execution**: Execute approved proposals after delay period

### 2. Voting Requirements
- **Proposal Creation**: Minimum voting power threshold (configurable)
- **Voting Eligibility**: Any member with voting power > 0
- **Quorum**: Minimum participation percentage for validity
- **Majority**: Simple majority of decisive votes (Yes vs No)

### 3. Execution Timeline
```
Proposal Created → Voting Period → Results → Execution Delay → Execute
     |              (1-14 days)     |         (~1 day)        |
     └─────────────────────────────┴──────────────────────────┘
                    Total Process Time
```

## Query Functions

### Proposal Information
```clarity
;; Get complete proposal details
(contract-call? .dao-governance get-proposal u1)

;; Check if proposal is currently active
(contract-call? .dao-governance is-proposal-active u1)

;; Calculate current voting results
(contract-call? .dao-governance calculate-proposal-result u1)
```

### Member Information
```clarity
;; Get member's voting power and delegation status
(contract-call? .dao-governance get-member-voting-power 'SP123...MEMBER)

;; Get member's proposal history
(contract-call? .dao-governance get-member-proposals 'SP123...MEMBER)

;; Check how member voted on specific proposal
(contract-call? .dao-governance get-proposal-vote u1 'SP123...MEMBER)
```

### System Status
```clarity
;; Get current quorum threshold
(contract-call? .dao-governance get-quorum-threshold)

;; Get treasury balance
(contract-call? .dao-governance get-dao-treasury)

;; Get next proposal ID
(contract-call? .dao-governance get-next-proposal-id)
```

## Administrative Functions

### DAO Configuration
```clarity
;; Update quorum requirements (DAO admin only)
(contract-call? .dao-governance set-quorum-threshold u6000) ;; 60%

;; Set voting power for members (DAO admin only)
(contract-call? .dao-governance set-voting-power 'SP123...MEMBER u2000000)

;; Transfer DAO admin role
(contract-call? .dao-governance set-dao-admin 'SP456...NEW-ADMIN)
```

### Emergency Controls
```clarity
;; Cancel proposal in emergency (DAO admin only)
(contract-call? .dao-governance emergency-cancel-proposal u5)
```

## Economic Model

### Treasury Management
- **Funding**: Members deposit STX to shared treasury
- **Spending**: Only through approved treasury proposals
- **Transparency**: All transactions recorded and auditable
- **Security**: Multi-step approval process with time delays

### Voting Power Distribution
- **Token-Based**: Voting power proportional to token holdings
- **Delegation**: Members can delegate to active participants
- **Dynamic**: Admin can adjust member voting power as needed
- **Fair**: Prevents concentration through delegation limits

## Security Features

- **Access Control**: Role-based permissions for admin functions
- **Time Locks**: Execution delays prevent rushed decisions
- **Double-Vote Prevention**: Members cannot vote twice on same proposal
- **Input Validation**: Comprehensive parameter checking
- **Emergency Controls**: Admin override for critical situations
- **Audit Trail**: Complete history of all governance actions

## Error Handling

The contract includes comprehensive error codes:

- `ERR-UNAUTHORIZED-ACCESS` (u100): Permission denied
- `ERR-INVALID-PROPOSAL-ID` (u101): Invalid proposal ID
- `ERR-PROPOSAL-NOT-FOUND` (u102): Proposal doesn't exist  
- `ERR-VOTING-PERIOD-ENDED` (u103): Voting has closed
- `ERR-INSUFFICIENT-TOKENS` (u104): Not enough voting power or funds
- `ERR-ALREADY-VOTED` (u106): Member already voted on proposal
- `ERR-QUORUM-NOT-MET` (u112): Insufficient participation
- `ERR-VOTING-NOT-ENDED` (u115): Voting period still active

## Development & Testing

### Testing Scenarios
- [ ] Proposal creation with various types and parameters
- [ ] Voting mechanics with different power distributions
- [ ] Delegation and revocation workflows
- [ ] Treasury deposit and withdrawal operations  
- [ ] Quorum calculations and threshold enforcement
- [ ] Execution delays and time-locked operations
- [ ] Administrative function access control
- [ ] Edge cases for expired/cancelled proposals

### Integration Considerations
- Compatible with SIP-010 fungible tokens for voting power
- Extensible for custom proposal types
- Event logging for external indexing
- Multi-signature compatibility for enhanced security

## Use Cases

### Decentralized Organizations
- **Investment DAOs**: Collective investment decisions and fund management
- **Protocol DAOs**: Governance of DeFi protocols and parameter updates
- **Grant DAOs**: Community-driven funding allocation
- **Social DAOs**: Member-governed communities and resource allocation

### Enterprise Applications
- **Corporate Governance**: Shareholder voting on company decisions
- **Consortium Management**: Multi-party business decision making
- **Fund Management**: Transparent investment committee operations
- **Community Treasury**: Decentralized resource allocation

## Advanced Features

### Future Enhancements
- **Quadratic Voting**: Reduce influence of large token holders
- **Conviction Voting**: Time-weighted preference signaling
- **Multi-Token Support**: Voting with various token types
- **Proposal Templates**: Standardized proposal formats
- **Automatic Execution**: Smart contract integration for parameter changes
- **Reputation Systems**: Merit-based voting power adjustments

### Integration Possibilities
- **Token Standards**: SIP-010 fungible token integration
- **Oracle Integration**: External data for informed voting
- **Cross-Chain**: Bridge governance across multiple blockchains
- **Analytics**: Real-time governance metrics and dashboards

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add comprehensive tests for new functionality
4. Ensure all existing tests pass
5. Submit a pull request with detailed description

### Development Guidelines
- Follow Clarity best practices and conventions
- Include comprehensive test coverage
- Document all public functions thoroughly
- Consider gas optimization in all implementations
- Maintain backward compatibility when possible

## Resources

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [DAO Governance Best Practices](https://docs.stacks.co/clarity/security/)
- [Stacks Improvement Proposals](https://github.com/stacksgov/sips)

## Acknowledgments

Built with inspiration from leading DAO governance systems and adapted for the Stacks ecosystem's unique capabilities and security model.