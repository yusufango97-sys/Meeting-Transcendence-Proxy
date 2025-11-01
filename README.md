# Meeting-Transcendence-Proxy

**Joins meetings for you, says profound things at opportune times, and DMs you only if action is required.**

## Overview

Meeting-Transcendence-Proxy is a decentralized smart contract system built on the Stacks blockchain using Clarity. This project provides automated meeting assistance through two core smart contracts that work together to enhance meeting productivity.

## Architecture

The system consists of two independent smart contracts:

### 1. Zeitgeist Quote Emitter
**Purpose:** Injects calibrated insights like 'let's zoom out' when attention dips

This contract manages a curated collection of contextually-appropriate meeting phrases and insights. It tracks engagement metrics and deploys strategic quotes at optimal moments to maintain meeting momentum and redirect conversations productively.

**Key Features:**
- Quote library management with categories
- Engagement tracking and attention metrics
- Context-aware quote deployment
- Usage analytics and effectiveness scoring

### 2. Action Item Distiller
**Purpose:** Extracts next steps from hour-long meanders with 92% confidence

This contract processes meeting discussions to identify, extract, and organize actionable items. It maintains accountability by tracking task assignments, deadlines, and completion status.

**Key Features:**
- Automated action item extraction
- Task assignment and tracking
- Priority classification
- Deadline management
- Completion verification with confidence scoring

## Technology Stack

- **Language:** Clarity
- **Blockchain:** Stacks
- **Development Framework:** Clarinet
- **Testing:** Vitest

## Project Structure

```
Meeting-Transcendence-Proxy/
├── contracts/
│   ├── zeitgeist-quote-emitter.clar
│   └── action-item-distiller.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)
- Git

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Meeting-Transcendence-Proxy

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

## Development

### Creating New Contracts

```bash
clarinet contract new <contract-name>
```

### Running Tests

```bash
clarinet test
```

### Deployment

Deploy to different networks using the configuration files in the `settings/` directory:

- `Devnet.toml` - Local development
- `Testnet.toml` - Stacks testnet
- `Mainnet.toml` - Stacks mainnet

## Contract Details

### Zeitgeist Quote Emitter

The zeitgeist-quote-emitter contract provides functions to:
- Register and categorize meeting insights
- Track engagement patterns
- Deploy quotes based on context triggers
- Measure quote effectiveness

### Action Item Distiller

The action-item-distiller contract provides functions to:
- Extract actionable items from meeting context
- Assign tasks to participants
- Set and track deadlines
- Update task status
- Generate confidence scores for extracted actions

## Use Cases

1. **Automated Meeting Facilitation:** Deploy strategic insights when conversation stalls
2. **Task Management:** Never lose track of action items from long discussions
3. **Productivity Analytics:** Track meeting effectiveness and task completion
4. **Team Accountability:** Transparent task assignment and progress tracking

## Security Considerations

- All contracts are permissionless and trustless
- State changes are atomic and verifiable on-chain
- No cross-contract dependencies reduce attack surface
- Input validation on all public functions

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request

## License

This project is open source and available under the MIT License.

## Support

For issues, questions, or contributions, please open an issue on GitHub.

---

*Built with Clarity on Stacks blockchain*
