# E-Commerce Application Architecture

## System Overview

This Node-RED e-commerce application demonstrates a microservices architecture using event-driven patterns with Kafka messaging, continuous profiling with Pyroscope, and is ready for distributed tracing with OpenTelemetry.

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────────┐
│                         HTTP API Layer                               │
│                                                                       │
│  POST /api/orders              GET /api/orders/:orderId             │
│         │                                 │                          │
└─────────┼─────────────────────────────────┼──────────────────────────┘
          │                                 │
          ▼                                 ▼
    ┌─────────────────────────────────────────────┐
    │         Order Service (Node-RED)            │
    │  • Validate order                           │
    │  • Generate order ID                        │
    │  • Calculate totals                         │
    │  • Store order state                        │
    └─────────────┬───────────────────────────────┘
                  │
                  │ Publish: order-created
                  ▼
          ┌───────────────┐
          │  Kafka Broker │◄─────────────────┐
          │  (localhost)  │                  │
          └───────┬───────┘                  │
                  │                          │
                  │ Consume: order-created   │
                  ▼                          │
    ┌────────────────────────────────────┐  │
    │  Inventory Service (Node-RED)      │  │
    │  • Check stock availability        │  │
    │  • Reserve inventory               │  │
    │  • Update inventory levels         │  │
    └──┬─────────────────────────────┬───┘  │
       │                             │      │
       │ Success                     │ Fail │
       │                             │      │
       │ inventory-reserved          │ inventory-failed
       │                             │      │
       ▼                             ▼      │
    ┌─────────────────┐         ┌──────────────────┐
    │ Kafka           │         │ Kafka            │
    └───┬─────────────┘         └────┬─────────────┘
        │                            │
        │                            │ Consume
        │                            ▼
        │                       ┌──────────────────────┐
        │                       │ Cancellation Service │
        │                       │ • Cancel order       │
        │                       │ • Update status      │
        │                       └──────────────────────┘
        │
        │ Consume: inventory-reserved
        ▼
    ┌────────────────────────────────────┐
    │  Payment Service (Node-RED)        │
    │  • Process payment (90% success)   │
    │  • Generate transaction ID         │
    │  • Update order status             │
    └──┬─────────────────────────────┬───┘
       │                             │
       │ Success                     │ Fail
       │                             │
       │ payment-completed           │ payment-failed
       │                             │
       ▼                             ▼
    ┌─────────────────┐         ┌──────────────────────┐
    │ Kafka           │         │ Kafka                │
    └───┬─────────────┘         └────┬─────────────────┘
        │                            │
        │                            │ Consume
        │                            ▼
        │                       ┌──────────────────────┐
        │                       │ Rollback Service     │
        │                       │ • Restore inventory  │
        │                       │ • Cancel order       │
        │                       └──────────────────────┘
        │
        │ Consume: payment-completed
        ▼
    ┌────────────────────────────────────┐
    │  Shipping Service (Node-RED)       │
    │  • Create shipment                 │
    │  • Generate tracking number        │
    │  • Set estimated delivery          │
    │  • Update order status: shipped    │
    └──────────────┬─────────────────────┘
                   │
                   │ Publish: order-shipped
                   ▼
              ┌─────────────┐
              │   Kafka     │
              └─────────────┘
