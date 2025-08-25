# Campus Safety and Emergency Notification System

A comprehensive blockchain-based campus safety system built with Clarity smart contracts for incident reporting, emergency alerts, evacuation coordination, resource management, and crisis communication.

## System Overview

This system provides a decentralized approach to campus safety management with the following core components:

### Core Contracts

1. **incident-reporting.clar** - Handles incident reporting and response coordination
2. **emergency-alerts.clar** - Manages emergency alert distribution and acknowledgment
3. **evacuation-planning.clar** - Coordinates evacuation plans and procedures
4. **resource-management.clar** - Manages safety resource allocation
5. **crisis-communication.clar** - Handles crisis communication and family notifications

## Key Features

### Incident Reporting & Response
- Submit incident reports with location, severity, and description
- Assign responders to incidents
- Track incident status and resolution
- Maintain incident history and analytics

### Emergency Alert System
- Broadcast emergency alerts to campus community
- Track alert acknowledgments and responses
- Support different alert types (fire, medical, security, weather)
- Manage alert escalation and follow-ups

### Evacuation Coordination
- Create and manage evacuation plans for different scenarios
- Assign evacuation coordinators and routes
- Track evacuation progress and completion
- Support multiple evacuation zones and procedures

### Resource Management
- Allocate safety resources (personnel, equipment, vehicles)
- Track resource availability and deployment
- Manage resource requests and assignments
- Monitor resource utilization and maintenance

### Crisis Communication
- Send notifications to emergency contacts and families
- Manage communication templates and protocols
- Track message delivery and responses
- Support multi-channel communication (SMS, email, app)

## Data Structures

### Incident
- ID, reporter, location, severity (1-5), type, description
- Status (reported, assigned, in-progress, resolved)
- Assigned responder and timestamps

### Alert
- ID, type, severity, message, affected areas
- Broadcast timestamp and expiration
- Acknowledgment tracking and response metrics

### Evacuation Plan
- ID, scenario type, affected zones, procedures
- Assigned coordinators and evacuation routes
- Status tracking and completion metrics

### Resource
- ID, type, location, availability status
- Assigned incidents/alerts and deployment history
- Maintenance schedule and operational status

### Communication
- ID, recipient type, message template, delivery channels
- Delivery status and response tracking
- Priority level and escalation rules

## Security Features

- Role-based access control (admin, responder, coordinator, user)
- Input validation and sanitization
- Audit trails for all critical operations
- Emergency override capabilities for authorized personnel

## Usage

### For Campus Security
```clarity
;; Report a new incident
(contract-call? .incident-reporting report-incident 
  "Library Building" 
  u3 
  "medical" 
  "Student injury on second floor")

;; Broadcast emergency alert
(contract-call? .emergency-alerts broadcast-alert 
  "fire" 
  u5 
  "Fire detected in Science Building - evacuate immediately" 
  (list "science-building" "adjacent-areas"))
