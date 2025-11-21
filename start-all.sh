#!/bin/bash

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}  Node-RED E-Commerce Application${NC}"
echo -e "${YELLOW}========================================${NC}\n"

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
    echo -e "${RED}Error: Docker is not running. Please start Docker and try again.${NC}"
    exit 1
fi

# Check if Node.js is installed
if ! command -v node &> /dev/null; then
    echo -e "${RED}Error: Node.js is not installed. Please install Node.js and try again.${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Docker is running${NC}"
echo -e "${GREEN}✓ Node.js is installed${NC}\n"

# Step 1: Start Docker infrastructure
echo -e "${YELLOW}Step 1: Starting infrastructure (Kafka, Zookeeper, Pyroscope)...${NC}"
docker-compose up -d

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Infrastructure started successfully${NC}\n"
else
    echo -e "${RED}✗ Failed to start infrastructure${NC}"
    exit 1
fi

# Step 2: Wait for Kafka to be ready
echo -e "${YELLOW}Step 2: Waiting for Kafka to be ready (this may take 30-60 seconds)...${NC}"
max_attempts=30
attempt=0

while [ $attempt -lt $max_attempts ]; do
    if docker exec kafka kafka-broker-api-versions --bootstrap-server localhost:9092 > /dev/null 2>&1; then
        echo -e "${GREEN}✓ Kafka is ready${NC}\n"
        break
    fi
    attempt=$((attempt + 1))
    echo -n "."
    sleep 2
done

if [ $attempt -eq $max_attempts ]; then
    echo -e "\n${RED}✗ Kafka failed to start in time${NC}"
    exit 1
fi

# Step 3: Install dependencies if needed
if [ ! -d "node_modules" ]; then
    echo -e "${YELLOW}Step 3: Installing Node.js dependencies...${NC}"
    npm install
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ Dependencies installed${NC}\n"
    else
        echo -e "${RED}✗ Failed to install dependencies${NC}"
        exit 1
    fi
else
    echo -e "${GREEN}✓ Dependencies already installed${NC}\n"
fi

# Step 4: Display access information
echo -e "${YELLOW}========================================${NC}"
echo -e "${GREEN}✓ All infrastructure is ready!${NC}"
echo -e "${YELLOW}========================================${NC}\n"

echo -e "Access the following services:"
echo -e "  ${GREEN}Node-RED Editor:${NC}   http://localhost:1880/red"
echo -e "  ${GREEN}API Endpoint:${NC}      http://localhost:1880/api/orders"
echo -e "  ${GREEN}Kafka UI:${NC}          http://localhost:8080"
echo -e "  ${GREEN}Pyroscope:${NC}         http://localhost:4040"

echo -e "\n${YELLOW}Starting Node-RED with profiling...${NC}"
echo -e "${YELLOW}Press Ctrl+C to stop Node-RED${NC}\n"

# Step 5: Start Node-RED
node start-nodered-with-profiling.js