```

## Component Details

### 1. Order Service
**Responsibilities:**
- Receive HTTP POST requests at `/api/orders`
- Validate order payload (customer ID, items, quantities)
- Generate unique order IDs
- Calculate order totals
- Store orders in flow context
- Publish `order-created` events to Kafka

**Events Published:**
- `order-created` - When a valid order is received

### 2. Inventory Service
**Responsibilities:**
- Listen for `order-created` events
- Check available stock for requested items
- Reserve inventory if available
- Track inventory levels in flow context
- Handle inventory rollback on payment failures

**Events Consumed:**
- `order-created`

**Events Published:**
- `inventory-reserved` - Stock is available and reserved
- `inventory-failed` - Insufficient stock

**Initial Inventory:**
```
ITEM-001: 100 units
ITEM-002: 50 units
ITEM-003: 200 units
ITEM-004: 75 units
ITEM-005: 150 units
```

### 3. Payment Service
**Responsibilities:**
- Listen for `inventory-reserved` events
- Process payments (simulated with 90% success rate)
- Generate transaction IDs
- Update order status with payment information

**Events Consumed:**
- `inventory-reserved`

**Events Published:**
- `payment-completed` - Payment successful
- `payment-failed` - Payment declined (10% of the time)

### 4. Shipping Service
**Responsibilities:**
- Listen for `payment-completed` events
- Create shipments
- Generate tracking numbers
- Calculate estimated delivery dates (3 days from order)
- Update order status to "shipped"

**Events Consumed:**
- `payment-completed`

**Events Published:**
- `order-shipped` - Order has been shipped

### 5. Rollback Service
**Responsibilities:**
- Listen for `payment-failed` events
- Restore reserved inventory to available pool
- Update order status to "cancelled"
- Log rollback operations

**Events Consumed:**
- `payment-failed`

### 6. Cancellation Service
**Responsibilities:**
- Listen for `inventory-failed` events
- Cancel orders that cannot be fulfilled
- Update order status with cancellation reason
- Log cancellation operations

**Events Consumed:**
- `inventory-failed`

## Data Flow

### Successful Order Flow
```
1. Client → POST /api/orders
2. Order Service → Validate & Create Order
3. Order Service → Kafka: order-created
4. Inventory Service → Check Stock (Available)
5. Inventory Service → Kafka: inventory-reserved
6. Payment Service → Process Payment (Success)
7. Payment Service → Kafka: payment-completed
8. Shipping Service → Create Shipment
9. Shipping Service → Kafka: order-shipped
10. Client ← GET /api/orders/:id (Status: shipped)
```

### Failed Order Flow (Insufficient Inventory)
```
1. Client → POST /api/orders
2. Order Service → Validate & Create Order
3. Order Service → Kafka: order-created
4. Inventory Service → Check Stock (Unavailable)
5. Inventory Service → Kafka: inventory-failed
6. Cancellation Service → Cancel Order
7. Client ← GET /api/orders/:id (Status: cancelled)
```

### Failed Order Flow (Payment Declined)
```
1. Client → POST /api/orders
2. Order Service → Validate & Create Order
3. Order Service → Kafka: order-created
4. Inventory Service → Check Stock (Available)
5. Inventory Service → Reserve Inventory
6. Inventory Service → Kafka: inventory-reserved
7. Payment Service → Process Payment (Failed)
8. Payment Service → Kafka: payment-failed
9. Rollback Service → Restore Inventory
10. Rollback Service → Cancel Order
11. Client ← GET /api/orders/:id (Status: cancelled)
```

## Kafka Topics

| Topic Name | Producers | Consumers | Purpose |
|------------|-----------|-----------|---------|
| `order-created` | Order Service | Inventory Service | New orders ready for processing |
| `inventory-reserved` | Inventory Service | Payment Service | Stock successfully reserved |
| `inventory-failed` | Inventory Service | Cancellation Service | Insufficient stock |
| `payment-completed` | Payment Service | Shipping Service | Payment processed successfully |
| `payment-failed` | Payment Service | Rollback Service | Payment declined |
| `order-shipped` | Shipping Service | (None - end of chain) | Order shipped |

## State Management

### Order States
1. **pending** - Order created, awaiting inventory check
2. **paid** - Payment completed successfully
3. **shipped** - Order shipped with tracking number
4. **cancelled** - Order cancelled (inventory or payment failure)

### Storage
- **Flow Context** - In-memory storage for orders and inventory
- **Kafka** - Event log and message queue
- **Persistent Storage** - Not implemented (can be added with database)

## Observability

### Pyroscope Profiling
- **Endpoint:** http://localhost:4040
- **Profiles:** CPU and wall-time
- **Service Name:** `node-red-webapp`
- **Tags:** 
  - `service: node-red`
  - `env: dev` (configurable)

### Kafka Monitoring
- **Kafka UI:** http://localhost:8080
- **Features:**
  - Topic visualization
  - Message inspection
  - Consumer group monitoring
  - Lag tracking

### Node-RED Debug
- **Editor:** http://localhost:1880/red
- **Features:**
  - Real-time message flow
  - Debug logs
  - Node status indicators
  - Flow visualization

### OpenTelemetry (Ready)
The application includes `node-red-contrib-opentelemetry` for distributed tracing. Configuration needed:
- Trace collection endpoint
- Service name configuration
- Span attributes

## Infrastructure

### Docker Compose Services

```yaml
services:
  - zookeeper:2181        # Kafka coordinator
  - kafka:9092           # Message broker
  - kafka-ui:8080        # Kafka management UI
  - pyroscope:4040       # Continuous profiling
```

### Node-RED Runtime
- **Port:** 1880
- **Editor:** /red
- **API Root:** /
- **Profiling:** Integrated with Pyroscope

## Scalability Considerations

### Current Limitations
- Single Node-RED instance
- In-memory state (not durable)
- No database persistence
- No authentication/authorization

### Production Improvements
1. **Multiple Node-RED Instances:**
   - Load balancer (NGINX/HAProxy)
   - Kafka consumer groups handle distribution
   - Shared database for state

2. **Persistent Storage:**
   - PostgreSQL/MongoDB for orders
   - Redis for inventory caching
   - Database replication

3. **Enhanced Kafka:**
   - Multiple brokers for HA
   - Topic partitioning for throughput
   - Replication factor > 1

4. **Security:**
   - API authentication (JWT/OAuth)
   - Kafka SSL/SASL
   - Network policies

5. **Monitoring:**
   - Prometheus metrics
   - Grafana dashboards
   - Alert rules

## Error Handling

### Saga Pattern
The application implements the Saga pattern for distributed transactions:

**Compensating Transactions:**
- Payment failure → Rollback inventory reservation
- Inventory failure → Cancel order immediately

**Idempotency:**
- Order IDs are unique and deterministic
- Events can be replayed safely

**Timeout Handling:**
- Not currently implemented
- Could add dead letter queues
- Could add timeout monitoring

## Performance Characteristics

### Expected Throughput
- **Single Instance:** ~100 orders/second
- **Bottleneck:** Payment processing (synchronous)
- **Kafka:** Can handle 1000s messages/second

### Latency
- **Order Creation:** < 50ms
- **End-to-End (successful):** ~100-200ms
- **Kafka Publish/Consume:** ~5-10ms each

### Resource Usage
- **Memory:** ~200MB (Node-RED + flows)
- **CPU:** Low (event-driven)
- **Disk:** Minimal (no persistence)
