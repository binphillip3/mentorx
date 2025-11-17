
## Overview

MentorX is a blockchain-based academic mentorship platform that enables transparent pairing between mentors and mentees. The system tracks mentorship relationships, session records, feedback, and reputation scores on the Stacks blockchain using Clarity smart contracts.

## Features

- **Mentor Registration**: Academics can register as mentors with their expertise areas
- **Mentee Registration**: Students can register as mentees with their learning interests
- **Mentorship Pairing**: Transparent matching system between mentors and mentees
- **Session Tracking**: Record and track mentorship sessions with timestamps
- **Feedback System**: Bidirectional feedback and rating system
- **Reputation Scores**: Automated reputation calculation based on completed sessions and ratings
- **Status Management**: Track active, completed, and inactive mentorships
- **Session History**: Complete audit trail of all mentorship activities

## Smart Contract Components

### Data Structures

1. **Mentor Profile**: Stores mentor information including expertise, availability, and reputation
2. **Mentee Profile**: Tracks mentee interests, goals, and engagement history
3. **Mentorship Pair**: Records active mentorship relationships with status tracking
4. **Session Records**: Logs individual mentorship sessions with details
5. **Feedback Records**: Stores ratings and comments from both parties

### Core Functions

- `register-mentor`: Register as a mentor with expertise areas
- `register-mentee`: Register as a mentee with learning interests
- `create-mentorship`: Establish a new mentorship pairing
- `record-session`: Log completed mentorship sessions
- `submit-feedback`: Provide ratings and feedback
- `end-mentorship`: Complete or terminate mentorship relationships
- `update-availability`: Modify mentor availability status

### Read-Only Functions

- `get-mentor-profile`: Retrieve mentor information
- `get-mentee-profile`: Retrieve mentee information
- `get-mentorship-details`: View active mentorship pair details
- `get-session-count`: Get total sessions for a mentorship
- `get-mentor-reputation`: Calculate mentor reputation score
- `get-mentee-engagement`: Calculate mentee engagement metrics

## Project Structure

```
mentorx/
├── contracts/
│   └── mentorship-ledger.clar
├── tests/
│   └── mentorship-ledger_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Mainnet.toml
│   └── Testnet.toml
├── docs/
│   ├── pr-title.txt
│   ├── pr-description.md
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
cd mentorx
clarinet check
```

### Testing

```bash
clarinet test
```

### Deployment

```bash
clarinet integrate
```

## Usage Examples

### Register as a Mentor

```clarity
(contract-call? .mentorship-ledger register-mentor 
  "Blockchain Technology" 
  "Experienced blockchain developer" 
  true)
```

### Register as a Mentee

```clarity
(contract-call? .mentorship-ledger register-mentee 
  "Smart Contract Development" 
  "Learn Clarity programming")
```

### Create Mentorship Pair

```clarity
(contract-call? .mentorship-ledger create-mentorship 
  'ST1MENTOR... 
  "Focus on Clarity fundamentals")
```

## Security Considerations

- Only registered users can participate in mentorships
- Mentors and mentees must be different principals
- Session records are immutable once created
- Feedback can only be submitted by active participants
- All reputation calculations are transparent and verifiable

## Error Codes

- `u100`: Not authorized
- `u101`: Mentor not found
- `u102`: Mentee not found
- `u103`: Mentorship already exists
- `u104`: Mentorship not found
- `u105`: Invalid status
- `u106`: Session not found
- `u107`: Mentor not available
- `u108`: Cannot mentor yourself
- `u109`: Already registered
- `u110`: Invalid rating (must be 1-5)

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting.

## License

MIT License
