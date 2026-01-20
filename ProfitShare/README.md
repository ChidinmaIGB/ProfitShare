# ProfitShare Protocol

ProfitShare is an on-chain earnings distribution framework built on Stacks that enables automated, transparent profit allocation across business partners and stakeholders. Designed for businesses, partnerships, and collaborative ventures, ProfitShare provides a trustless infrastructure for managing profit-sharing agreements.

## Overview

ProfitShare eliminates the complexity of manual profit distribution by encoding business agreements directly into smart contracts. The protocol supports both simple two-party profit splits and sophisticated multi-partner allocation schemes, all executed automatically and transparently on-chain.

## Key Features

### 💼 Profit Entities
Establish persistent profit-sharing relationships with configurable share rates. Each entity automatically allocates earnings according to predefined business agreements.

### 🤝 Multi-Partner Allocation Schemes
Create allocation schemes that distribute profits across up to 10 partners simultaneously. Perfect for joint ventures, syndicate investments, or multi-stakeholder businesses.

### 📊 Comprehensive Tracking
All distribution history is permanently recorded on-chain, providing complete transparency and an immutable audit trail for accounting and compliance.

### ⚙️ Flexible Management
- Share rates from 0.01% to 50%
- Dynamic rate adjustments by authorized partners
- Enable/disable schemes without data loss
- Platform fee capped at 10% maximum

## Core Concepts

### Profit Entities
A profit entity represents a business relationship where a portion of earnings is automatically allocated to a designated partner according to a predefined share rate.

**Example**: A business partnership where Partner A receives 40% of all profits while Partner B retains 60%.

### Allocation Schemes
Allocation schemes enable complex multi-partner distributions where earnings are divided among multiple partners according to their ownership stakes or contractual agreements.

**Example**: A real estate syndicate where profits are split: Lead Investor (45%), Co-Investor (30%), Property Manager (15%), and Platform (10%).

## Smart Contract Functions

### Partner Management

#### `register-partner()`
Register your address as an eligible profit-sharing partner.

**Returns**: `(ok true)` on success

---

### Profit Entity Configuration

#### `setup-profit-entity(entity-id: principal, share-rate: uint)`
Create a new profit entity with a specific share rate.

**Parameters**:
- `entity-id`: Unique identifier for the entity
- `share-rate`: Percentage in basis points (e.g., 4000 = 40%)

**Constraints**:
- Rate must be between 1 and 5000 basis points (0.01% - 50%)

**Returns**: `(ok true)` on success

---

#### `update-share-rate(entity-id: principal, new-rate: uint)`
Modify the share rate for an existing entity (partner only).

**Parameters**:
- `entity-id`: Entity to update
- `new-rate`: New share rate in basis points

**Returns**: `(ok true)` on success

---

### Allocation Scheme Management

#### `create-allocation-scheme(entity-id: principal, partners: (list 10 principal), share-rates: (list 10 uint))`
Establish a multi-partner allocation scheme.

**Parameters**:
- `entity-id`: Associated entity identifier
- `partners`: List of partner addresses
- `share-rates`: Corresponding share percentages

**Constraints**:
- Total share rates must equal 10000 (100%)
- Partners and rates lists must have equal length
- At least one partner required

**Returns**: `(ok scheme-id)` with the new scheme's ID

---

### Distribution Processing

#### `process-entity-distribution(entity-id: principal, gross-earnings: uint, destination: principal)`
Execute a profit distribution through an entity.

**Parameters**:
- `entity-id`: Entity to process distribution through
- `gross-earnings`: Total earnings amount in microSTX
- `destination`: Final destination address

**Flow**:
1. Calculates partner share based on rate
2. Transfers share to entity partner
3. Transfers platform fee to controller
4. Updates entity statistics
5. Records distribution in history

**Returns**: `(ok distributed-share)`

---

#### `process-scheme-distribution(entity-id: principal, scheme-id: uint, gross-earnings: uint, destination: principal)`
Execute a profit distribution through an allocation scheme.

**Parameters**:
- `entity-id`: Associated entity
- `scheme-id`: Scheme configuration to use
- `gross-earnings`: Total earnings amount
- `destination`: Final destination

