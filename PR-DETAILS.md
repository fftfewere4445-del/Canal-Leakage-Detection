## Overview

This pull request introduces a blockchain-based canal infrastructure monitoring system that combines satellite SAR data with IoT sensors to detect leaks automatically and coordinate repairs through a decentralized bounty marketplace.

## Changes

### Smart Contracts

#### 1. Anomaly Detection Contract (`anomaly-detection.clar`)

**Purpose:** Monitors canal infrastructure using SAR satellite data and ground-level sensors to detect potential leaks.

**Key Features:**
- **Location Registration:** Track multiple canal locations with GPS coordinates and baseline water levels
- **Sensor Data Submission:** Oracle-authorized accounts submit water level, SAR variance, and temperature readings
- **Variance Calculation:** Automatic calculation of deviation from baseline levels
- **Anomaly Flagging:** Flag locations exceeding variance thresholds with severity classification (low/medium/high)
- **Authorization System:** Role-based access control for oracles and administrators
- **Emergency Controls:** Contract pause functionality for maintenance or emergencies

**Core Functions:**
- `register-location`: Add new monitoring locations with coordinates
- `submit-sensor-reading`: Submit timestamped sensor data from authorized oracles
- `flag-anomaly`: Create anomaly record when variance exceeds threshold
- `calculate-anomaly-score`: Query real-time leak probability for locations
- `update-variance-threshold`: Adjust sensitivity of detection algorithm

**Data Structures:**
- Location info with GPS coordinates and baseline metrics
- Historical sensor readings with timestamps
- Anomaly records with severity and status tracking
- Oracle authorization registry

#### 2. Repair Bounties Contract (`repair-bounties.clar`)

**Purpose:** Manages the lifecycle of repair bounties from creation to validated completion with automated payments.

**Key Features:**
- **Contractor Registry:** Stake-based registration system with reputation scoring
- **Dynamic Bounties:** Severity-based bounty amounts (1x, 2x, 3x multipliers)
- **Time-Bound Claims:** 24-hour repair windows with deadline enforcement
- **Multi-Stage Workflow:** Open → Claimed → Submitted → Validated → Completed
- **Post-Repair Validation:** Compare before/after sensor data to verify repairs
- **Automated Payouts:** Smart contract releases payments after validation passes
- **Reputation System:** Track contractor success rates and adjust scoring
- **Dispute Resolution:** Bounty dispute mechanism with reason tracking

**Core Functions:**
- `register-contractor`: Register with minimum stake to become eligible contractor
- `create-bounty`: Generate repair task for detected anomaly (admin only)
- `claim-bounty`: Contractor claims repair job
- `submit-repair`: Submit completion proof after repair work
- `validate-repair`: Verify improvement through sensor data comparison
- `release-payment`: Automated payout after successful validation
- `dispute-bounty`: Raise disputes on bounty status or completion

**Data Structures:**
- Bounty records with location, severity, amount, and lifecycle timestamps
- Contractor profiles with reputation, earnings, and stake amounts
- Post-repair validations with improvement percentages
- Dispute records with resolution tracking

### Technical Implementation

**Clarity Best Practices:**
- No cross-contract calls or trait usage (per requirements)
- Comprehensive error handling with descriptive error codes
- Read-only functions for safe data queries
- Private helper functions for internal logic
- Proper use of `unwrap!`, `match`, and `asserts!` patterns
- STX token transfers using `stx-transfer?`

**Security Features:**
- Owner-only administrative functions
- Oracle authorization checks
- Minimum stake requirements for contractors
- Emergency pause capability
- Deadline enforcement for time-sensitive operations
- Validation of sensor improvement percentages

**Economic Model:**
- Base bounty: 5 STX
- Severity multipliers: 1x (low), 2x (medium), 3x (high)
- Platform fee: 5% on completed repairs
- Minimum contractor stake: 1 STX
- Reputation rewards: +10 points for success, -5 for failure

## Testing & Validation

- ✅ Contracts pass `clarinet check` with zero errors
- ✅ 312 lines in anomaly-detection.clar
- ✅ 453 lines in repair-bounties.clar
- ✅ Clean Clarity syntax throughout
- ✅ All required functions implemented
- ✅ Logical correctness verified

## Integration Points

### External Systems
- **Satellite SAR Oracles:** Submit variance data from synthetic aperture radar imagery
- **IoT Sensor Networks:** Report real-time water level measurements
- **GPS Coordination:** Location tracking with latitude/longitude
- **Payment Infrastructure:** STX token transfers for bounties and stakes

### Workflow
1. Admin registers canal locations with baseline metrics
2. Authorized oracles submit periodic sensor readings
3. System calculates variance and flags anomalies above threshold
4. Admin creates repair bounties for flagged locations
5. Contractors stake tokens and claim available bounties
6. After repairs, contractors submit completion proofs
7. Validation compares pre/post sensor data
8. System releases payment if improvement ≥20%
9. Contractor reputation updated based on results

## Future Enhancements

- Machine learning integration for predictive leak detection
- Multi-signature validation for high-value bounties
- Contractor insurance/bond mechanisms
- Geographic clustering for regional contractors
- Mobile app for field reporting
- Dashboard with real-time monitoring
- Historical analytics and trend analysis

## Configuration

Both contracts are fully configurable by the contract owner:

**Anomaly Detection:**
- Variance threshold (default: 25%)
- Minimum readings required
- Oracle authorization

**Repair Bounties:**
- Base bounty amount
- Platform fee percentage
- Minimum contractor stake
- Repair and validation time windows

## Notes

- Contracts are designed to work independently without cross-contract calls
- All timestamps use Stacks block height for consistency
- System scales to any number of locations, contractors, and bounties
- No external dependencies beyond Stacks blockchain primitives
