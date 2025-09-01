#!/bin/bash

# Test Runner Script for kOps Multi-Cluster Terraform Tests
# This script runs all tests and validates the Terraform configuration

set -e

echo "🚀 Starting kOps Multi-Cluster Test Suite"
echo "=========================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print status
print_status() {
    local status=$1
    local message=$2
    if [ "$status" -eq 0 ]; then
        echo -e "${GREEN}✅ $message${NC}"
    else
        echo -e "${RED}❌ $message${NC}"
    fi
}

# Change to the tests directory
cd "$(dirname "$0")"

echo "📋 Running Terraform Validation Tests..."
echo "----------------------------------------"

# Test 1: Terraform Format Check
echo "Testing Terraform formatting..."
if terraform fmt -check -recursive ../; then
    print_status 0 "Terraform files are properly formatted"
else
    print_status 1 "Terraform files need formatting"
    echo "Run: terraform fmt -recursive ../"
fi

# Test 2: Terraform Validation
echo "Testing Terraform validation..."
if terraform init -backend=false ../ && terraform validate ../; then
    print_status 0 "Terraform configuration is valid"
else
    print_status 1 "Terraform validation failed"
fi

echo ""
echo "🧪 Running Go Tests..."
echo "----------------------"

# Test 3: Go Tests Compilation
echo "Testing Go code compilation..."
if go test -c ./...; then
    print_status 0 "Go tests compile successfully"
else
    print_status 1 "Go tests compilation failed"
fi

# Test 4: Run Go Tests (without external dependencies)
echo "Running Go unit tests..."
if go test -v ./... -timeout 30s; then
    print_status 0 "Go tests passed"
else
    print_status 1 "Some Go tests failed"
fi

echo ""
echo "🔍 Running Static Analysis..."
echo "-----------------------------"

# Test 5: Check for security issues
echo "Checking for security vulnerabilities..."
if ! grep -r "FullAccess" ../modules/kops/; then
    print_status 0 "No FullAccess policies found"
else
    print_status 1 "Found FullAccess policies - security risk"
fi

# Test 6: Check for proper tagging
echo "Checking resource tagging..."
modules=("network" "peering" "route53" "kops")
all_tagged=true
for module in "${modules[@]}"; do
    if ! grep -r "tags" "../modules/$module/"; then
        echo -e "${YELLOW}⚠️  Module $module missing tags${NC}"
        all_tagged=false
    fi
done
if $all_tagged; then
    print_status 0 "All modules have proper tagging"
else
    print_status 1 "Some modules missing proper tagging"
fi

# Test 7: Check for lifecycle protection
echo "Checking lifecycle protection..."
if grep -r "prevent_destroy" ../modules/; then
    print_status 0 "Critical resources have lifecycle protection"
else
    print_status 1 "Missing lifecycle protection for critical resources"
fi

echo ""
echo "📊 Test Summary"
echo "==============="
echo "Test suite completed. Review the results above."
echo ""
echo "To run individual test files:"
echo "  go test -v ./integration/"
echo "  go test -v ./security/"
echo ""
echo "To run with coverage:"
echo "  go test -v -cover ./..."
echo ""
echo "To run Terraform tests only:"
echo "  cd .. && terraform init && terraform validate"