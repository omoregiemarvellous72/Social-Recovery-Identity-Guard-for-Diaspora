# 🛡️ Social Recovery Identity Guard for Diaspora

A decentralized identity recovery system built on Stacks blockchain, designed specifically for diaspora communities to recover lost keys through trusted social networks.

## ✨ Features

🔐 **Social Key Recovery** - Recover lost private keys through trusted guardians  
👥 **Trusted Guardian Network** - Add family and friends as recovery guardians  
⏰ **Time-Based Recovery** - Built-in recovery windows for security  
🌍 **Diaspora-Focused** - Designed for distributed global communities  
🔒 **On-Chain Security** - Deterministic rules enforced by smart contract  

## 🚀 Quick Start

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
# Clone the repository
git clone <repo-url>
cd Social-Recovery-Identity-Guard-for-Diaspora

# Install dependencies
npm install

# Run tests
clarinet test
```

## 📖 Usage

### Creating an Identity

```clarity
;; Create identity with recovery address and guardian threshold
(contract-call? .Social-Recovery-Identity-Guard-for-Diaspora 
  create-identity 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 
  u3)
```

### Adding Guardians

```clarity
;; Add trusted guardians (minimum 3, maximum 10)
(contract-call? .Social-Recovery-Identity-Guard-for-Diaspora 
  add-guardian 
  'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KX975CN57N3)
```

### Initiating Recovery

```clarity
;; Guardian initiates recovery for lost identity
(contract-call? .Social-Recovery-Identity-Guard-for-Diaspora 
  initiate-recovery 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 
  'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE)
```

### Approving Recovery

```clarity
;; Other guardians approve the recovery request
(contract-call? .Social-Recovery-Identity-Guard-for-Diaspora 
  approve-recovery 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Executing Recovery

```clarity
;; Execute recovery when threshold is met
(contract-call? .Social-Recovery-Identity-Guard-for-Diaspora 
  execute-recovery 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## 🏗️ Contract Architecture

### Core Components

- **Identity Management** - Register and manage digital identities
- **Guardian System** - Add/remove trusted recovery contacts
- **Recovery Process** - Multi-signature recovery mechanism
- **Time Controls** - 144-block recovery window for security

### Key Functions

| Function | Purpose |
|----------|---------|
| `create-identity` | Register new identity with recovery settings |
| `add-guardian` | Add trusted contact as recovery guardian |
| `initiate-recovery` | Start recovery process for lost identity |
| `approve-recovery` | Guardian approves pending recovery |
| `execute-recovery` | Complete recovery when threshold met |

### Security Features

🔹 **Minimum 3 Guardians** - Prevents single point of failure  
🔹 **Maximum 10 Guardians** - Maintains manageable network size  
🔹 **144-Block Recovery Window** - Time-limited recovery process  
🔹 **Threshold Approvals** - Configurable guardian approval requirements  
🔹 **Owner Controls** - Identity owner can cancel recovery attempts  

## 🧪 Testing

```bash
# Run all tests
clarinet test

# Check contract syntax
clarinet check

# Deploy locally
clarinet integrate
```

## 🌐 For Diaspora Communities

This system is specifically designed for:

- **Families Abroad** 👨‍👩‍👧‍👦 - Parents and children across continents
- **Community Networks** 🏘️ - Trusted friends in different countries  
- **Cultural Groups** 🎭 - Members of diaspora organizations
- **Professional Networks** 💼 - Colleagues working internationally

## 🔧 Configuration

### Guardian Limits
- **Minimum**: 3 guardians required
- **Maximum**: 10 guardians allowed
- **Threshold**: Configurable approval requirement

### Recovery Window
- **Duration**: 144 Stacks blocks (~24 hours)
- **Expiry**: Recovery expires if not executed in time

## 📚 Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | `err-owner-only` | Action restricted to contract owner |
| u101 | `err-not-found` | Identity or resource not found |
| u102 | `err-unauthorized` | Insufficient permissions |
| u103 | `err-already-exists` | Resource already exists |
| u104 | `err-invalid-guardian` | Invalid guardian address |
| u105 | `err-recovery-not-active` | No active recovery process |
| u106 | `err-recovery-active` | Recovery already in progress |
| u107 | `err-insufficient-approvals` | Not enough guardian approvals |
| u108 | `err-recovery-expired` | Recovery window has expired |
| u109 | `err-invalid-threshold` | Invalid guardian threshold |

## 🤝 Contributing

1. Fork the repository
2. Create feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open Pull Request

## 📄 License

This project is licensed under MIT License - see LICENSE file for details.

## 🌟 Support

Built for diaspora communities worldwide. For support or questions, please open an issue or reach out to the community.

---

*Empowering diaspora communities with decentralized identity recovery* 🌍✨