**Returns**: `(ok true)` on success

---

### Administrative Functions

#### `update-platform-fee(new-fee: uint)`
Adjust the platform fee rate (controller only).

**Parameters**:
- `new-fee`: New fee rate in basis points

**Constraints**:
- Maximum 1000 basis points (10%)
- Controller access only

**Returns**: `(ok true)` on success

---

#### `disable-allocation-scheme(entity-id: principal, scheme-id: uint)`
Deactivate an allocation scheme while preserving configuration.

**Returns**: `(ok true)` on success

---

### Query Functions

#### `get-partner-profile(partner: principal)`
Retrieve profile statistics for a partner.

**Returns**: Profile data including cumulative earnings and distribution events

---

#### `get-profit-entity-config(entity-id: principal)`
Fetch configuration details for a profit entity.

**Returns**: Entity configuration including partner and rates

---

#### `get-allocation-scheme-config(entity-id: principal, scheme-id: uint)`
Access allocation scheme settings.

**Returns**: Scheme configuration with partners and share rates

---

#### `get-distribution-record(entity-id: principal, record-id: uint)`
Retrieve details of a specific distribution.

**Returns**: Distribution record with amounts and participants

---

#### `calculate-share(gross-earnings: uint, share-rate: uint)`
Calculate share amount for a given rate.

**Returns**: `(ok calculated-share)`

---

## Error Codes

| Code | Name | Description |
|------|------|-------------|
| u100 | `err-controller-only` | Operation requires platform controller privileges |
| u101 | `err-entity-not-found` | Requested entity does not exist |
| u102 | `err-access-denied` | Caller lacks required permissions |
| u103 | `err-invalid-input` | Amount or rate outside valid range |
| u104 | `err-entity-exists` | Entity already registered |
| u105 | `err-invalid-distribution` | Share rates don't sum to 100% |
| u106 | `err-payment-error` | Insufficient balance for transfer |

## Security Considerations

- **Rate Limits**: Share rates are capped at 50% to prevent excessive concentration
- **Fee Cap**: Maximum 10% platform fee protects users from exploitation
- **Access Control**: Only authorized partners can modify entity configurations
- **Immutable Records**: All distribution history is permanently recorded on-chain

## Integration Use Cases

ProfitShare is designed for:
- **Business Partnerships**: Automated profit splits between co-founders and partners
- **Joint Ventures**: Multi-party project profit distribution
- **Investment Syndicates**: Investor earnings allocation based on stake percentages
- **Real Estate**: Property income distribution among co-owners
- **Freelance Collectives**: Project earnings split among team members
- **Licensing Agreements**: Royalty and licensing fee distribution
- **Franchise Operations**: Revenue sharing between franchisees and franchisors

## Development

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Architecture

ProfitShare uses a modular architecture with clear separation:
- **Partner Management**: Profile registration and earnings tracking
- **Entity Configuration**: Two-party profit relationships
- **Scheme Management**: Multi-party allocation structures
- **Distribution Processing**: Automated payout execution
- **History Ledger**: Immutable distribution records

## Performance

- Optimized for minimal gas costs
- Efficient batch processing for multi-partner distributions
- Minimal storage overhead with indexed lookups
- Scalable to high-volume distribution processing

## Compliance & Reporting

ProfitShare provides complete transparency for:
- Tax reporting and documentation
- Financial audits and compliance
- Partnership agreement verification
- Accounting reconciliation
- Regulatory reporting requirements

## Best Practices

### Setting Up Entities
- Clearly define share rates in partnership agreements
- Verify partner addresses before configuration
- Document the business logic behind rate allocations
- Test with small amounts before large distributions

### Managing Schemes
- Ensure total share rates equal 100%
- Review partner lists for accuracy
- Keep scheme configurations aligned with legal agreements
- Disable outdated schemes rather than deleting

### Processing Distributions
- Validate earnings amounts before processing
- Maintain off-chain records for reconciliation
- Monitor distribution history for anomalies
- Implement additional business logic in wrapper contracts if needed

## Contributing

Contributions are welcome! Please submit pull requests or open issues for bugs and feature requests.