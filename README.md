# Industrial Pressure Relief Valve Testing

A blockchain-based process safety platform for scheduling valve inspections, documenting set pressures, tracking certification dates, and ensuring overpressure protection compliance in industrial facilities.

## Overview

This system provides immutable record-keeping for pressure relief valve (PRV) testing and certification, ensuring compliance with ASME Section VIII, API 520/521, and OSHA Process Safety Management (PSM) requirements. The platform enables facilities to maintain comprehensive testing records, schedule inspections, and track valve performance over time.

## Core Features

### Valve Registry
- Register pressure relief valves with unique identifiers
- Track valve specifications (size, set pressure, capacity)
- Maintain valve location and system assignments
- Record manufacturer and model information
- Support multiple valve types (spring-loaded, pilot-operated, rupture disc)

### Inspection Scheduling
- Schedule periodic valve testing per regulations
- Track inspection intervals (annually, biennially, etc.)
- Calculate next due dates automatically
- Support condition-based inspection programs
- Alert for overdue inspections

### Testing Documentation
- Record as-found and as-left set pressures
- Document test procedures and standards used
- Track test equipment calibration
- Record test technician certifications
- Maintain chain of custody for test results

### Certification Management
- Issue digital certificates upon successful testing
- Track certification expiration dates
- Monitor valve fitness for service
- Document any deviations or failures
- Support regulatory audit requirements

### Compliance Tracking
- Monitor facility-wide testing compliance
- Generate reports for PSM audits
- Track overdue valve testing
- Calculate compliance percentages
- Alert management of compliance issues

## Smart Contract: Pressure Valve Inspector

**Data Structures:**
- `valves`: Registry of all pressure relief valves
- `inspection-schedules`: Testing frequency and due dates
- `test-records`: Documented test results and pressures
- `certifications`: Valid certificates and expiration dates
- `compliance-metrics`: Facility-wide compliance tracking

**Key Functions:**
- `register-valve`: Add valve to system
- `schedule-inspection`: Set testing due date
- `record-test`: Document test results
- `issue-certification`: Create digital certificate
- `track-compliance`: Monitor testing status

## Regulations Supported
- ASME Boiler & Pressure Vessel Code Section VIII
- API Standard 520: Sizing, Selection & Installation
- API Standard 521: Pressure-Relieving & Depressuring Systems
- OSHA 1910.119: Process Safety Management
- EPA RMP (Risk Management Plan) requirements

## Getting Started

```bash
git clone https://github.com/alakeolamide6/Industrial-pressure-relief-valve-testing.git
cd Industrial-pressure-relief-valve-testing
clarinet check
clarinet test
```

## License
MIT License
