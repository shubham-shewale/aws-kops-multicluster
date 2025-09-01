package test

import (
	"os/exec"
	"testing"
)

// TestIAMPolicyValidation tests that IAM policies follow least privilege
func TestIAMPolicyValidation(t *testing.T) {
	// Check that no full access policies are used
	cmd := exec.Command("grep", "-r", "FullAccess", "../../modules/kops/")
	cmd.Dir = "../../"
	output, err := cmd.CombinedOutput()

	if err == nil && len(output) > 0 {
		t.Errorf("Found FullAccess policies which violate least privilege principle: %s", string(output))
	}

	// Check that granular permissions are defined
	cmd = exec.Command("grep", "-r", "iam_role_policy", "../../modules/kops/")
	cmd.Dir = "../../"
	output, err = cmd.CombinedOutput()

	if err != nil || len(output) == 0 {
		t.Error("No granular IAM policy found - should define specific permissions")
	}
}

// TestS3SecurityConfiguration tests S3 bucket security settings
func TestS3SecurityConfiguration(t *testing.T) {
	// Check for server-side encryption
	cmd := exec.Command("grep", "-r", "server_side_encryption_configuration", "../../modules/kops/")
	cmd.Dir = "../../"
	output, err := cmd.CombinedOutput()

	if err != nil || len(output) == 0 {
		t.Error("S3 server-side encryption configuration not found")
	}

	// Check for public access block
	cmd = exec.Command("grep", "-r", "public_access_block", "../../modules/kops/")
	cmd.Dir = "../../"
	output, err = cmd.CombinedOutput()

	if err != nil || len(output) == 0 {
		t.Error("S3 public access block configuration not found")
	}

	// Check for versioning
	cmd = exec.Command("grep", "-r", "versioning", "../../modules/kops/")
	cmd.Dir = "../../"
	output, err = cmd.CombinedOutput()

	if err != nil || len(output) == 0 {
		t.Error("S3 versioning configuration not found")
	}
}

// TestResourceTagging tests that resources have proper tagging
func TestResourceTagging(t *testing.T) {
	modules := []string{"network", "peering", "route53", "kops"}

	for _, module := range modules {
		cmd := exec.Command("grep", "-r", "tags", "../../modules/"+module+"/")
		cmd.Dir = "../../"
		output, err := cmd.CombinedOutput()

		if err != nil || len(output) == 0 {
			t.Errorf("Module %s missing resource tagging", module)
		}
	}
}

// TestLifecycleProtection tests that critical resources have lifecycle protection
func TestLifecycleProtection(t *testing.T) {
	// Check for lifecycle prevent_destroy on critical resources
	cmd := exec.Command("grep", "-r", "prevent_destroy", "../../modules/")
	cmd.Dir = "../../"
	output, err := cmd.CombinedOutput()

	if err != nil || len(output) == 0 {
		t.Error("No lifecycle prevent_destroy found for critical resources")
	}
}

// TestInputValidation tests that variables have proper validation
func TestInputValidation(t *testing.T) {
	// Check for variable validation blocks
	cmd := exec.Command("grep", "-r", "validation", "../../variables.tf")
	cmd.Dir = "../../"
	output, err := cmd.CombinedOutput()

	if err != nil || len(output) == 0 {
		t.Error("No input validation found in variables.tf")
	}

	// Check for regex validation
	cmd = exec.Command("grep", "-r", "regex", "../../variables.tf")
	cmd.Dir = "../../"
	output, err = cmd.CombinedOutput()

	if err != nil || len(output) == 0 {
		t.Error("No regex validation found for input variables")
	}
}

// TestErrorHandling tests that error handling is implemented
func TestErrorHandling(t *testing.T) {
	// Check for error handling in null resources
	cmd := exec.Command("grep", "-r", "set -e", "../../modules/kops/")
	cmd.Dir = "../../"
	output, err := cmd.CombinedOutput()

	if err != nil || len(output) == 0 {
		t.Error("No error handling found in kOps module")
	}

	// Check for trap commands
	cmd = exec.Command("grep", "-r", "trap", "../../modules/kops/")
	cmd.Dir = "../../"
	output, err = cmd.CombinedOutput()

	if err != nil || len(output) == 0 {
		t.Error("No trap commands found for error handling")
	}
}

// TestModuleDependencies tests that module dependencies are properly defined
func TestModuleDependencies(t *testing.T) {
	// Check for depends_on in main.tf
	cmd := exec.Command("grep", "-r", "depends_on", "../../main.tf")
	cmd.Dir = "../../"
	output, err := cmd.CombinedOutput()

	if err != nil || len(output) == 0 {
		t.Error("No module dependencies defined in main.tf")
	}
}
