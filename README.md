# 🌾 Decentralized Data Marketplace for Agronomy Models

> **Empowering farmers to monetize agricultural data while advancing machine learning in agriculture** 🚀

## 📋 Overview

This smart contract creates a decentralized marketplace where farmers can list and sell labeled agricultural data to ML researchers and agronomy modelers. The platform handles licensing, payments, and data access through blockchain technology.

## ✨ Features

- 🧑‍🌾 **Data Listing**: Farmers can list labeled agricultural datasets with pricing and licensing terms
- 💰 **Micro-payments**: Instant payments to farmers when data is purchased
- 🔒 **Access Control**: Automatic license management and data access verification
- 📊 **Batch Operations**: Purchase multiple datasets in a single transaction
- 💸 **Earnings Management**: Farmers can withdraw accumulated earnings
- 🛡️ **Platform Fees**: Configurable platform fee structure (default 2.5%)

## 🚀 Quick Start

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- STX tokens for transactions

### Installation

```bash
git clone <repository-url>
cd Decentralized-Data-Marketplace-for-Agronomy-Models
clarinet check
```

## 📖 Usage Guide

### 👩‍🌾 For Farmers (Data Providers)

#### 1. List Your Data
```clarity
(contract-call? .marketplace list-data 
  "Corn Yield Dataset 2024"
  "Labeled corn yield data with weather conditions from 500 farms"
  u1000000  ;; 1 STX in microSTX
  "Single-use license for ML training"
  "sha256-hash-of-your-dataset")
```

#### 2. Withdraw Earnings
```clarity
(contract-call? .marketplace withdraw-earnings)
```

#### 3. Deactivate Listing
```clarity
(contract-call? .marketplace deactivate-listing u1)
```

### 🤖 For Modelers (Data Buyers)

#### 1. Purchase Data
```clarity
(contract-call? .marketplace purchase-data u1)
```

#### 2. Batch Purchase
```clarity
(contract-call? .marketplace batch-purchase (list u1 u2 u3))
```

#### 3. Check Access
```clarity
(contract-call? .marketplace has-access u1 'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)
```

## 🔍 Read-Only Functions

| Function | Description | Usage |
|----------|-------------|-------|
| `get-listing` | Get listing details | `(contract-call? .marketplace get-listing u1)` |
| `get-purchase` | Check purchase status | `(contract-call? .marketplace get-purchase u1 'SP...)` |
| `get-farmer-earnings` | View farmer earnings | `(contract-call? .marketplace get-farmer-earnings 'SP...)` |
| `has-access` | Check data access rights | `(contract-call? .marketplace has-access u1 'SP...)` |
| `get-platform-fee` | Current platform fee | `(contract-call? .marketplace get-platform-fee)` |

## 💡 Example Workflow

1. **🌱 Farmer Alice** lists corn yield data for 1 STX
2. **🔬 Researcher Bob** discovers the dataset and purchases it
3. **⚡ Smart contract** automatically:
   - Transfers 0.975 STX to Alice's earnings (97.5%)
   - Keeps 0.025 STX as platform fee (2.5%)
   - Grants Bob permanent access to the data
4. **💰 Alice** withdraws her earnings anytime

## 🛠️ Testing

```bash
clarinet test
```

## 📊 Contract Economics

- **Platform Fee**: 2.5% (250 basis points) - adjustable by contract owner
- **Payment**: Instant micro-payments upon purchase
- **Licensing**: Permanent access once purchased
- **Data Integrity**: SHA256 hash verification

## 🔐 Security Features

- Owner-only administrative functions
- Purchase verification prevents double-spending
- Access control for data viewing
- Emergency withdrawal for contract owner
- Input validation for all parameters

## 🌟 Benefits

### For Farmers 👨‍🌾
- **New Revenue Stream**: Monetize existing farm data
- **Instant Payments**: Receive payments immediately upon sale
- **Control**: Maintain ownership and set pricing

### For Researchers 🔬
- **Quality Data**: Access verified, labeled agricultural datasets
- **Instant Access**: Purchase and access data immediately
- **Batch Operations**: Efficiently acquire multiple datasets

### For Agriculture 🌍
- **Better Models**: More data leads to improved agricultural AI
- **Innovation**: Accelerates development of farming technologies
- **Sustainability**: Data-driven insights for sustainable farming

## 📞 Support

For questions or issues, please open a GitHub issue or contact the development team.

---

*Built with ❤️ for sustainable agriculture and data-driven farming* 🌾✨
