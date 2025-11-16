# 💼 Smart Invoice Financing Platform

A decentralized invoice financing platform built on Stacks blockchain that enables SMEs to tokenize unpaid invoices and raise liquidity from investors.

## 🎯 Overview

This smart contract platform allows small and medium enterprises (SMEs) to convert their unpaid invoices into liquid assets by tokenizing them and offering them to investors. Investors can fund these invoices and earn returns when the invoices are repaid.

## ✨ Key Features

- 📄 **Invoice Tokenization** - SMEs can create and tokenize unpaid invoices with custom terms
- 💰 **Flexible Funding** - Investors can fund invoices partially or fully
- 🔄 **Automated Repayment** - Built-in repayment enforcement and distribution
- 📊 **Portfolio Tracking** - Track investor portfolios and issuer statistics
- ⚠️ **Default Management** - Automatic default detection for overdue invoices
- 💵 **Interest Calculation** - Configurable interest rates for investor returns

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
git clone <repository-url>
cd Smart-Invoice-Financing-Platform
clarinet check
```

## 📖 Usage

### For SMEs (Invoice Issuers)

#### 1️⃣ Create an Invoice

```clarity
(contract-call? .Smart-Invoice-Financing-Platform create-invoice
  'ST1DEBTOR123...         ;; debtor principal
  u100000                   ;; invoice amount in micro-STX
  u52560                    ;; due block (approximately 1 year from now)
  u500                      ;; interest rate (5% = 500 basis points)
)
```

**Parameters:**
- `debtor` - Principal who owes the payment
- `amount` - Invoice amount in micro-STX
- `due-block` - Block height when payment is due
- `interest-rate` - Interest rate in basis points (max 50% = 5000)

#### 2️⃣ Repay an Invoice

```clarity
(contract-call? .Smart-Invoice-Financing-Platform repay-invoice
  u1                        ;; invoice ID
)
```

### For Investors

#### 1️⃣ Fund an Invoice

```clarity
(contract-call? .Smart-Invoice-Financing-Platform fund-invoice
  u1                        ;; invoice ID
  u50000                    ;; investment amount in micro-STX
)
```

#### 2️⃣ Claim Returns

```clarity
(contract-call? .Smart-Invoice-Financing-Platform claim-return
  u1                        ;; invoice ID
)
```

### Read-Only Functions

#### Get Invoice Details

```clarity
(contract-call? .Smart-Invoice-Financing-Platform get-invoice u1)
```

#### Get Investor Position

```clarity
(contract-call? .Smart-Invoice-Financing-Platform get-investor-position u1 'ST1INVESTOR...)
```

#### Get Investor Portfolio

```clarity
(contract-call? .Smart-Invoice-Financing-Platform get-investor-portfolio 'ST1INVESTOR...)
```

#### Get Issuer Statistics

```clarity
(contract-call? .Smart-Invoice-Financing-Platform get-issuer-stats 'ST1ISSUER...)
```

#### Calculate Return Amount

```clarity
(contract-call? .Smart-Invoice-Financing-Platform calculate-return-amount u1)
```

#### Check if Invoice is Overdue

```clarity
(contract-call? .Smart-Invoice-Financing-Platform is-invoice-overdue u1)
```

## 📊 Data Structures

### Invoice Status

- `0` - Pending (awaiting funding)
- `1` - Funded (fully funded, awaiting repayment)
- `2` - Repaid (completed successfully)
- `3` - Defaulted (overdue and marked as default)

### Invoice Structure

```clarity
{
  issuer: principal,
  debtor: principal,
  amount: uint,
  funded-amount: uint,
  due-block: uint,
  created-block: uint,
  status: uint,
  interest-rate: uint
}
```

## 🔐 Security Features

- ✅ Authorization checks for repayment and claims
- ✅ Amount validation to prevent invalid transactions
- ✅ Status validation to ensure proper state transitions
- ✅ Double-claim prevention
- ✅ Overdue detection for default management

## ⚙️ Configuration

### Platform Fee

The contract owner can update the platform fee percentage:

```clarity
(contract-call? .Smart-Invoice-Financing-Platform update-platform-fee u250)
```

Maximum fee: 10% (1000 basis points)

## 🔢 Error Codes

| Code | Description |
|------|-------------|
| `u100` | Owner only |
| `u101` | Not found |
| `u102` | Already exists |
| `u103` | Unauthorized |
| `u104` | Invalid amount |
| `u105` | Already funded |
| `u106` | Not funded |
| `u107` | Already repaid |
| `u108` | Not due |
| `u109` | Insufficient funds |
| `u110` | Invalid status |
| `u111` | Past due |

## 🧪 Testing

Run the test suite:

```bash
clarinet test
```

## 📝 Example Workflow

1. **SME creates invoice** → Invoice #1 created for 100,000 STX, 5% interest, due in 1 year
2. **Investor A funds 60%** → Invests 60,000 STX
3. **Investor B funds 40%** → Invests 40,000 STX (invoice now fully funded)
4. **Debtor repays** → Marks invoice as repaid
5. **Investors claim** → Investor A receives 63,000 STX, Investor B receives 42,000 STX (105,000 STX total with interest)

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## 📄 License

This project is open source and available under the MIT License.

## 🔗 Links

- [Stacks Documentation](https://docs.stacks.co)
- [Clarity Language](https://docs.stacks.co/docs/clarity)
- [Clarinet](https://github.com/hirosystems/clarinet)

---

Built with ❤️ on Stacks Blockchain
