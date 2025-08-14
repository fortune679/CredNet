# CredNet: Decentralized Trust Infrastructure Protocol

**A comprehensive blockchain-based reputation system with economic incentives and temporal decay mechanisms.**

## Overview

CredNet establishes a decentralized trust network where participants stake economic bonds to maintain credibility scores. The protocol implements sophisticated weighted attestation mechanisms, temporal decay functions, and governance structures to create a self-sustaining reputation ecosystem.

## Architecture

### Core Components

**Trust Registry**: Central repository tracking node credibility scores, bond balances, and activity cycles

**Attestation Ledger**: Immutable record of all trust evaluations with weighted scoring algorithms

**Economic Bonding**: Participants must stake STX tokens as collateral, creating skin-in-the-game dynamics

**Temporal Decay**: Trust scores naturally diminish over time without continued attestations, ensuring active participation

### Key Features

- **Economic Security**: Minimum bond requirements prevent sybil attacks
- **Weighted Attestations**: Attestor credibility influences evaluation weight
- **Cycle-Based Operations**: Time-bounded epochs for systematic decay and updates  
- **Governance Layer**: Token-weighted proposals for parameter adjustments
- **Status Management**: Multi-tier node states (ACTIVE, SUSPENDED, PROBATION)

## Protocol Parameters

```clarity
Trust Score Range: 0-100
Minimum Bond: 1,000 STX
Cycle Length: 144 blocks (~1 day)
Decay Rate: 5% per 10,000 cycles
Voting Period: 1,008 blocks (~1 week)
```

## Usage

### Node Registration

```clarity
(register-node u2000) ;; Register with 2,000 STX bond
```

### Trust Attestation

```clarity
(submit-node-attestation 
  'SP1234...NODE-ADDRESS
  u85  ;; Trust score
  (some u"High reliability, consistent uptime"))
```

### Profile Query

```clarity
(get-node-profile 'SP1234...NODE-ADDRESS)
;; Returns: { current-score, attestations, bond, status }
```

## Economic Model

CredNet operates on a stake-weighted trust model where:

1. **Initial Trust**: New nodes start with maximum trust (100)
2. **Attestation Weighting**: Higher-credibility attestors carry more influence  
3. **Bond Slashing**: Malicious behavior results in economic penalties
4. **Decay Mechanism**: Inactive nodes see gradual trust erosion

## Security Considerations

- **Collateral Requirements**: Economic barriers prevent spam and manipulation
- **Weighted Scoring**: Prevents single-point trust inflation attacks
- **Temporal Bounds**: Time-based decay ensures continued engagement
- **Governance Safeguards**: Community-driven parameter updates

## Development Status

Current implementation includes:
- Core trust registry functionality
- Economic bonding mechanisms  
- Weighted attestation system
- Temporal decay algorithms
- Governance framework structure
- Advanced slashing conditions
- Cross-chain trust bridging
- Reputation export utilities

## Contributing

CredNet is designed for extensibility and community governance. Protocol improvements should follow the established proposal process with adequate economic analysis and security review.
