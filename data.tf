data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

# Used to detect an existing Charge Amps deployment before creating resources.
data "aws_ssm_parameters_by_path" "chargeamps" {
  path            = "/pal/chargeamps"
  recursive       = false
  with_decryption = false
}
