#!/bin/bash

echo "======================================"
echo "Chat App MVP - Setup Verification"
echo "======================================"
echo ""

# Check if Docker containers are running
echo "1. Checking Docker containers..."
docker ps | grep -E "(postgres|pgadmin)" && echo "✓ PostgreSQL and pgAdmin are running" || echo "✗ Docker containers not running"
echo ""

# Test backend typecheck
echo "2. Testing backend TypeScript..."
cd /home/engine/project/backend && npm run typecheck > /dev/null 2>&1 && echo "✓ Backend TypeScript check passed" || echo "✗ Backend TypeScript check failed"
echo ""

# Test backend build
echo "3. Testing backend build..."
cd /home/engine/project/backend && npm run build > /dev/null 2>&1 && echo "✓ Backend build successful" || echo "✗ Backend build failed"
echo ""

# Test frontend typecheck
echo "4. Testing frontend TypeScript..."
cd /home/engine/project/frontend && npm run typecheck > /dev/null 2>&1 && echo "✓ Frontend TypeScript check passed" || echo "✗ Frontend TypeScript check failed"
echo ""

# Test frontend build  
echo "5. Testing frontend build..."
cd /home/engine/project/frontend && npm run build > /dev/null 2>&1 && echo "✓ Frontend build successful" || echo "✗ Frontend build failed"
echo ""

# Check critical files exist
echo "6. Checking critical files..."
[ -f /home/engine/project/README.md ] && echo "✓ README.md exists"
[ -f /home/engine/project/docker-compose.yml ] && echo "✓ docker-compose.yml exists"
[ -f /home/engine/project/.gitignore ] && echo "✓ .gitignore exists"
[ -f /home/engine/project/backend/.env ] && echo "✓ backend/.env exists"
[ -f /home/engine/project/frontend/.env ] && echo "✓ frontend/.env exists"
[ -f /home/engine/project/backend/init.sql ] && echo "✓ backend/init.sql exists"
echo ""

echo "======================================"
echo "Setup verification complete!"
echo "======================================"
