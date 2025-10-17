
## Overview

Carbonix is a blockchain-based platform built on Stacks that enables the tokenization and trading of verified carbon credits. The platform creates a transparent, decentralized marketplace where carbon offset projects can be registered, verified, and their credits tokenized for trading.

## Features

### 🌱 Carbon Credit Tokenization
- Mint carbon credit tokens (CCT) representing verified carbon offsets
- Each token represents 1 metric ton of CO2 equivalent removed or avoided
- Immutable record of carbon credit ownership and transfers

### 🏭 Project Registry
- Register carbon offset projects with detailed metadata
- Track project verification status and methodologies
- Monitor project performance and credit generation capacity

### 💱 Trading & Transfer
- Transfer carbon credits between addresses
- Burn credits to claim carbon offset benefits
- Track total supply and burned credits for transparency

### 🔒 Verification & Security
- Admin-controlled project registration and verification
- Secure minting process with project validation
- Immutable audit trail of all transactions

## Smart Contracts

### 1. Carbon Credits Contract (`carbon-credits.clar`)
The main contract managing carbon credit tokens with the following capabilities:
- **Minting**: Create new carbon credit tokens from verified projects
- **Burning**: Retire carbon credits to claim offset benefits  
- **Transfers**: Enable trading between addresses
- **Balance Tracking**: Monitor token balances and supply

### 2. Carbon Registry Contract (`carbon-registry.clar`)
Project management contract with these features:
- **Project Registration**: Add new carbon offset projects
- **Verification Management**: Control project approval status
- **Metadata Storage**: Store project details and methodologies
- **Credit Allocation**: Track remaining credits per project

## Technical Details

### Token Standard
- **Symbol**: CCT (Carbon Credit Token)
- **Decimals**: 0 (whole tokens only, representing metric tons)
- **Supply**: Dynamic based on verified project capacity

### Data Structures
- **Projects**: ID, name, location, methodology, verification status, total credits
- **Balances**: Address-based token ownership tracking
- **Burned Credits**: Permanent record of retired carbon credits

### Access Control
- **Admin Functions**: Project registration, verification, and minting
- **User Functions**: Token transfers, burning, and balance queries
- **Read-Only**: Public access to project data and token information

## Usage Examples

### Register a Carbon Project
```clarity
(contract-call? .carbon-registry register-project 
  "Amazon Reforestation Project" 
  "Brazil" 
  "Afforestation/Reforestation" 
  u100000)
```

### Mint Carbon Credits
```clarity
(contract-call? .carbon-credits mint-credits 
  'SP1ABC...XYZ 
  u1000 
  u1)
```

### Transfer Credits
```clarity
(contract-call? .carbon-credits transfer 
  u500 
  tx-sender 
  'SP2DEF...ABC)
```

### Burn Credits (Claim Offset)
```clarity
(contract-call? .carbon-credits burn-credits u250)
```

## Project Structure

```
carbonix/
├── contracts/
│   ├── carbon-credits.clar      # Main carbon credit token contract
│   └── carbon-registry.clar     # Project registry and verification
├── tests/
│   ├── carbon-credits_test.ts   # Unit tests for credit contract
│   └── carbon-registry_test.ts  # Unit tests for registry contract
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
- Node.js for running tests

### Installation
1. Clone the repository
2. Navigate to the project directory
3. Run `clarinet check` to validate contracts
4. Run `clarinet test` to execute test suite

### Development
1. Use `clarinet console` for interactive testing
2. Deploy to devnet with `clarinet deploy --devnet`
3. Test contract interactions in the console

## Environmental Impact

### Carbon Credit Verification
- Projects must meet international standards (VCS, Gold Standard, CDM)
- Regular monitoring and verification required
- Third-party audits for large-scale projects

### Transparency & Accountability
- All transactions permanently recorded on blockchain
- Public access to project data and verification status
- Real-time tracking of credit generation and retirement

### Market Efficiency
- Reduced transaction costs through blockchain automation
- Global accessibility for buyers and sellers
- Instant settlement of credit transfers

## Future Enhancements

- **Multi-token Support**: Different credit types (forestry, renewable energy, etc.)
- **Automated Verification**: Integration with IoT sensors for real-time monitoring
- **Carbon Marketplace**: Built-in trading platform with price discovery
- **Fractional Credits**: Support for smaller offset purchases
- **Cross-chain Compatibility**: Bridge to other blockchain networks

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Disclaimer

This smart contract platform is for demonstration purposes. Users should conduct thorough due diligence on carbon offset projects before purchasing credits. The platform does not guarantee the environmental effectiveness of registered projects.