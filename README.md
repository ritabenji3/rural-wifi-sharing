
## Overview

This smart contract system enables rural communities to share internet connectivity through a transparent, trustless infrastructure. Network providers can register hotspots, users can purchase data packages, and the system automatically tracks usage and distributes payments based on actual consumption.

## Core Features

### Network Provider Management
- Register and manage Wi-Fi hotspots with location metadata
- Set pricing tiers for data packages
- Track total data served and revenue earned
- Enable/disable hotspot availability
- Withdraw accumulated earnings

### User Data Management
- Purchase data packages with STX tokens
- Real-time balance tracking across multiple providers
- Automatic deduction based on usage
- Refund unused credits when needed
- View consumption history

### Usage Tracking & Billing
- IoT-verified data consumption recording
- Transparent billing calculations
- Automated payment settlement
- Provider revenue distribution
- Usage analytics and reporting

### Administrative Controls
- Platform fee configuration
- Emergency pause functionality
- Provider verification system
- Dispute resolution mechanisms
- System-wide statistics

## Technical Architecture

### Data Structures

**Hotspot Registry**
- Unique hotspot identifier
- Provider principal address
- Geographic location data
- Pricing per megabyte
- Active/inactive status
- Total data served
- Revenue accumulation

**User Accounts**
- Principal-based identification
- Per-provider data balances
- Total consumption metrics
- Transaction history
- Active status tracking

**Usage Records**
- Session identifiers
- Timestamp tracking
- Data volume consumed
- Cost calculations
- Provider attribution

## How It Works

1. **Provider Registration**: Network operators register their hotspots with location and pricing information
2. **User Onboarding**: Community members create accounts by purchasing initial data packages
3. **Data Purchase**: Users buy data credits that are locked to specific providers
4. **Usage Recording**: IoT devices report consumption data to the blockchain
5. **Automatic Billing**: Smart contract deducts credits based on actual usage
6. **Revenue Distribution**: Providers can withdraw earnings minus platform fees

## Economic Model

- Providers set their own pricing per MB
- Platform takes a configurable percentage fee
- Users only pay for data consumed
- Unused credits remain in user balances
- Transparent fee structure

## Security Features

- Contract owner controls for critical functions
- Emergency pause mechanism
- Balance validation checks
- Overflow/underflow protection
- Access control on sensitive operations

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Basic understanding of Clarity smart contracts

### Installation

```bash
clarinet check
clarinet test
```

### Usage Examples

**Register a hotspot:**
```clarity
(contract-call? .rural-wifi-network register-hotspot "HOTSPOT-001" "Rural Area 1" u100)
```

**Purchase data:**
```clarity
(contract-call? .rural-wifi-network purchase-data "HOTSPOT-001" u10000)
```

**Record usage:**
```clarity
(contract-call? .rural-wifi-network record-usage u1 "session-123" u500 u50000)
```

## Benefits

### For Rural Communities
- Affordable internet access through resource sharing
- Pay only for actual usage
- Transparent pricing and billing
- Community-owned infrastructure

### For Network Providers
- Additional revenue stream
- Automated billing and collection
- No intermediary payment processors
- Real-time earnings tracking

### For the Ecosystem
- Bridges the digital divide
- Promotes decentralized infrastructure
- Creates economic opportunities
- Blockchain-verified transparency

## Future Enhancements

- Multi-token payment support
- Dynamic pricing based on demand
- Reputation system for providers
- Bandwidth quality metrics
- Mobile app integration
- Data package gifting
- Referral rewards

## License

MIT License - Open source for community benefit

## Support

For questions, issues, or contributions, please refer to the project documentation or contact the development team.
