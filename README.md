A decentralized bill payment scheduler built on Stacks blockchain using Clarity smart contracts. This system allows users to automate recurring payments without relying on centralized intermediaries or third-party payment processors.

## Overview

The Bill Payment Scheduler enables users to set up automated, recurring payments directly on the blockchain. Users can schedule bills with customizable frequencies (weekly, monthly, quarterly, yearly), manage multiple payment schedules simultaneously, and maintain complete control over their funds without surrendering custody to external services.

## Key Features

### Payment Scheduling
- Schedule recurring bill payments with specific amounts and intervals
- Support for multiple frequency options (weekly, monthly, quarterly, yearly)
- Set start dates and end dates for payment schedules
- Automatic payment execution based on blockchain time

### Payment Management
- Create unlimited payment schedules per user
- Pause and resume payment schedules as needed
- Cancel payment schedules before completion
- Update payment details including amounts and frequencies

### Fund Management
- Deposit funds into payment schedule balances
- Withdraw unused funds from payment schedules
- Track remaining balance for each schedule
- Automatic balance deduction on payment execution

### Payee Management
- Add trusted payees with wallet addresses
- Remove payees when no longer needed
- Verify payee status before processing payments
- Maintain payee registry per user

### Payment Tracking
- View total payments made per schedule
- Check last payment timestamp
- Monitor upcoming payment dates
- Track payment history and execution status

## How It Works

1. **Setup**: Users deposit STX tokens into the contract and register payees
2. **Schedule**: Create payment schedules specifying amount, frequency, and recipient
3. **Automation**: The contract automatically executes payments based on schedule intervals
4. **Control**: Users retain full control to pause, resume, or cancel schedules at any time
5. **Transparency**: All payment history and balances are viewable on-chain

## Contract Functions

### Initialization Functions
- `deposit-funds`: Add STX to a payment schedule balance
- `add-payee`: Register a trusted payment recipient
- `remove-payee`: Unregister a payment recipient

### Scheduling Functions
- `create-payment-schedule`: Set up a new recurring payment
- `pause-payment-schedule`: Temporarily halt payment execution
- `resume-payment-schedule`: Reactivate a paused schedule
- `cancel-payment-schedule`: Permanently stop a schedule and withdraw remaining funds

### Execution Functions
- `execute-payment`: Manually trigger a scheduled payment (if due)
- `process-payment`: Internal function that handles payment logic

### Query Functions
- `get-payment-schedule`: Retrieve details of a specific schedule
- `get-payee`: Check if an address is a registered payee
- `get-schedule-balance`: View remaining balance for a schedule
- `get-next-payment-date`: Calculate when the next payment is due

## Use Cases

- **Rent Payments**: Automate monthly rent without manual transfers
- **Subscription Services**: Pay for recurring services directly on-chain
- **Loan Repayments**: Schedule regular loan installments
- **Utility Bills**: Automate electricity, water, or internet payments
- **Salary Distribution**: Employers can schedule recurring employee payments
- **Allowances**: Parents can automate weekly or monthly allowances

## Security Features

- User-controlled fund deposits and withdrawals
- Payee verification before payment execution
- Schedule ownership validation for all operations
- Balance checks before payment processing
- Pause mechanism for emergency situations
- Immutable payment history on blockchain

## Technical Specifications

- **Language**: Clarity
- **Blockchain**: Stacks
- **Token**: STX
- **Time Tracking**: Block height-based scheduling
- **Storage**: Map-based data structures for schedules and payees

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet with STX tokens
- Basic understanding of Clarity smart contracts

### Installation
```bash
clarinet new bill-payment-scheduler
cd bill-payment-scheduler
clarinet contract new payment-scheduler
clarinet check
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Project Structure

```
bill-payment-scheduler/
├── contracts/
│   └── payment-scheduler.clar
├── tests/
│   └── payment-scheduler_test.ts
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

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting.

## License

MIT License

## Disclaimer

This smart contract is provided as-is. Users should conduct their own security audits before deploying to mainnet with real funds.
