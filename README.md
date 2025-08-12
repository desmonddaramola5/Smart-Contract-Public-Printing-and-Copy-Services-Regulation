# Smart Contract Public Printing and Copy Services Regulation

A comprehensive blockchain-based system for regulating commercial printing and copying businesses, ensuring compliance with licensing, copyright, safety, and environmental standards.

## System Overview

This system consists of five interconnected smart contracts that manage different aspects of printing service regulation:

### 1. Print Shop Licensing Contract (`print-shop-licensing.clar`)
- Issues and manages permits for commercial printing and copying businesses
- Tracks license status, expiration dates, and renewal requirements
- Handles license fees and penalties for non-compliance

### 2. Copyright Compliance Monitoring Contract (`copyright-compliance.clar`)
- Ensures print shops don't reproduce copyrighted materials without permission
- Maintains a database of approved reproduction requests
- Tracks violations and implements penalty systems

### 3. Hazardous Ink Disposal Contract (`hazardous-ink-disposal.clar`)
- Manages proper disposal of printing inks and chemical waste
- Tracks disposal certificates and compliance records
- Monitors environmental impact and safety protocols

### 4. Equipment Safety Inspection Contract (`equipment-safety.clar`)
- Ensures printing presses and equipment meet worker safety standards
- Schedules and records safety inspections
- Manages safety certifications and violation tracking

### 5. Business License Verification Contract (`business-license-verification.clar`)
- Tracks permits for mobile printing and document services
- Verifies business credentials and operational compliance
- Manages temporary permits and special event licenses

## Key Features

- **Decentralized Regulation**: All regulatory data stored on blockchain for transparency
- **Automated Compliance**: Smart contracts automatically enforce rules and penalties
- **Real-time Monitoring**: Instant verification of licenses and compliance status
- **Audit Trail**: Complete history of all regulatory actions and decisions
- **Fee Management**: Automated collection and distribution of regulatory fees

## Contract Architecture

Each contract operates independently while maintaining data consistency across the system. The contracts use standardized error codes and data structures for seamless integration.

### Data Types Used
- \`uint\`: For IDs, timestamps, and numerical values
- \`principal\`: For business and inspector addresses
- \`string-ascii\`: For names, descriptions, and status codes
- \`bool\`: For compliance flags and status indicators

### Error Handling
All contracts implement comprehensive error handling with descriptive error codes:
- \`ERR-NOT-AUTHORIZED\`: Unauthorized access attempts
- \`ERR-INVALID-INPUT\`: Invalid parameter values
- \`ERR-NOT-FOUND\`: Requested resource doesn't exist
- \`ERR-ALREADY-EXISTS\`: Duplicate resource creation attempts
- \`ERR-EXPIRED\`: Expired licenses or permits

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm for testing
- Basic understanding of Clarity smart contracts

### Installation
1. Clone the repository
2. Run \`clarinet check\` to validate contracts
3. Run \`npm test\` to execute the test suite
4. Deploy contracts using \`clarinet deploy\`

### Testing
The system includes comprehensive tests using Vitest:
- Unit tests for each contract function
- Integration tests for cross-contract workflows
- Edge case testing for error conditions

## Usage Examples

### Registering a Print Shop
\`\`\`clarity
(contract-call? .print-shop-licensing register-business
"ABC Printing Co"
"123 Main St"
u1000000)
\`\`\`

### Reporting Copyright Compliance
\`\`\`clarity
(contract-call? .copyright-compliance report-compliance-check
u1
"Document reproduction approved"
true)
\`\`\`

### Scheduling Safety Inspection
\`\`\`clarity
(contract-call? .equipment-safety schedule-inspection
u1
u1640995200)
\`\`\`

## Regulatory Compliance

This system helps businesses maintain compliance with:
- Local business licensing requirements
- Copyright and intellectual property laws
- Environmental waste disposal regulations
- Workplace safety standards
- Mobile service permit requirements

## Contributing

Please read the PR-DETAILS.md file for information about contributing to this project.

## License

This project is licensed under the MIT License - see the LICENSE file for details.
