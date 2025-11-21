# API Examples

Collection of curl commands to test the e-commerce application.

## Create Orders

### Simple Order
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

### Multiple Items Order
```bash
curl -X POST http://localhost:1880/api/orders \
  -H "Content-Type: application/json" \
  -d '{
    "customerId": "CUST-002",
    "items": [
      {
        "id": "ITEM-001",
        "name": "Laptop",
        "price": 999.99,
        "quantity": 1
      },
      {
        "id": "ITEM-002",
        "name": "Wireless Mouse",
        "price": 29.99,
        "quantity": 2
      },
      {
        "id": "ITEM-003",
        "name": "Mechanical Keyboard",
        "price": 149.99,
        "quantity": 1
      }
    ]
  }'
```

### Large Order (Tests Inventory)
```bash
curl -X POST http://localhost:1880/api/orders \
  -H "Content-Type: application/json" \
  -d '{
    "customerId": "CUST-003",
    "items": [
      {
        "id": "ITEM-001",
        "name": "Laptop",
        "price": 999.99,
        "quantity": 10
      },
      {
        "id": "ITEM-002",
        "name": "Mouse",
        "price": 29.99,
        "quantity": 15
      }
    ]
  }'
```

### Order That Will Fail (Insufficient Inventory)
```bash
curl -X POST http://localhost:1880/api/orders \
  -H "Content-Type: application/json" \
  -d '{
    "customerId": "CUST-FAIL",
    "items": [
      {
        "id": "ITEM-001",
        "name": "Laptop",
        "price": 999.99,
        "quantity": 500
      }
    ]
  }'
```

## Get Order Status

### Get Order by ID
```bash
# Replace ORDER_ID with actual order ID from create response
curl http://localhost:1880/api/orders/ORDER_ID
```

### Example with Actual Order ID
```bash
curl http://localhost:1880/api/orders/ORD-1732155600000-abc123xyz
```

## Invalid Requests (Error Testing)

### Missing Customer ID
```bash
curl -X POST http://localhost:1880/api/orders \
  -H "Content-Type: application/json" \
  -d '{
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

### Empty Items Array
```bash
curl -X POST http://localhost:1880/api/orders \
  -H "Content-Type: application/json" \
  -d '{
    "customerId": "CUST-004",
    "items": []
  }'
```

### Get Non-existent Order
```bash
curl http://localhost:1880/api/orders/ORD-does-not-exist
```

## Load Testing

### Create 10 Orders Concurrently
```bash
for i in {1..10}; do
  curl -X POST http://localhost:1880/api/orders \
    -H "Content-Type: application/json" \
    -d "{
      \"customerId\": \"CUST-LOAD-$i\",
      \"items\": [
        {
          \"id\": \"ITEM-00$((i % 5 + 1))\",
          \"name\": \"Product $i\",
          \"price\": $((50 + i * 10)),
          \"quantity\": $((i % 3 + 1))
        }
      ]
    }" &
done
wait
echo "All requests completed"
```

### Create 50 Orders for Stress Testing
```bash
for i in {1..50}; do
  curl -X POST http://localhost:1880/api/orders \
    -H "Content-Type: application/json" \
    -d "{
      \"customerId\": \"CUST-STRESS-$i\",
      \"items\": [
        {
          \"id\": \"ITEM-00$((i % 5 + 1))\",
          \"name\": \"Stress Test Product $i\",
          \"price\": $((100 + RANDOM % 900)),
          \"quantity\": $((RANDOM % 5 + 1))
        }
      ]
    }" > /dev/null 2>&1 &
  
  # Create in batches to avoid overwhelming the system
  if [ $((i % 10)) -eq 0 ]; then
    wait
    sleep 1
  fi
done
wait
echo "Stress test completed"
```

## Monitoring Commands

### View Kafka Topics
```bash
docker exec -it kafka kafka-topics --bootstrap-server localhost:9092 --list
```

### View Messages in order-created Topic
```bash
docker exec -it kafka kafka-console-consumer \
  --bootstrap-server localhost:9092 \
  --topic order-created \
  --from-beginning \
  --max-messages 10
```

### View Messages in payment-completed Topic
```bash
docker exec -it kafka kafka-console-consumer \
  --bootstrap-server localhost:9092 \
  --topic payment-completed \
  --from-beginning \
  --max-messages 10
```

### View Messages in order-shipped Topic
```bash
docker exec -it kafka kafka-console-consumer \
  --bootstrap-server localhost:9092 \
  --topic order-shipped \
  --from-beginning \
  --max-messages 10
```

### Check Kafka Consumer Groups
```bash
docker exec -it kafka kafka-consumer-groups \
  --bootstrap-server localhost:9092 \
  --list
```

### Describe Consumer Group
```bash
docker exec -it kafka kafka-consumer-groups \
  --bootstrap-server localhost:9092 \
  --describe \
  --group inventory-service
```

## Using with jq (Pretty JSON Output)

If you have `jq` installed, you can format the output:

```bash
curl -s -X POST http://localhost:1880/api/orders \
  -H "Content-Type: application/json" \
  -d '{
    "customerId": "CUST-001",
    "items": [
      {"id": "ITEM-001", "name": "Laptop", "price": 999.99, "quantity": 1}
    ]
  }' | jq '.'
```

## Complete Test Flow

```bash
# 1. Create an order and save the order ID
ORDER_RESPONSE=$(curl -s -X POST http://localhost:1880/api/orders \
  -H "Content-Type: application/json" \
  -d '{
    "customerId": "CUST-FLOW-TEST",
    "items": [
      {"id": "ITEM-001", "name": "Laptop", "price": 999.99, "quantity": 1},
      {"id": "ITEM-002", "name": "Mouse", "price": 29.99, "quantity": 1}
    ]
  }')

echo "Order Created:"
echo $ORDER_RESPONSE | jq '.'

# 2. Extract order ID
ORDER_ID=$(echo $ORDER_RESPONSE | jq -r '.orderId')
echo -e "\nOrder ID: $ORDER_ID"

# 3. Wait for processing
echo -e "\nWaiting for order processing..."
sleep 3

# 4. Check order status
echo -e "\nFinal Order Status:"
curl -s http://localhost:1880/api/orders/$ORDER_ID | jq '.'
```

## Available Items

The system initializes with the following inventory:
- ITEM-001: 100 units
- ITEM-002: 50 units
- ITEM-003: 200 units
- ITEM-004: 75 units
- ITEM-005: 150 units

Plan your orders accordingly to test different scenarios!
