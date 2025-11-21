# Node-RED E-Commerce Application

A complete e-commerce microservices application built with Node-RED, featuring Kafka message streaming, Pyroscope profiling, and distributed tracing.

## Architecture

This application simulates a real-world e-commerce platform with the following services:

### Services
1. **Order Service** - Receives and validates customer orders
2. **Inventory Service** - Checks and reserves product inventory
3. **Payment Service** - Processes payments (90% success rate simulation)
4. **Shipping Service** - Creates shipments and tracking numbers
5. **Rollback Services** - Handles inventory restoration and order cancellation

### Kafka Topics
- `order-created` - New orders ready for processing
- `inventory-reserved` - Inventory successfully reserved
- `inventory-failed` - Insufficient inventory
- `payment-completed` - Payment processed successfully
- `payment-failed` - Payment declined
- `order-shipped` - Order shipped with tracking

## Features

- ✅ **Kafka Integration** - Event-driven architecture with Kafka messaging
- ✅ **Pyroscope Profiling** - CPU and wall-time profiling
- ✅ **OpenTelemetry Ready** - Instrumentation for distributed tracing
- ✅ **Saga Pattern** - Handles distributed transactions with compensation
- ✅ **RESTful API** - HTTP endpoints for order management
- ✅ **Error Handling** - Automatic rollback on failures

## Prerequisites

- Node.js (v18+ recommended)
- Docker & Docker Compose
- npm

## Installation

1. **Install dependencies:**
   ```bash
   npm install
   ```

