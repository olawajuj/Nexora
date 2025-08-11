# Nexora Protocol

**Bitcoin-Backed Cosmic Energy Synthetic Assets**

Nexora is a Stacks smart contract protocol that enables users to harvest synthetic cosmic energy assets backed by Bitcoin. The protocol allows users to create collateralized positions by locking STX tokens to mint cosmic tokens tied to various energy spectrums.

## Overview

StarForge operates as a synthetic asset protocol where users can:
- **Harvest** cosmic tokens by depositing STX as collateral
- **Amplify** existing positions by adding more collateral
- **Discharge** cosmic tokens to reclaim underlying STX collateral
- **Track** multiple energy spectrum positions

The protocol uses a frequency-based pricing mechanism with over-collateralization requirements to ensure system stability.

## Core Concepts

### Energy Nexuses
Each user position is called an "energy nexus" - a collateralized debt position containing:
- **Energy Core**: The STX collateral deposited
- **Cosmic Tokens**: The synthetic assets minted
- **Nexus Birth**: Block height when position was created
- **Last Resonance**: Block height of last position activity

### Cosmic Spectrums
Different types of synthetic assets, each with:
- **Spectrum ID**: Unique identifier (e.g., "SOLAR", "QUANTUM")
- **Wavelength**: Spectrum characteristic
- **Frequency**: Current price feed (updated by authorized observers)

### Resonance System
The protocol charges fees called "resonances":
- **Harvesting Resonance**: Fee when minting tokens (default 0.9%)
- **Discharge Resonance**: Fee when burning tokens (default 0.6%)
- **Instability Penalty**: Higher fee for undercollateralized positions (default 8%)

## Key Features

### Over-Collateralization
- Minimum 200% collateralization ratio required
- Prevents liquidation risk through conservative ratios
- Energy value calculated at 1 STX = 100,000,000 units

### Frequency Calibration
- Authorized observers update spectrum frequencies (prices)
- Frequencies must be updated within 100 blocks (~16.7 hours)
- Prevents stale price exploitation

### Charging Cycles
- Discharge operations require waiting period (default 20 blocks)
- Prevents rapid cycling and MEV extraction
- Configurable by protocol guardians

### Role-Based Access Control
- **Cosmic Architect**: Protocol deployer with full admin rights
- **Guardians**: Can modify protocol parameters
- **Observers**: Can update frequency calibrations

## Usage Guide

### 1. Harvesting Cosmic Tokens

```clarity
(harvest-cosmic-tokens "SOLAR" u100000000 u25000000)
```

Creates a new energy nexus by:
- Depositing 1 STX as collateral
- Minting 0.25 SOLAR tokens
- Paying harvesting resonance fee
- Requires minimum 200% collateralization

### 2. Amplifying Positions

```clarity
(amplify-nexus "SOLAR" u50000000)
```

Adds more collateral to existing nexus:
- Increases energy core by 0.5 STX
- Improves collateralization ratio
- No additional cosmic tokens minted

### 3. Discharging Tokens

```clarity
(discharge-cosmic-tokens "SOLAR" u12500000)
```

Burns cosmic tokens to reclaim collateral:
- Burns 0.125 SOLAR tokens
- Returns proportional STX collateral
- Pays discharge resonance fee
- Requires waiting period since last activity

### 4. Checking Position Health

```clarity
(check-resonance-ratio 'SP123... "SOLAR")
```

Returns current collateralization ratio:
- Values above 200 are healthy
- Values below 200 would prevent new harvesting
- Use to monitor position safety

## Protocol Parameters

### Limits
- **Minimum Harvest**: 0.25 STX worth of tokens
- **Maximum Harvest**: 500,000 STX worth of tokens
- **Minimum Collateral Ratio**: 200%

### Timing
- **Frequency Calibration Window**: 100 blocks
- **Discharge Charging Cycle**: 20 blocks (configurable)

### Fees (in basis points, 100 = 1%)
- **Harvesting Resonance**: 90 (0.9%)
- **Discharge Resonance**: 60 (0.6%)
- **Instability Penalty**: 800 (8.0%)

## Administrative Functions

### Guardian Operations
```clarity
;; Pause protocol in emergencies
(set-starforge-state true)

;; Adjust protocol fees
(modulate-cosmic-resonances u100 u80 u900)

;; Update timing parameters
(adjust-charging-cycles u30)
```

