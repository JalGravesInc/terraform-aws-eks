package test

import (
	"fmt"
	"os"
	"path"
	"strings"
	"testing"

	"github.com/gruntwork-io/terratest/modules/terraform"
	"gotest.tools/assert"
)

func outputCheck(t assert.TestingT, output string, expectedOutput string) {
	errMessage := fmt.Sprintf("%s does not equal %s", output, expectedOutput)
	assert.Equal(t, output, expectedOutput, errMessage)
}

func partialOutputCheck(t assert.TestingT, output string, partialOutput string) {
	errMessage := fmt.Sprintf("%s does not contain %s", output, partialOutput)
	assert.Assert(t, strings.Contains(output, partialOutput) == true, errMessage)
}

// Test the Terraform module in examples/complete using Terratest.
func TestExamplesComplete(t *testing.T) {
	t.Parallel()

	terraformOptions := &terraform.Options{
		// The path to where our Terraform code is located
		TerraformDir: "../../examples/complete",
		Upgrade:      false,
	}

	// At the end of the test, run `terraform destroy` to clean up any resources that were created
	defer terraform.Destroy(t, terraformOptions)

	// Run `terraform init` and `terraform plan` and fail the test if there are any errors
	terraform.InitAndPlan(t, terraformOptions)

	// Run `terraform output` to get the value of an output variable
	fmt.Print("\nTesting Terraform output\n")
	// asg := terraform.OutputMap(t, terraformOptions, "aws_autoscaling_group")
	// partialOutputCheck(t, asg["arn"], "arn")
	// outputCheck(t, "workers", asg["name"])
}
