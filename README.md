A decentralized smart contract system built on Stacks blockchain for managing campus access credentials and entry verification. CampusNet provides a secure, transparent, and efficient way to handle campus access permissions for students, faculty, and staff.

## Overview

CampusNet is a comprehensive campus access management system that leverages blockchain technology to provide:

- **Secure Access Management**: Cryptographically secure access credentials
- **Role-Based Permissions**: Different access levels for students, faculty, staff, and visitors
- **Transparent Auditing**: All access attempts and credential changes are recorded on-chain
- **Decentralized Administration**: Multiple admin levels with distributed control
- **Time-Based Access**: Support for temporary and permanent access credentials

## Features

### Core Functionality
- **User Registration**: Register new users with campus credentials
- **Access Credential Management**: Issue, revoke, and modify access permissions
- **Access Verification**: Real-time verification of access attempts
- **Multi-Level Security**: Different security clearance levels
- **Time-Restricted Access**: Support for temporary access passes
- **Audit Trail**: Complete history of all access activities

### Access Levels
1. **Student** - Basic campus access
2. **Faculty** - Extended access including academic buildings
3. **Staff** - Administrative and operational areas
4. **Visitor** - Limited temporary access
5. **Admin** - Full system administration capabilities

### Security Features
- Principal-based identity verification
- Multi-signature administrative functions
- Access attempt logging
- Emergency lockdown capabilities
- Credential expiration management

## Smart Contract Architecture

The system consists of a single, comprehensive smart contract (`campus-access.clar`) that handles:

- User credential storage and management
- Access verification logic
- Administrative functions
- Audit logging
- Emergency controls

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks blockchain development environment
- Basic understanding of Clarity smart contracts

### Installation

1. Clone the project:
```bash
git clone <repository-url>
cd CampusNet
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

### Deployment

Deploy to local development environment:
```bash
clarinet integrate
```

For testnet/mainnet deployment, configure your deployment settings in the respective `.toml` files.

## Usage

### Registering a New User
Administrators can register new users with specific access levels:
```clarity
(register-user u123456 "student" u1672531200)
```

### Granting Access Permissions
```clarity
(grant-access u123456 "library" "student")
```

### Verifying Access
```clarity
(verify-access u123456 "library")
```

### Checking User Status
```clarity
(get-user-info u123456)
```

## Contract Functions

### Public Functions
- `register-user` - Register a new campus user
- `grant-access` - Grant access to specific areas
- `revoke-access` - Remove access permissions
- `verify-access` - Verify if user has access to area
- `update-user-role` - Change user's role/clearance level
- `add-admin` - Add new administrator (admin only)
- `emergency-lockdown` - Emergency access suspension

### Read-Only Functions
- `get-user-info` - Retrieve user information
- `get-access-log` - View access attempt history
- `is-admin` - Check if user is administrator
- `get-total-users` - Get total registered users count

## Data Structures

### User Record
```clarity
{
  user-id: uint,
  role: string-ascii,
  access-level: uint,
  registration-date: uint,
  expiry-date: uint,
  active: bool
}
```

### Access Log Entry
```clarity
{
  user-id: uint,
  area: string-ascii,
  timestamp: uint,
  success: bool,
  access-type: string-ascii
}
```

## Testing

The project includes comprehensive tests covering:
- User registration and management
- Access verification logic
- Administrative functions
- Edge cases and error handling
- Security scenarios

Run tests with:
```bash
clarinet test
```

## Security Considerations

- All administrative functions require proper authorization
- User data is stored securely on-chain
- Access attempts are logged for audit purposes
- Emergency lockdown capabilities for security incidents
- Role-based access control prevents unauthorized actions

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or contributions, please visit our GitHub repository or contact the development team.

---

**CampusNet** - Securing campus access through blockchain technology 🔐