## Overview

MortFi is a decentralized peer-to-peer real estate financing platform built on Stacks blockchain. The protocol enables property owners to tokenize their mortgage obligations and connect directly with individual lenders, eliminating traditional banking intermediaries while maintaining security and transparency.

## Core Functionality

### For Borrowers (Property Owners)
- Create mortgage requests with property details, loan amount, interest rate, and duration
- Receive funding from multiple lenders in a distributed manner
- Make monthly installment payments tracked on-chain
- Complete mortgage obligations and regain full property control

### For Lenders (Investors)
- Browse available mortgage opportunities with full transparency
- Fund partial or complete mortgage amounts
- Earn interest on invested capital through monthly repayments
- Withdraw capital plus accrued interest upon mortgage completion
- Automatic pro-rata distribution of borrower payments

### Key Features
- **Collateralized Lending**: Every mortgage is backed by real property with documented valuation
- **Fractional Funding**: Multiple lenders can contribute to a single mortgage, democratizing real estate investment
- **Automated Payments**: Smart contract handles payment distribution and interest calculation
- **Default Protection**: Built-in mechanisms for handling missed payments and liquidation scenarios
- **Transparent Terms**: All mortgage terms, payment history, and status visible on-chain

## Technical Architecture

### Data Structures
- **Mortgages**: Complete mortgage details including property info, terms, funding status, and repayment tracking
- **Lender Positions**: Individual lender contributions and earned returns per mortgage
- **Payment History**: Comprehensive record of all installment payments
- **Property Registry**: On-chain property details and ownership verification

### Financial Mechanics
- Interest calculated on reducing balance
- Monthly installment = Principal + Interest component
- Pro-rata distribution to all lenders based on contribution percentage
- Penalty mechanism for late payments
- Liquidation threshold for defaulted mortgages

## Smart Contract Functions

### Borrower Operations
- `create-mortgage-request`: Initiate new mortgage with property and loan details
- `make-payment`: Submit monthly installment payment
- `close-mortgage-early`: Pay remaining balance and close mortgage ahead of schedule

### Lender Operations
- `fund-mortgage`: Contribute capital to active mortgage request
- `withdraw-returns`: Claim principal + interest after mortgage completion
- `claim-collateral`: Initiate liquidation process on defaulted mortgage

### View Functions
- `get-mortgage-details`: Retrieve complete mortgage information
- `get-lender-position`: Check individual lender's investment and returns
- `get-payment-history`: View all payment records for a mortgage
- `calculate-monthly-payment`: Compute required installment amount
- `get-total-funded`: Check total capital committed to a mortgage

## Security Considerations

- Only mortgage creator can make payments
- Lenders can only withdraw after mortgage completion
- Immutable mortgage terms once funding begins
- Time-locked payment schedules
- Multi-signature property verification (future enhancement)

## Usage Flow

1. **Mortgage Creation**: Property owner creates request with loan details (amount, rate, term, property valuation)
2. **Funding Phase**: Lenders review and fund mortgage until target amount reached
3. **Repayment Phase**: Borrower makes monthly payments distributed to lenders
4. **Completion**: After final payment, lenders withdraw returns and borrower regains clear title
5. **Default Handling**: If payments missed beyond threshold, lenders can initiate collateral claim

## Contract Configuration

- Minimum mortgage amount: 10,000 STX
- Maximum loan-to-value ratio: 80%
- Interest rate range: 3% - 15% annually
- Mortgage duration: 12 - 360 months
- Late payment grace period: 30 days
- Default threshold: 3 missed payments

## Development

Built with Clarinet development environment for Clarity smart contracts on Stacks blockchain.

### Prerequisites
- Clarinet CLI installed
- Node.js for testing framework

### Commands
```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to devnet
clarinet integrate
```

## License

MIT License - Open source real estate financing infrastructure
