# Canal Leakage Detection

A blockchain-based system for detecting and managing canal seepage and structural leaks using IoT sensors, satellite SAR data, and smart contracts on the Stacks blockchain.

## Overview

The Canal Leakage Detection system combines real-world sensor data with blockchain technology to create a transparent, automated infrastructure monitoring solution. By leveraging satellite Synthetic Aperture Radar (SAR) imagery and water level sensors, the platform identifies potential leakage events and coordinates repair efforts through smart contract automation.

## Problem Statement

Canal infrastructure is critical for water distribution in agriculture and urban systems. However:

- **Undetected leaks** waste significant water resources
- **Manual inspection** is time-consuming and expensive
- **Delayed repairs** lead to structural degradation
- **Lack of transparency** in maintenance records

## Solution

This system addresses these challenges through:

1. **Automated Detection**: Real-time monitoring using SAR variance analysis and level sensor data
2. **Decentralized Records**: Immutable blockchain records of leak events and repairs
3. **Incentivized Repairs**: Bounty system for verified repairs with automated payouts
4. **Transparent Validation**: Post-repair verification ensures quality control

## Architecture

### Smart Contracts

#### 1. Anomaly Detection Contract
- Receives oracle data from SAR satellites and ground sensors
- Calculates variance thresholds for leak likelihood
- Flags anomalous readings for investigation
- Maintains historical sensor data
- Generates leak probability scores

#### 2. Repair Bounties Contract
- Creates repair bounties for detected leaks
- Manages contractor claims and submissions
- Validates repair completion through post-repair sensor data
- Automates payout distribution
- Tracks repair history and performance metrics

### Data Flow

```
Sensors/SAR → Oracles → Anomaly Detection Contract → Repair Bounty Contract → Contractors
                                  ↓                            ↓
                          Leak Records                  Repair Validation
```

## Features

### Anomaly Detection
- Multi-source data integration (SAR + level sensors)
- Configurable sensitivity thresholds
- Historical baseline comparison
- Severity classification (low/medium/high)
- Geographic coordinate tracking

### Repair Bounties
- Dynamic bounty amounts based on severity
- Contractor reputation system
- Time-bound repair windows
- Multi-stage validation process
- Automated payment release

### Security & Governance
- Role-based access control (admin, oracle, contractor)
- Emergency pause functionality
- Minimum stake requirements for contractors
- Dispute resolution mechanism

## Use Cases

1. **Agricultural Canal Networks**: Monitor irrigation canals to prevent water loss
2. **Urban Water Distribution**: Detect leaks in municipal water channels
3. **Hydroelectric Infrastructure**: Maintain penstock and canal integrity
4. **Mining Operations**: Monitor tailings dam seepage

## Technical Stack

- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Smart Contract Language**: Clarity
- **Data Sources**: Satellite SAR, IoT water level sensors
- **Oracle Integration**: Chainlink-compatible data feeds

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/fftfewere4445-del/Canal-Leakage-Detection.git
cd Canal-Leakage-Detection

# Install dependencies
npm install

# Check contracts
clarinet check

# Run tests
clarinet test
```

### Development

```bash
# Start Clarinet console
clarinet console

# Deploy to devnet
clarinet integrate
```

## Contract Functions

### Anomaly Detection
- `submit-sensor-reading`: Submit new sensor data
- `flag-anomaly`: Mark location as potential leak
- `get-anomaly-score`: Query leak probability
- `update-threshold`: Adjust detection sensitivity

### Repair Bounties
- `create-bounty`: Generate repair task for leak
- `claim-bounty`: Contractor claims repair job
- `submit-repair`: Submit repair completion proof
- `validate-repair`: Verify post-repair sensor data
- `release-payment`: Automated payout on validation

## Roadmap

- [x] Core contract development
- [ ] Oracle integration
- [ ] Frontend dashboard
- [ ] Mobile app for field contractors
- [ ] AI-powered leak prediction
- [ ] Cross-chain bridge for multi-blockchain support

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure `clarinet check` passes
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Contact

For questions or support:
- GitHub Issues: [Canal-Leakage-Detection/issues](https://github.com/fftfewere4445-del/Canal-Leakage-Detection/issues)
- Project Lead: fftfewere4445-del

## Acknowledgments

- Stacks Foundation for blockchain infrastructure
- SAR satellite data providers
- IoT sensor manufacturers
- Open-source Clarity community
