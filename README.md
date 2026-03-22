A blockchain-based emergency relief funding system that provides transparent distribution of aid to verified disaster victims through smart contract automation.

## Overview

This smart contract manages disaster relief campaigns by enabling transparent fundraising, victim registration, and equitable fund distribution. All operations are recorded on-chain, ensuring accountability and trust in emergency response situations.

## Core Features

### Campaign Management
- Create relief campaigns with specific funding goals and deadlines
- Track campaign status (active, paused, completed)
- Administrative controls for emergency situations
- Automatic campaign closure after deadline expiration

### Donation Processing
- Accept STX donations from contributors
- Real-time tracking of total funds raised
- Individual donor contribution records
- Transparent fund accumulation

### Victim Registration
- Verified victim enrollment system
- Multi-category disaster classification
- Prevention of duplicate registrations
- Status tracking for aid recipients

### Fund Distribution
- Equal distribution model across verified victims
- Proportional allocation based on campaign funds
- One-time claim mechanism per victim
- Automatic calculation of individual share amounts

### Transparency & Governance
- Public access to campaign statistics
- Donation history visibility
- Victim count tracking
- Administrative oversight capabilities

## Technical Specifications

### Data Structures

**Campaigns**: Relief campaign metadata including organizer, funding goal, raised amount, victim count, deadline, and status

**Donations**: Individual contribution records with donor address and amount

**Victims**: Registered disaster-affected individuals with verification status and disaster type

**Claims**: Distribution records tracking relief payments to victims

### Access Control

- **Admin Functions**: Campaign creation, victim verification, emergency controls
- **Public Functions**: Donations, fund claiming, information queries
- **Read-Only Functions**: Campaign details, statistics, verification checks

### Safety Features

- Deadline enforcement
- Duplicate prevention mechanisms
- Zero-amount protection
- Status validation checks
- Balance verification

## Usage

### For Campaign Organizers
1. Deploy contract with admin privileges
2. Create campaign with funding goal and deadline
3. Verify disaster victims
4. Monitor donation progress
5. Manage distribution process

### For Donors
1. Review active campaigns
2. Contribute STX to chosen campaign
3. Track total contributions
4. Monitor fund utilization

### For Verified Victims
1. Register with campaign organizer
2. Await verification
3. Claim allocated relief funds after campaign completion
4. Receive equal share of total raised amount

## Security Considerations

- Only verified victims can claim funds
- Single claim per victim enforced
- Admin-only victim verification
- Campaign status controls prevent unauthorized actions
- Time-based restrictions via deadline mechanism

## Contract Functions

### Administrative
- `create-campaign`: Launch new relief campaign
- `verify-victim`: Add verified disaster victims
- `toggle-campaign-status`: Pause/resume campaigns

### Public Actions
- `donate-to-campaign`: Contribute funds
- `claim-relief-funds`: Receive allocated aid

### Information Queries
- `get-campaign-details`: Retrieve campaign information
- `get-total-donations`: Check fundraising progress
- `is-verified-victim`: Confirm victim registration status
- `has-claimed-relief`: Verify claim status
- `get-claimable-amount`: Calculate available relief amount

## Development

Built with Clarity smart contract language for Stacks blockchain deployment.

### Prerequisites
- Clarinet CLI
- Stacks wallet
- Basic understanding of Clarity syntax

### Testing
Run contract validation:
```bash
clarinet check
```

### Deployment
Configure network settings in `Clarinet.toml` and deploy using Clarinet deployment plans.

## License

Open source - use responsibly for humanitarian purposes.
