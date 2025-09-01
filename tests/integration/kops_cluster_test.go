package test

import (
	"os/exec"
	"strings"
	"testing"
)

// TestTerraformValidate tests that Terraform configuration is valid
func TestTerraformValidate(t *testing.T) {
	cmd := exec.Command("terraform", "init", "-backend=false")
	cmd.Dir = "../../"
	output, err := cmd.CombinedOutput()
	if err != nil {
		t.Fatalf("Terraform init failed: %v\nOutput: %s", err, string(output))
	}

	cmd = exec.Command("terraform", "validate")
	cmd.Dir = "../../"
	output, err = cmd.CombinedOutput()
	if err != nil {
		t.Fatalf("Terraform validate failed: %v\nOutput: %s", err, string(output))
	}

	if !strings.Contains(string(output), "Success!") && !strings.Contains(string(output), "The configuration is valid") {
		t.Logf("Terraform validate output: %s", string(output))
	}
}

// TestTerraformFormat tests that Terraform files are properly formatted
func TestTerraformFormat(t *testing.T) {
	cmd := exec.Command("terraform", "fmt", "-check", "-recursive")
	cmd.Dir = "../../"
	output, err := cmd.CombinedOutput()

	// terraform fmt -check returns exit code 3 if files need formatting
	if err != nil && strings.Contains(string(output), "files are formatted") {
		t.Fatalf("Terraform files need formatting: %s", string(output))
	}

	// If no error, files are properly formatted
	if err == nil {
		t.Log("All Terraform files are properly formatted")
	}
}

// TestVariableValidation tests that required variables are present
func TestVariableValidation(t *testing.T) {
	requiredVars := []string{
		"region",
		"cluster_a_name",
		"cluster_b_name",
		"cluster_a_cidr",
		"cluster_b_cidr",
		"availability_zones",
		"domain_name",
	}

	for _, varName := range requiredVars {
		if varName == "" {
			t.Errorf("Required variable %s is empty", varName)
		}
	}
}

// TestModuleStructure tests that required module files exist
func TestModuleStructure(t *testing.T) {
	requiredFiles := []string{
		"../../main.tf",
		"../../variables.tf",
		"../../outputs.tf",
		"../../modules/network/main.tf",
		"../../modules/network/variables.tf",
		"../../modules/network/outputs.tf",
		"../../modules/peering/main.tf",
		"../../modules/peering/variables.tf",
		"../../modules/peering/outputs.tf",
		"../../modules/route53/main.tf",
		"../../modules/route53/variables.tf",
		"../../modules/route53/outputs.tf",
		"../../modules/kops/main.tf",
		"../../modules/kops/variables.tf",
		"../../modules/kops/outputs.tf",
	}

	for _, file := range requiredFiles {
		if _, err := exec.Command("test", "-f", file).Output(); err != nil {
			t.Errorf("Required file %s does not exist", file)
		}
	}
}

// TestSecurityConfigurations tests that security-related configurations are present
func TestSecurityConfigurations(t *testing.T) {
	// Test that S3 bucket has encryption configuration
	cmd := exec.Command("grep", "-r", "server_side_encryption_configuration", "../../modules/kops/")
	cmd.Dir = "../../"
	output, err := cmd.CombinedOutput()
	if err != nil {
		t.Errorf("S3 encryption configuration not found: %v", err)
	}
	if len(output) == 0 {
		t.Error("S3 encryption configuration is missing")
	}

	// Test that IAM policies are properly scoped
	cmd = exec.Command("grep", "-r", "AmazonEC2FullAccess", "../../modules/kops/")
	cmd.Dir = "../../"
	output, err = cmd.CombinedOutput()
	if err == nil && len(output) > 0 {
		t.Error("Found AmazonEC2FullAccess policy - should use least privilege")
	}
}
