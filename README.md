# Sunday Batch Cooking Fantasy Simulator

A blockchain-based reality check system that transforms grocery store quinoa purchases into accurate predictions of Tuesday pizza delivery orders and wilted vegetable drawer archaeology.

## Overview

The Sunday Batch Cooking Fantasy Simulator is a decentralized application built on the Stacks blockchain using Clarity smart contracts. This system humorously tracks the eternal cycle of ambitious Sunday meal prep plans versus the stark reality of weekday food choices.

## Features

### Core Functionality
- **Meal Prep Investment Tracking**: Monitor the lifecycle of glass containers from purchase to permanent leftover storage
- **Recipe Bookmark Analysis**: Quantify the exponential growth of saved "quick healthy meals" versus actual cooking frequency
- **Predictive Analytics**: Transform quinoa purchases into accurate pizza delivery predictions
- **Drawer Archaeology**: Track the decay timeline of forgotten vegetables

### Smart Contracts

#### 1. Container Investment Waste Calculator
Quantifies the cost-per-use of glass meal prep containers currently serving as leftover storage in the back of the fridge.

**Key Features:**
- Container registration and lifecycle tracking
- Cost analysis per usage
- Storage time calculations
- ROI metrics for meal prep investments

#### 2. Recipe Bookmark to Actual Cooking Ratio
Measures the exponential growth of saved 'quick healthy meals' versus the steady diet of cereal for dinner.

**Key Features:**
- Recipe bookmark tracking
- Cooking frequency monitoring
- Ratio calculations and trend analysis
- Reality vs. expectation metrics

## Technical Architecture

### Blockchain: Stacks
- **Network**: Stacks Mainnet/Testnet
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet

### Contract Structure
```
contracts/
├── container-investment-waste-calculator.clar
└── recipe-bookmark-to-actual-cooking-ratio.clar
```

### Data Models

#### Container Data
- Container ID
- Purchase date and cost
- Usage frequency
- Current storage contents
- Last access timestamp

#### Recipe Data
- Bookmark timestamp
- Recipe complexity score
- Actual cooking attempts
- Success rate
- Alternative meal choices

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet)
- [Node.js](https://nodejs.org/)
- [Git](https://git-scm.com/)

### Installation

1. Clone the repository:
```bash
git clone https://github.com/imranamuhammad618-stack/Sunday-Batch-Cooking-Fantasy-Simulator.git
cd Sunday-Batch-Cooking-Fantasy-Simulator
```

2. Install dependencies:
```bash
npm install
```

3. Check contracts:
```bash
clarinet check
```

### Development

#### Running Tests
```bash
clarinet test
```

#### Local Development
```bash
clarinet console
```

#### Deploying Contracts
```bash
clarinet deploy --network testnet
```

## Usage Examples

### Container Investment Tracking
```clarity
;; Register a new meal prep container
(contract-call? .container-investment-waste-calculator register-container 
  u1 u2999 "Glass meal prep set")

;; Log container usage
(contract-call? .container-investment-waste-calculator log-usage u1)

;; Calculate cost per use
(contract-call? .container-investment-waste-calculator get-cost-per-use u1)
```

### Recipe Bookmark Analysis
```clarity
;; Bookmark a new recipe
(contract-call? .recipe-bookmark-to-actual-cooking-ratio bookmark-recipe 
  "30-minute healthy pasta" u3)

;; Log actual cooking attempt
(contract-call? .recipe-bookmark-to-actual-cooking-ratio log-cooking-attempt 
  u1 true)

;; Get cooking ratio
(contract-call? .recipe-bookmark-to-actual-cooking-ratio get-cooking-ratio)
```

## Contract Functions

### Container Investment Waste Calculator
- `register-container`: Add new meal prep containers
- `log-usage`: Track container usage events
- `get-cost-per-use`: Calculate ROI metrics
- `get-container-stats`: Retrieve container lifecycle data

### Recipe Bookmark to Actual Cooking Ratio
- `bookmark-recipe`: Save recipe intentions
- `log-cooking-attempt`: Record actual cooking events
- `get-cooking-ratio`: Calculate reality vs. expectation ratios
- `get-weekly-stats`: Analyze weekly cooking patterns

## Testing

The project includes comprehensive test suites for both contracts:

```bash
# Run all tests
npm test

# Run specific contract tests
clarinet test tests/container-investment-waste-calculator_test.ts
clarinet test tests/recipe-bookmark-to-actual-cooking-ratio_test.ts
```

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- Built with [Clarinet](https://github.com/hirosystems/clarinet)
- Powered by [Stacks Blockchain](https://www.stacks.co/)
- Inspired by the eternal optimism of Sunday meal preppers everywhere

## Roadmap

- [ ] Mobile app for real-time container tracking
- [ ] Integration with grocery store APIs
- [ ] Machine learning predictions for cooking behavior
- [ ] NFT rewards for consistent meal prep achievers
- [ ] Social features for meal prep accountability

---

*"Because someone needs to quantify the gap between quinoa ambitions and pizza reality."*