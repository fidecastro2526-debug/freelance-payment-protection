# Freelance Payment Protection

A blockchain-based gig economy platform protecting freelancers and clients through milestone-based payments, work verification, dispute arbitration, and reputation scoring.

## Overview

The Freelance Payment Protection platform provides a secure, fair, and transparent payment system built on the Stacks blockchain using Clarity smart contracts. This system enables freelancers and clients to engage in projects with milestone-based escrow protection, ensuring both parties are protected throughout the project lifecycle.

## Features

### Core Capabilities
- **Milestone-Based Payments**: Break projects into verifiable milestones with escrow protection
- **Work Verification**: Submit and review deliverables for each milestone
- **Dispute Arbitration**: Built-in mechanisms for resolving conflicts between parties
- **Reputation Scoring**: Track and display performance ratings for freelancers and clients
- **Escrow Management**: Secure fund holding until milestone completion

### Use Cases
- **Freelance Development**: Software development with milestone tracking
- **Design Projects**: Graphic design, UI/UX work with iterative reviews
- **Content Creation**: Writing, video, and media production
- **Consulting Services**: Professional services with deliverable-based payments
- **Remote Work**: Any gig economy work requiring payment protection

## Smart Contracts

### freelance-escrow-system
The comprehensive contract managing freelance payments:
- Creates project escrows with milestone definitions
- Manages fund deposits from clients
- Processes deliverable submissions and approvals
- Handles payment releases per milestone
- Facilitates dispute resolution
- Maintains reputation scores for both parties

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for testnet/mainnet deployment
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/[username]/freelance-payment-protection.git
cd freelance-payment-protection

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

### Development

```bash
# Run contract checks
clarinet check

# Run tests
npm test

# Open Clarinet console
clarinet console
```

## Contract Architecture

The freelance payment system follows a milestone-based workflow:

1. **Project Creation**: Client creates project with milestones and budget
2. **Fund Deposit**: Client deposits funds into escrow
3. **Work Submission**: Freelancer submits deliverables for each milestone
4. **Review Process**: Client reviews and approves/rejects submissions
5. **Payment Release**: Funds released upon milestone approval
6. **Reputation Update**: Both parties rate each other after completion

## Security Features

- **Escrow protection**: Funds held securely until work is verified
- **Multi-stage approvals**: Milestone-based verification prevents disputes
- **Dispute resolution**: Neutral arbitration for conflicts
- **Reputation system**: Accountability through public ratings
- **Time-locked deadlines**: Automatic refunds for expired projects
- **Access controls**: Role-based permissions for freelancers and clients

## Milestone Management

Each project supports multiple milestones with:
- Description and deliverable requirements
- Individual payment amounts
- Submission and review tracking
- Approval status
- Completion timestamps

## Reputation System

Tracks performance metrics including:
- Completed projects
- Total earnings/spending
- Average ratings
- Dispute history
- On-time delivery rate

## Testing

Comprehensive test suite covering:
- Project creation and funding
- Milestone submission workflows
- Payment release scenarios
- Dispute handling
- Reputation scoring
- Edge cases and error conditions

## Deployment

### Testnet
```bash
clarinet deploy --testnet
```

### Mainnet
```bash
clarinet deploy --mainnet
```

## API Reference

See the contract documentation in the `contracts/` directory for detailed function specifications, parameters, and return values.

## Contributing

Contributions are welcome! Please follow the standard Git workflow:
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For questions or issues:
- Open a GitHub issue
- Review documentation in `/docs`
- Check community discussions

## Roadmap

- [ ] Multi-currency support
- [ ] Integration with payment gateways
- [ ] Advanced dispute resolution mechanisms
- [ ] Automated tax documentation
- [ ] Mobile app integration
- [ ] AI-powered work verification
