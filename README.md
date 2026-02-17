# Production-Hotfix-Friday-Simulator

A Clarity smart contract system that gamifies the chaotic world of production deployments, featuring certification tracking and competitive rollback metrics.

## Overview

This project consists of two interconnected smart contracts designed to bring humor and accountability to the software deployment lifecycle:

1. **Works On My Machine Certification** - A badge system that certifies code based on local testing success, regardless of production outcomes
2. **Rollback Speedrun Leaderboard** - A competitive leaderboard tracking the fastest deployment rollbacks after error detection

## Project Description

The Production-Hotfix-Friday-Simulator predicts catastrophic deployment timing, specifically targeting the dreaded 4:47 PM Friday deployment before a long weekend. This system provides a satirical yet functional approach to tracking deployment practices and rollback performance.

## Smart Contracts

### 1. Works On My Machine Certification (`works-on-my-machine-certification.clar`)

Issues official badges for code that passes laptop testing but fails in other environments. This contract manages:

- Badge issuance and tracking
- Developer certification records
- Environment compatibility metrics
- Badge revocation mechanisms

**Key Features:**
- Mint certification badges for successful local tests
- Track certification history per developer
- Query badge validity and status
- Administrative controls for badge management

### 2. Rollback Speedrun Leaderboard (`rollback-speedrun-leaderboard.clar`)

Maintains competitive rankings for the fastest `git revert` operations after detecting error spikes. This contract handles:

- Speedrun submission and verification
- Leaderboard rankings
- Personal best tracking
- Historical rollback data

**Key Features:**
- Submit rollback completion times
- View global leaderboard rankings
- Track personal speedrun records
- Calculate performance statistics

## Technical Stack

- **Language**: Clarity
- **Framework**: Clarinet
- **Blockchain**: Stacks
- **Testing**: Clarinet testing framework

## Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js and npm (for testing utilities)
- Basic understanding of Clarity smart contracts

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd Production-Hotfix-Friday-Simulator
```

2. Check contract syntax:
```bash
clarinet check
```

3. Run tests:
```bash
clarinet test
```

### Development

The project follows a structured branch strategy:
- `main` - Production-ready code with initialization files and documentation
- `development` - Active development branch containing all contracts

## Contract Architecture

### Data Structures

Both contracts utilize Clarity's native data types:
- `uint` for numeric values (times, counts, IDs)
- `principal` for user addresses
- `string-ascii` for text data
- Maps for efficient key-value storage
- Lists for ordered collections

### Error Handling

Comprehensive error codes for all failure scenarios:
- Authorization errors (err u100+)
- Validation errors (err u200+)
- State errors (err u300+)
- Business logic errors (err u400+)

## Usage Examples

### Claiming a Certification Badge

```clarity
(contract-call? .works-on-my-machine-certification mint-badge
    "Successfully ran on localhost:3000"
    u1234567890
)
```

### Submitting a Rollback Speedrun

```clarity
(contract-call? .rollback-speedrun-leaderboard submit-speedrun
    u42
    "Reverted 3 commits in record time"
)
```

### Viewing Leaderboard

```clarity
(contract-call? .rollback-speedrun-leaderboard get-leaderboard u10)
```

## Testing

Run the full test suite:

```bash
clarinet test
```

Check contract syntax:

```bash
clarinet check
```

## Project Structure

```
Production-Hotfix-Friday-Simulator/
├── contracts/
│   ├── works-on-my-machine-certification.clar
│   └── rollback-speedrun-leaderboard.clar
├── tests/
│   ├── works-on-my-machine-certification.test.ts
│   └── rollback-speedrun-leaderboard.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Contributing

1. Fork the repository
2. Create a feature branch from `development`
3. Make your changes
4. Run tests and syntax checks
5. Submit a pull request to `development`

## Deployment

Contracts can be deployed to:
- Devnet (local testing)
- Testnet (public testing)
- Mainnet (production)

Use Clarinet's deployment tools for each environment.

## Security Considerations

- All administrative functions are restricted to contract owner
- Input validation on all public functions
- Overflow protection on numeric operations
- Reentrancy protection through atomic operations

## Roadmap

- [ ] Integration with CI/CD monitoring tools
- [ ] Real-time error spike detection
- [ ] NFT badges for certification milestones
- [ ] Multi-chain deployment support
- [ ] Advanced analytics dashboard

## License

MIT License - Feel free to use this project for educational or entertainment purposes.

## Acknowledgments

Inspired by every developer who has ever deployed on a Friday afternoon and lived to regret it.

## Support

For issues, questions, or contributions, please open an issue on GitHub.

---

**Warning**: This project is intended for educational and entertainment purposes. Always follow proper deployment procedures in production environments!