### Observer Operations
```clarity
;; Update spectrum pricing
(calibrate-frequency "SOLAR" u95000000)
```

### Architect Operations
```clarity
;; Add new spectrum type
(attune-spectrum "LUNAR" u75000000)

;; Manage role assignments
(ascend-guardian 'SP456...)
(commission-observer 'SP789...)

;; Withdraw protocol reserves
(harvest-cosmic-reserves 'SP123...)
```

## Safety Mechanisms

### Over-Collateralization
- Minimum 200% ratio prevents liquidation risk
- Users maintain control of their positions
- No external liquidation mechanisms needed

### Frequency Freshness
- Stale prices rejected after calibration window
- Prevents manipulation with outdated data
- Requires active observer maintenance

### Emergency Controls
- Guardians can pause the protocol
- Architect maintains ultimate control
- Role-based permissions limit damage

### Charging Cycles
- Prevents rapid position cycling
- Reduces MEV opportunities
- Allows for price stabilization

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 300 | `err-architect-only` | Function restricted to cosmic architect |
| 301 | `err-insufficient-energy` | Insufficient STX balance or collateral |
| 302 | `err-minimum-harvest` | Below minimum harvest amount |
| 303 | `err-maximum-harvest` | Above maximum harvest amount |
| 304 | `err-invalid-spectrum` | Spectrum not supported or inactive |
| 305 | `err-unstable-resonance` | Collateralization ratio too low |
| 306 | `err-nexus-not-found` | User has no position in spectrum |
| 307 | `err-unauthorized-conduit` | Caller lacks required permissions |
| 308 | `err-outdated-frequency` | Price feed too stale |
| 309 | `err-flux-transfer-failed` | STX transfer failed |
| 310 | `err-nexus-still-charged` | Position still in charging cycle |
| 311 | `err-invalid-resonance-fee` | Fee outside acceptable range |
| 312 | `err-constellation-only` | Function restricted to guardians |
| 313 | `err-observer-only` | Function restricted to observers |
| 314 | `err-starforge-dormant` | Protocol is paused |
| 315 | `err-charging-cycle` | Operation still in cooldown |

## Read-Only Functions

### Position Information
- `get-nexus(harvester, spectrum-id)`: Get raw nexus data
- `get-nexus-info(harvester, spectrum-id)`: Get formatted nexus info
- `check-resonance-ratio(harvester, spectrum-id)`: Calculate collateral ratio

### Spectrum Information
- `get-spectrum-info(spectrum-id)`: Get spectrum configuration
- `get-spectrum-stats(spectrum-id)`: Get total energy and tokens
- `get-current-frequency(spectrum-id)`: Get current price feed

### Protocol Information
- `get-cosmic-reserves()`: Get total protocol reserves
- `get-resonance-rates()`: Get current fee rates
- `get-starforge-settings()`: Get protocol configuration

## Integration Examples

### Frontend Integration
```javascript
// Check if user can harvest
const ratio = await checkResonanceRatio(userAddress, "SOLAR");
if (ratio >= 200) {
  // Allow harvesting
  await harvestCosmicTokens("SOLAR", collateralAmount, tokenAmount);
}

// Monitor position health
const nexus = await getNexusInfo(userAddress, "SOLAR");
const currentRatio = await checkResonanceRatio(userAddress, "SOLAR");
```

### Price Oracle Integration
```javascript
// Observer updates frequency
const newFrequency = await getLatestPrice("SOLAR");
await calibrateFrequency("SOLAR", newFrequency);
```

## Security Considerations

1. **Oracle Dependency**: Protocol relies on authorized observers for price feeds
2. **Centralization Risk**: Cosmic architect has significant control
3. **Frequency Manipulation**: Observers could manipulate prices within calibration windows
4. **Emergency Pause**: Guardians can halt all operations
5. **Parameter Changes**: Guardians can modify fees and timing parameters

## Development and Testing

### Local Development
1. Deploy contract to local Stacks testnet
2. Initialize supported spectrums with `attune-spectrum`
3. Set up authorized observers with `commission-observer`
4. Test basic harvest/discharge flows

### Parameter Tuning
- Monitor collateralization ratios across positions
- Adjust resonance fees based on protocol revenue needs
- Update charging cycles based on user behavior
- Calibrate frequency windows for price stability