# Temperature-Monitored Supply Chain Management System Contract

A blockchain-based smart contract for tracking and monitoring temperature-sensitive cargo throughout the supply chain using IoT sensors and immutable audit trails.

## Overview

This Clarity smart contract provides a comprehensive solution for managing temperature-controlled shipments of pharmaceuticals, vaccines, biologics, and perishable goods. It ensures regulatory compliance by recording real-time environmental data from IoT sensors, automatically detecting temperature violations, and maintaining tamper-proof audit trails accessible to all authorized stakeholders.

## Key Features

### Shipment Management
- Initialize new temperature-controlled shipments with customizable temperature thresholds
- Track shipments through multiple workflow states: initialized, in-transit, delivered, and compromised
- Multi-party authorization system involving originating party, destination party, and transport provider
- Automatic state transitions when temperature violations are detected

### Environmental Monitoring
- Record temperature and humidity measurements from authorized IoT devices
- Real-time violation detection against configured thresholds
- Geographic location tracking for each measurement
- Sequential measurement tracking with automatic counter incrementation

### Device Authorization
- Register and manage IoT monitoring devices
- Device certification and revocation capabilities
- Operator assignment and calibration tracking
- Authorization validation for all measurement submissions

### Compliance and Auditing
- Immutable audit trail for all significant events
- Automatic logging of shipment creation, status updates, and temperature violations
- Compliance percentage calculation based on violation history
- Comprehensive record retrieval for regulatory reporting

## Contract Architecture

### Core Data Structures

**Shipment Records**
- Originating party, destination party, and transport provider principals
- Cargo description and temperature thresholds
- Current workflow state and violation count
- Creation and last modification timestamps

**Environmental Measurements**
- Temperature and humidity readings
- Measurement timestamp and sequence number
- Device identifier and geographic coordinates
- Violation detection flag

**Monitoring Device Registry**
- Device identifier and operator principal
- Certification status and calibration history

**Compliance Audit Trail**
- Event classification and associated shipment
- Block height timestamp and event details

## Public Functions

### Device Management

**register-monitoring-device**
```clarity
(register-monitoring-device (device-id (string-ascii 32)) (device-operator principal))
```
Registers a new IoT monitoring device. Administrator only.

**revoke-device-certification**
```clarity
(revoke-device-certification (device-id (string-ascii 32)))
```
Revokes certification for a compromised device. Administrator only.

### Shipment Operations

**initialize-cargo-shipment**
```clarity
(initialize-cargo-shipment 
  (receiving-party principal)
  (logistics-provider principal)
  (cargo-type-description (string-ascii 50))
  (lower-temperature-limit int)
  (upper-temperature-limit int))
```
Creates a new temperature-controlled shipment with specified parameters.

**record-environmental-data**
```clarity
(record-environmental-data
  (target-shipment-id uint)
  (temperature-reading int)
  (humidity-reading uint)
  (device-id (string-ascii 32))
  (location-info (string-ascii 100)))
```
Records environmental measurements from authorized devices. Automatically detects and records violations.

**update-shipment-state**
```clarity
(update-shipment-state (target-shipment-id uint) (new-state-value uint))
```
Updates shipment workflow state. Authorized parties only.

## Read-Only Functions

**get-shipment-details**
```clarity
(get-shipment-details (target-shipment-id uint))
```
Retrieves complete shipment information.

**get-measurement-record**
```clarity
(get-measurement-record (target-shipment-id uint) (measurement-number uint))
```
Retrieves a specific environmental measurement.

**check-violation-status**
```clarity
(check-violation-status (target-shipment-id uint))
```
Returns whether shipment has recorded temperature violations.

**get-total-measurements**
```clarity
(get-total-measurements (target-shipment-id uint))
```
Returns total number of measurements for a shipment.

**check-device-certification**
```clarity
(check-device-certification (device-id (string-ascii 32)))
```
Verifies if a monitoring device has active certification.

**calculate-compliance-percentage**
```clarity
(calculate-compliance-percentage (target-shipment-id uint))
```
Calculates temperature compliance as a percentage.

**get-audit-record**
```clarity
(get-audit-record (audit-id uint))
```
Retrieves a specific audit trail record.

## Workflow States

- **0 - Initialized**: Shipment created, not yet in transit
- **1 - In Transit**: Shipment actively being transported
- **2 - Delivered**: Shipment completed successfully
- **3 - Compromised**: Temperature violation detected

## Temperature Constraints

- Minimum allowed temperature: -80.00 degrees Celsius (-8000 in contract units)
- Maximum allowed temperature: 60.00 degrees Celsius (6000 in contract units)
- Temperatures stored as integers representing hundredths of degrees

## Error Codes

- **u100**: Unauthorized access
- **u101**: Shipment not found
- **u102**: Invalid temperature reading
- **u103**: Shipment already exists
- **u104**: Temperature violation
- **u105**: Invalid timestamp
- **u106**: Shipment already completed
- **u107**: Invalid temperature threshold
- **u108**: Sensor not authorized
- **u109**: Invalid status value
- **u110**: Invalid input parameter
- **u111**: Invalid sensor identifier
- **u112**: Invalid principal address
- **u113**: Invalid string format

## Security Features

- Administrator-only device registration and revocation
- Multi-party authorization for shipment state updates
- Device certification verification before accepting measurements
- Principal address validation to prevent zero-address attacks
- Input validation for all user-provided data
- Immutable audit trail for compliance verification

## Use Cases

- Pharmaceutical distribution requiring cold chain integrity
- Vaccine transportation with strict temperature requirements
- Perishable food logistics with quality assurance
- Biologic specimen transport for medical facilities
- High-value cargo requiring environmental monitoring
- Regulatory compliance documentation for controlled substances

## Integration Requirements

- IoT temperature and humidity sensors with blockchain connectivity
- GPS-enabled devices for location tracking
- Authorized device operator wallets
- Multi-signature support for stakeholder authorization
- Real-time monitoring dashboard for alerts