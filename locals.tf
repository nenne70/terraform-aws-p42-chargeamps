locals {
  piece_version_parameter_name = "/pal/chargeamps/version"

  piece_version_exists = contains(
    data.aws_ssm_parameters_by_path.chargeamps.names,
    local.piece_version_parameter_name,
  )

  account_id  = data.aws_caller_identity.current.account_id
  domain_name = var.domain_name
  eventbus    = var.eventbus
  api_name    = "PAL - ChargeAmps"

  module_version = "v1.0.0"
  lambda_versions = {
    chargeamps_mgmt          = "v1.0.0"
    chargeamps_worker        = "v1.0.0"
    chargeamps_event_handler = "v1.0.0"
    chargeamps_api           = "v1.0.0"
  }

  poll_worker_timeout    = 120
  history_worker_timeout = 60
  tags = merge(
    var.tags,
    {
      Description           = "PAL - Charge Amps Adapter"
      TerraformModule       = "terraform-aws-p42-chargeamps"
      ModuleVersion         = local.module_version
      TerraformParentModule = lookup(var.tags, "TerraformModule", "n/a")
  })
}
