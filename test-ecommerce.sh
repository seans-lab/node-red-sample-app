#!/bin/bash

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

BASE_URL="http://localhost:1880"

echo -e "${YELLOW}=== Node-RED E-Commerce Application Test Suite ===${NC}\n"

# Function to create an order
create_order() {
    local customer_id=$1
    local item_id=$2
    local item_name=$3
    local price=$4
    local quantity=$5
    
    echo -e "${YELLOW}Creating order for customer: $customer_id${NC}"
    
    response=$(curl -s -X POST $BASE_URL/api/orders \
        -H "Content-Type: application/json" \
        -d "{
            \"customerId\": \"$customer_id\",
            \"items\": [{
                \"id\": \"$item_id\",
                \"name\": \"$item_name\",
                \"price\": $price,
                \"quantity\": $quantity
            }]
        }")
    
    echo "$response" | jq '.'
    
    # Extract order ID
    order_id=$(echo "$response" | jq -r '.orderId')
    echo -e "${GREEN}Order created: $order_id${NC}\n"
    
    # Return order ID
    echo "$order_id"
}

# Function to get order status
get_order_status() {
    local order_id=$1
    
    echo -e "${YELLOW}Fetching status for order: $order_id${NC}"
    
    response=$(curl -s $BASE_URL/api/orders/$order_id)
    echo "$response" | jq '.'
    echo ""
}

# Test 1: Successful Order
echo -e "${GREEN}TEST 1: Successful Order Flow${NC}"
echo "================================"
order_id=$(create_order "CUST-001" "ITEM-001" "Laptop" 999.99 1)
sleep 2
get_order_status "$order_id"

# Test 2: Multiple Items Order
echo -e "${GREEN}TEST 2: Multiple Items Order${NC}"
echo "================================"
echo -e "${YELLOW}Creating order with multiple items${NC}"
response=$(curl -s -X POST $BASE_URL/api/orders \
    -H "Content-Type: application/json" \
    -d '{
        "customerId": "CUST-002",
        "items": [
            {"id": "ITEM-001", "name": "Laptop", "price": 999.99, "quantity": 1},
            {"id": "ITEM-002", "name": "Mouse", "price": 29.99, "quantity": 2},
            {"id": "ITEM-003", "name": "Keyboard", "price": 79.99, "quantity": 1}
        ]
    }')
echo "$response" | jq '.'
order_id=$(echo "$response" | jq -r '.orderId')
echo -e "${GREEN}Order created: $order_id${NC}\n"
sleep 2
get_order_status "$order_id"

# Test 3: Insufficient Inventory
echo -e "${GREEN}TEST 3: Insufficient Inventory (Should Fail)${NC}"
echo "=============================================="
order_id=$(create_order "CUST-003" "ITEM-001" "Laptop" 999.99 500)
sleep 2
get_order_status "$order_id"

# Test 4: Invalid Order
echo -e "${GREEN}TEST 4: Invalid Order (Missing Customer ID)${NC}"
echo "=============================================="
echo -e "${YELLOW}Creating invalid order${NC}"
response=$(curl -s -X POST $BASE_URL/api/orders \
    -H "Content-Type: application/json" \
    -d '{
        "items": [
            {"id": "ITEM-001", "name": "Laptop", "price": 999.99, "quantity": 1}
        ]
    }')
echo "$response" | jq '.'
echo ""

# Test 5: Load Test
echo -e "${GREEN}TEST 5: Load Test (10 concurrent orders)${NC}"
echo "=========================================="
echo -e "${YELLOW}Creating 10 orders concurrently...${NC}"

for i in {1..10}; do
    curl -s -X POST $BASE_URL/api/orders \
        -H "Content-Type: application/json" \
        -d "{
            \"customerId\": \"CUST-LOAD-$i\",
            \"items\": [{
                \"id\": \"ITEM-00$((i % 3 + 1))\",
                \"name\": \"Product $i\",
                \"price\": $((50 + i * 10)),
                \"quantity\": 1
            }]
        }" > /dev/null 2>&1 &
done

wait
echo -e "${GREEN}Load test completed - 10 orders created${NC}\n"

# Test 6: Get Non-existent Order
echo -e "${GREEN}TEST 6: Get Non-existent Order${NC}"
echo "=================================="
get_order_status "ORD-nonexistent"

echo -e "${YELLOW}=== Test Suite Complete ===${NC}"
echo -e "View the Node-RED debug panel at: ${GREEN}http://localhost:1880/red${NC}"
echo -e "View Kafka messages at: ${GREEN}http://localhost:8080${NC}"
echo -e "View Pyroscope profiling at: ${GREEN}http://localhost:4040${NC}"
