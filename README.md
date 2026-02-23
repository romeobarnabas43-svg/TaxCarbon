
TaxCarbon is a transparent, automated blockchain-based carbon taxation and offset payment system built on the Stacks blockchain using Clarity smart contracts. The system enables organizations and individuals to pay carbon taxes, purchase carbon credits, and track their carbon footprint in a decentralized, immutable manner.

## Features

- **Carbon Tax Collection**: Automated collection of carbon taxes based on emissions reported
- **Carbon Credit Marketplace**: Buy and sell carbon credits transparently
- **Offset Payment Tracking**: Complete audit trail of all carbon offset payments
- **Multi-Tier Tax Rates**: Progressive taxation based on emission levels
- **Credit Retirement**: Permanently retire carbon credits to offset emissions
- **Admin Controls**: Authorized management of tax rates and credit pricing
- **Transparent Reporting**: Public visibility of all carbon transactions

## Smart Contract Functions

### Public Functions

- `register-entity`: Register as a carbon tax payer
- `report-emissions`: Report carbon emissions for a period
- `pay-carbon-tax`: Pay taxes on reported emissions
- `purchase-credits`: Buy carbon credits from the marketplace
- `retire-credits`: Permanently retire credits to offset emissions
- `sell-credits`: List carbon credits for sale

### Read-Only Functions

- `get-entity-info`: Retrieve entity registration details
- `get-emissions-report`: View emissions reports
- `get-tax-rate`: Check current tax rate for emission tier
- `get-credit-balance`: View carbon credit holdings
- `calculate-tax-due`: Calculate tax owed on emissions
- `get-total-stats`: View system-wide statistics

### Admin Functions

- `set-tax-rate`: Update carbon tax rates
- `set-credit-price`: Adjust carbon credit pricing
- `update-admin`: Transfer admin privileges

## Installation

```bash
# Clone the repository
git clone <repository-url>
cd TaxCarbon

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

## Usage

### Register as an Entity

```clarity
(contract-call? .carbon-tax register-entity "Company Name" "Manufacturing")
```

### Report Emissions

```clarity
(contract-call? .carbon-tax report-emissions u1000 u1704067200 u1706745599)
```

### Pay Carbon Tax

```clarity
(contract-call? .carbon-tax pay-carbon-tax u1)
```

### Purchase Carbon Credits

```clarity
(contract-call? .carbon-tax purchase-credits u50)
```

### Retire Credits for Offset

```clarity
(contract-call? .carbon-tax retire-credits u50 u1)
```

## Project Structure

```
TaxCarbon/
├── contracts/
│   └── carbon-tax.clar       # Main carbon taxation contract
├── tests/
│   └── carbon-tax_test.ts    # Contract test suite
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Tax Rate Tiers

- Tier 1 (0-1,000 tons): 10 STX per ton
- Tier 2 (1,001-5,000 tons): 15 STX per ton
- Tier 3 (5,001-10,000 tons): 25 STX per ton
- Tier 4 (10,001+ tons): 40 STX per ton

## Carbon Credit System

- Credits are denominated in tons of CO2 equivalent
- Each credit represents 1 ton of carbon offset
- Credits can be purchased, sold, or retired
- Retired credits are permanently removed from circulation

## Security Features

- Owner-only administrative functions
- Input validation on all parameters
- Arithmetic overflow protection
- State consistency checks
- Immutable audit trail

## Development

```bash
# Check contract syntax
clarinet check

# Run contract tests
npm test

# Open Clarinet console
clarinet console
```

## License

MIT

## Contributing

Contributions are welcome! Please submit pull requests or open issues for bugs and feature requests.
