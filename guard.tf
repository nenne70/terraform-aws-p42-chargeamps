# Fails plan when /pal/chargeamps/version already exists outside this state.
# Uses a check block (not terraform_data) so child modules are not deferred until apply.
check "single_chargeamps_instance" {
  assert {
    condition = (
      !local.piece_version_exists
      || try(aws_ssm_parameter.piece_version.id, null) != null
    )
    error_message = <<-EOT
      Only one Charge Amps instance is allowed per AWS account.
      SSM parameter ${local.piece_version_parameter_name} already exists, which indicates Charge Amps is already deployed.
      Use the existing deployment or remove that parameter only if you intend to replace the instance.
    EOT
  }
}