2. **Start infrastructure (Kafka & Pyroscope):**
   ```bash
   docker-compose up -d
   ```

   This starts:
   - Zookeeper (port 2181)
   - Kafka (port 9092)
   - Kafka UI (http://localhost:8080)
   - Pyroscope (http://localhost:4040)

3. **Start Node-RED with profiling:**
   ```bash
   node start-nodered-with-profiling.js
   ```

4. **Access the Node-RED editor:**
   - URL: http://localhost:1880/red
   - The flows will auto-deploy on startup

## API Endpoints

### Create Order
```bash
POST http://localhost:1880/api/orders
Content-Type: application/json

{
  "customerId": "CUST-12345",
  "items": [
    {
      "id": "ITEM-001",
      "name": "Widget",
      "price": 29.99,
      "quantity": 2
    },
    {
      "id": "ITEM-002",
      "name": "Gadget",
      "price": 49.99,
      "quantity": 1
    }
  ]
}
```

**Response:**
```json
{
  "orderId": "ORD-1732155600000-abc123xyz",
  "customerId": "CUST-12345",
  "items": [...],
  "total": 109.97,
  "status": "pending",
  "timestamp": "2025-11-21T01:00:00.000Z"
}
```

### Get Order Status
```bash
GET http://localhost:1880/api/orders/{orderId}
```

**Response:**
```json
{
  "orderId": "ORD-1732155600000-abc123xyz",
  "customerId": "CUST-12345",
  "items": [...],
  "total": 109.97,
  "status": "shipped",
  "transactionId": "TXN-1732155605000-def456uvw",
  "trackingNumber": "TRACK-1732155610000-ghi789rst",
  "estimatedDelivery": "2025-11-24T01:00:00.000Z",
  "timestamp": "2025-11-21T01:00:00.000Z"
}
```

## Testing the Application

### Test Script 1: Successful Order Flow
```bash
# Create an order
curl -X POST http://localhost:1880/api/orders \
  -H "Content-Type: application/json" \
  -d '{
    "customerId": "CUST-001",
    "items": [
      {"id": "ITEM-001", "name": "Laptop", "price": 999.99, "quantity": 1},
      {"id": "ITEM-002", "name": "Mouse", "price": 29.99, "quantity": 2}
    ]
  }'

# Note the orderId from response, then check status
curl http://localhost:1880/api/orders/ORD-xxxxx-xxxxx
```

### Test Script 2: Insufficient Inventory
```bash
# Try to order more than available stock (should fail)
curl -X POST http://localhost:1880/api/orders \
  -H "Content-Type: application/json" \
  -d '{
    "customerId": "CUST-002",
    "items": [
      {"id": "ITEM-001", "name": "Laptop", "price": 999.99, "quantity": 200}
    ]
  }'
```

### Test Script 3: Payment Failure
Due to the 90% success rate, approximately 1 in 10 orders will experience payment failure, triggering automatic inventory rollback.

### Load Testing
```bash
# Generate multiple orders
for i in {1..10}; do
  curl -X POST http://localhost:1880/api/orders \
    -H "Content-Type: application/json" \
    -d "{
      \"customerId\": \"CUST-$i\",
      \"items\": [
        {\"id\": \"ITEM-001\", \"name\": \"Product A\", \"price\": 50.00, \"quantity\": 1}
      ]
    }" &
done
wait
echo "Load test complete"
```

## Monitoring & Observability

### Pyroscope Profiling
- Access: http://localhost:4040
- View CPU and wall-time profiles
- Filter by service: `node-red`
- Analyze performance bottlenecks

### Kafka UI
- Access: http://localhost:8080
- Monitor topics and messages
- View consumer groups
- Inspect message payloads

### Node-RED Debug
- Open Node-RED editor: http://localhost:1880/red
- Click the debug tab (bug icon) on the right
- View real-time message flow
- Monitor service status indicators

## Order Flow Diagram

```
HTTP POST /api/orders
  ↓
[Validate Order]
  ↓
[Publish: order-created]
  ↓
[Inventory Service] → Check Stock
  ↓                     ↓
  ├─(success)→ [Publish: inventory-reserved]
  │                      ↓
  │            [Payment Service] → Process Payment
  │                      ↓                  ↓
  │                      ├─(success)→ [Publish: payment-completed]
  │                      │                  ↓
  │                      │            [Shipping Service]
  │                      │                  ↓
  │                      │            [Publish: order-shipped]
  │                      │
  │                      └─(failure)→ [Publish: payment-failed]
  │                                         ↓
  │                                   [Rollback Inventory]
  │
  └─(failure)→ [Publish: inventory-failed]
                         ↓
                   [Cancel Order]
```

## Inventory Management

Initial inventory is automatically set on startup:
- ITEM-001: 100 units
- ITEM-002: 50 units
- ITEM-003: 200 units
- ITEM-004: 75 units
- ITEM-005: 150 units

To manually reset inventory:
1. Open Node-RED editor
2. Find the "Initialize Inventory (Manual)" inject node
3. Click the button to reset

## Development

### Project Structure
```
.
├── start-nodered-with-profiling.js  # Main entry point with Pyroscope
├── flows.json                        # Node-RED flow definitions
├── docker-compose.yml                # Infrastructure services
├── package.json                      # Dependencies
└── README.md                         # This file
```

### Key Dependencies
- `node-red` - Flow-based programming
- `@oriolrius/node-red-contrib-kafka` - Kafka integration
- `@pyroscope/nodejs` - Continuous profiling
- `node-red-contrib-opentelemetry` - Distributed tracing (ready to configure)

## Troubleshooting

### Kafka Connection Issues
```bash
# Check if Kafka is running
docker ps | grep kafka

# View Kafka logs
docker logs kafka

# Restart Kafka
docker-compose restart kafka
```

### Node-RED Issues
```bash
# Check Node-RED logs
# The profiling status should show: [pyroscope] profiling started
# The runtime status should show: [node-red] runtime started

# Clear Node-RED data and restart
rm -rf .config.* flows_cred.json
node start-nodered-with-profiling.js
```

### View Kafka Topics
```bash
# List all topics
docker exec -it kafka kafka-topics --bootstrap-server localhost:9092 --list

# View messages in a topic
docker exec -it kafka kafka-console-consumer \
  --bootstrap-server localhost:9092 \
  --topic order-created \
  --from-beginning
```

## Cleanup

```bash
# Stop Node-RED (Ctrl+C)

# Stop and remove infrastructure
docker-compose down -v

# Remove all Docker containers and volumes
docker-compose down -v --remove-orphans
```

## Next Steps

1. **Configure OpenTelemetry** - Add distributed tracing to visualize request flows
2. **Add Database** - Persist orders and inventory to PostgreSQL or MongoDB
3. **Add Authentication** - Secure API endpoints with JWT or OAuth
4. **Add Rate Limiting** - Prevent abuse with request throttling
5. **Add Webhooks** - Notify customers of order status changes
6. **Add Metrics** - Export Prometheus metrics for monitoring

## License

ISC
