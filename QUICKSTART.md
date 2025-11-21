# Quick Start Guide

Get the Node-RED e-commerce application running in 5 minutes!

## Prerequisites Check

Make sure you have:
- ✅ Docker Desktop running
- ✅ Node.js installed (v18+)
- ✅ Terminal access

## Option 1: Automatic Start (Recommended)

Run the all-in-one script:

```bash
./start-all.sh
```

This will:
1. ✅ Start Kafka, Zookeeper, and Pyroscope in Docker
2. ✅ Wait for Kafka to be ready
3. ✅ Install npm dependencies if needed
4. ✅ Start Node-RED with profiling enabled

## Option 2: Manual Start

### Step 1: Start Infrastructure

```bash
docker-compose up -d
```

Wait ~30 seconds for Kafka to be ready.

### Step 2: Start Node-RED

```bash
node start-nodered-with-profiling.js
```

## Verify Everything Works

### 1. Check Services

Open these URLs in your browser:
- **Node-RED Editor**: http://localhost:1880/red
- **Kafka UI**: http://localhost:8080
- **Pyroscope**: http://localhost:4040

### 2. Create Your First Order

```bash
curl -X POST http://localhost:1880/api/orders \
  -H "Content-Type: application/json" \
  -d '{
    "customerId": "CUST-001",
    "items": [
      {
        "id": "ITEM-001",
        "name": "Laptop",
        "price": 999.99,
        "quantity": 1
      }
    ]
  }'
```

You should see a response like:
```json
{
  "orderId": "ORD-1732155600000-abc123xyz",
  "customerId": "CUST-001",
  "items": [...],
  "total": 999.99,
  "status": "pending",
  "timestamp": "2025-11-21T01:00:00.000Z"
}
```

### 3. Check Order Status

```bash
# Replace ORDER_ID with the orderId from step 2
curl http://localhost:1880/api/orders/ORDER_ID
```

After a few seconds, the status should be `"shipped"` with a tracking number!

## Run the Test Suite

```bash
./test-ecommerce.sh
```

This runs comprehensive tests including:
- ✅ Successful orders
- ✅ Multiple items
- ✅ Inventory failures
- ✅ Invalid requests
- ✅ Load testing

## What Just Happened?

Your order went through this flow:

1. **Order Service** validated your order
2. **Inventory Service** checked and reserved stock via Kafka
3. **Payment Service** processed payment (90% success rate)
4. **Shipping Service** created a shipment with tracking

All while being profiled by Pyroscope! 🎉

## View the Data Flow

### In Node-RED (Visual)
1. Open http://localhost:1880/red
2. Click the debug panel (bug icon on right)
3. Create another order
4. Watch messages flow in real-time!

### In Kafka UI (Messages)
1. Open http://localhost:8080
2. Click "Topics" in the sidebar
3. Select any topic (e.g., `order-created`)
4. View the messages

### In Pyroscope (Performance)
1. Open http://localhost:4040
2. Select `node-red-webapp` from the dropdown
3. View CPU and wall-time profiles
4. Generate load and watch the flamegraph!

## Generate Some Load

```bash
# Create 10 orders at once
for i in {1..10}; do
  curl -s -X POST http://localhost:1880/api/orders \
    -H "Content-Type: application/json" \
    -d "{
      \"customerId\": \"CUST-$i\",
      \"items\": [{
        \"id\": \"ITEM-001\",
        \"name\": \"Product $i\",
        \"price\": 100,
        \"quantity\": 1
      }]
    }" &
done
wait
echo "Done! Check Pyroscope for performance data."
```

## Test Different Scenarios

### Success Case (Normal Order)
```bash
curl -X POST http://localhost:1880/api/orders \
  -H "Content-Type: application/json" \
  -d '{
    "customerId": "CUST-SUCCESS",
    "items": [{"id": "ITEM-001", "name": "Laptop", "price": 999.99, "quantity": 1}]
  }'
```

### Failure Case (Insufficient Inventory)
```bash
curl -X POST http://localhost:1880/api/orders \
  -H "Content-Type: application/json" \
  -d '{
    "customerId": "CUST-FAIL",
    "items": [{"id": "ITEM-001", "name": "Laptop", "price": 999.99, "quantity": 500}]
  }'
```

Status will be `"cancelled"` with reason: `"Insufficient inventory"`

### Payment Failure Case
Just create orders normally - 10% will fail payment and auto-rollback!

## Next Steps

📖 **Read More:**
- `README.md` - Full documentation
- `ARCHITECTURE.md` - System design details
- `api-examples.md` - More API examples

🛠️ **Customize:**
- Edit flows in Node-RED editor
- Modify `flows.json` directly
- Adjust Kafka configuration
- Change payment success rate (currently 90%)

🚀 **Production:**
- Add database persistence
- Add authentication
- Scale with multiple instances
- Add OpenTelemetry tracing

## Common Issues

### Port Already in Use
```bash
# Check what's using port 1880
lsof -i :1880

# Or change the port
PORT=8080 node start-nodered-with-profiling.js
```

### Kafka Not Starting
```bash
# Check Docker logs
docker logs kafka

# Restart everything
docker-compose down -v
docker-compose up -d
```

### Can't Connect to Pyroscope
```bash
# Check if Pyroscope is running
docker ps | grep pyroscope

# View logs
docker logs pyroscope
```

## Stop Everything

```bash
# Stop Node-RED (Ctrl+C in terminal)

# Stop Docker services
docker-compose down

# Stop and remove volumes (fresh start)
docker-compose down -v
```

## Need Help?

Check the main `README.md` for detailed troubleshooting and configuration options.

---

**You're all set!** 🎊 You now have a fully functional e-commerce microservices application with Kafka messaging and profiling!
