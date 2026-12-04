# The boundary is set only in an account that publishes it under /iam/permissions-boundaries.
mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }

  mock_data "aws_caller_identity" {
    defaults = { account_id = "123456789012" }
  }
}

mock_provider "archive" {}

variables {
  function_name = "example"
  description   = "This is an example"

  runtime                        = "nodejs24.x"
  handler                        = "index.handler"
  memory_size                    = 128
  timeout                        = 3
  reserved_concurrent_executions = 1

  archive_file = {
    output_path         = "example.zip"
    output_base64sha256 = "47DEQpj8HBSa+/TImW+5JCeuQeRkm5NMpJWZG3hSuFU="
  }

  iam_role_permissions_boundary_name = "example-boundary"
}

run "boundary_where_the_account_publishes_it" {
  command = plan

  override_data {
    target = data.aws_ssm_parameters_by_path.boundary[0]
    values = { names = ["/iam/permissions-boundaries/example-boundary"] }
  }

  assert {
    condition     = endswith(aws_iam_role.this.permissions_boundary, ":policy/example-boundary")
    error_message = "the role should get the boundary its account publishes"
  }
}

run "no_boundary_where_the_account_does_not_publish_it" {
  command = plan

  override_data {
    target = data.aws_ssm_parameters_by_path.boundary[0]
    values = { names = ["/iam/permissions-boundaries/something-else"] }
  }

  assert {
    condition     = aws_iam_role.this.permissions_boundary == null
    error_message = "the role should get no boundary in an account that doesn't publish it"
  }
}

run "no_boundary_when_the_name_is_null" {
  command = plan

  variables {
    iam_role_permissions_boundary_name = null
  }

  assert {
    condition     = aws_iam_role.this.permissions_boundary == null
    error_message = "a null name should set no boundary"
  }
}
