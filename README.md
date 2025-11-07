# Slack-Mode-Director

A blockchain-based notification orchestration system built on the Stacks blockchain using Clarity smart contracts.

## Overview

Slack-Mode-Director is a decentralized system that orchestrates notification modes by intent, allowing users to manage their focus states, flow periods, and collaboration preferences through smart contracts. The system provides programmable notification management with auto-expiring timers and preset configurations.

## Features

### Mode Presets
- **Focus Mode**: Minimize distractions for deep work
- **Flow Mode**: Balanced notifications for productive sessions
- **Collaborate Mode**: Full notifications for team engagement
- Presets are tied to application focus context

### Intent Switcher
- Quick toggle between notification modes
- Auto-expiring timers for temporary mode changes
- Configurable duration settings
- State persistence on-chain

## Architecture

The system consists of two main smart contracts:

### 1. mode-presets.clar
Manages focus, flow, and collaborate presets with application-specific configurations.

### 2. intent-switcher.clar
Handles quick mode toggling with automatic expiration timers.

## Use Cases

- **Remote Work**: Manage availability states across distributed teams
- **Time Management**: Enforce focus periods with blockchain-backed commitments
- **Productivity Tracking**: On-chain record of work modes and durations
- **Team Coordination**: Signal collaboration availability to team members

## Technical Details

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (for testing)

### Installation

```bash
git clone <repository-url>
cd Slack-Mode-Director
clarinet check
```

### Testing

```bash
clarinet test
```

## Contract Deployment

Deploy to testnet:
```bash
clarinet deploy --testnet
```

Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Security Considerations

- All mode changes are owner-restricted
- Timer expirations are validated on-chain
- No cross-contract dependencies for enhanced security
- Read-only functions for state verification

## License

MIT License

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## Contact

For questions or support, please open an issue in the GitHub repository.
