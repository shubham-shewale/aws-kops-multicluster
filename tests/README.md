# kOps Multi-Cluster Test Suite

This directory contains automated tests for the kOps multi-cluster Terraform configuration.

## Test Structure

```
tests/
├── integration/           # Integration tests
│   └── kops_cluster_test.go
├── security/             # Security validation tests
│   └── iam_test.go
├── go.mod               # Go module definition
├── run-tests.sh         # Test runner script (Linux/Mac)
└── README.md           # This file
```

## Prerequisites

- Go 1.21 or later
- Terraform 1.8.0 or later
- Access to AWS account (for integration tests)

## Running Tests

### Quick Test Run

```bash
# Run all tests
go test -v ./...

# Run with coverage
go test -v -cover ./...

# Run specific test packages
go test -v ./integration/
go test -v ./security/
```

### Using the Test Runner Script (Linux/Mac)

```bash
# Make script executable and run
chmod +x run-tests.sh
./run-tests.sh
```

### Manual Test Execution

```bash
# 1. Initialize Go module
go mod tidy

# 2. Compile tests
go test -c ./...

# 3. Run tests
go test -v ./... -timeout 30s

# 4. Run with race detection
go test -v -race ./...
```

## Test Categories

### Integration Tests (`integration/`)

These tests validate the core Terraform functionality:

- **Terraform Validation**: Ensures configuration syntax is correct
- **Terraform Formatting**: Checks that files are properly formatted
- **Module Structure**: Validates required files exist
- **Security Configurations**: Verifies security settings are in place

### Security Tests (`security/`)

These tests validate security best practices:

- **IAM Policy Validation**: Ensures least privilege principles
- **S3 Security**: Validates encryption and access controls
- **Resource Tagging**: Checks for proper resource tagging
- **Lifecycle Protection**: Validates critical resource protection
- **Input Validation**: Tests variable validation rules
- **Error Handling**: Validates error handling implementation

## Test Results Interpretation

### ✅ Passing Tests
- All security validations pass
- Terraform configuration is valid
- Code follows best practices
- No critical security issues found

### ❌ Failing Tests
- Security vulnerabilities detected
- Terraform configuration errors
- Missing required files or configurations
- Code quality issues

## CI/CD Integration

These tests are automatically run in the GitHub Actions CI/CD pipeline:

```yaml
- name: Run Tests
  run: |
    cd tests
    go test -v ./... -timeout 30m
```

## Adding New Tests

### Creating Integration Tests

```go
package test

import (
    "os/exec"
    "testing"
)

func TestNewFeature(t *testing.T) {
    // Test implementation
    cmd := exec.Command("terraform", "validate")
    cmd.Dir = "../../"
    output, err := cmd.CombinedOutput()

    if err != nil {
        t.Fatalf("Test failed: %v\nOutput: %s", err, string(output))
    }
}
```

### Creating Security Tests

```go
func TestSecurityFeature(t *testing.T) {
    // Check for security configurations
    cmd := exec.Command("grep", "-r", "security_feature", "../../")
    output, err := cmd.CombinedOutput()

    if err != nil || len(output) == 0 {
        t.Error("Security feature not found")
    }
}
```

## Troubleshooting

### Common Issues

1. **Go Module Issues**
   ```bash
   go mod tidy
   go clean -modcache
   ```

2. **Terraform Not Found**
   ```bash
   # Ensure terraform is in PATH
   which terraform
   terraform version
   ```

3. **Test Timeouts**
   ```bash
   # Increase timeout for slow tests
   go test -v ./... -timeout 60s
   ```

4. **Permission Issues**
   ```bash
   # Ensure test files are readable
   ls -la *.go
   ```

## Contributing

When adding new tests:

1. Follow the existing naming conventions
2. Add appropriate comments and documentation
3. Ensure tests are idempotent and don't interfere with each other
4. Update this README if adding new test categories
5. Test locally before committing

## Test Coverage

Current test coverage includes:

- ✅ Terraform validation and formatting
- ✅ Module structure validation
- ✅ Security configuration validation
- ✅ IAM policy validation
- ✅ Resource tagging validation
- ✅ Lifecycle protection validation
- ✅ Input validation testing
- ✅ Error handling validation

## Performance

- **Test Execution Time**: < 30 seconds for unit tests
- **Integration Test Time**: < 5 minutes with AWS resources
- **Memory Usage**: < 50MB for test execution
- **Parallel Execution**: Tests support parallel execution

## Security Considerations

- Tests validate security configurations
- No sensitive data in test files
- Tests can be run in CI/CD without AWS credentials for basic validation
- Integration tests require AWS credentials but use minimal permissions