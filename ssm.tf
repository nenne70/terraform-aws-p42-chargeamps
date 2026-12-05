# Piece version — the deployed version of this Terraform module (piece).
# Convention: every piece stores its version at /pal/{piece-name}/version.
resource "aws_ssm_parameter" "piece_version" {
  name  = local.piece_version_parameter_name
  type  = "String"
  value = local.module_version
  tags  = local.tags
}

# Charge Amps External API key (SecureString, default aws/ssm key) — read by ChargeAmpsConfigLoader. Terraform only
# writes a placeholder; set the real value manually (SSM console or `aws ssm put-parameter --overwrite`).
# ignore_changes keeps a re-apply from overwriting it. The loader rejects the placeholder.
resource "aws_ssm_parameter" "chargeamps_api_key" {
  name  = var.chargeamps_api_key_parameter_name
  type  = "SecureString"
  value = "To be manually added by the user"
  tags  = local.tags

  lifecycle {
    ignore_changes = [value]
  }
}

# Charge Amps External API base URL — read by ChargeAmpsConfigLoader. Seeded from
# var.chargeamps_base_url on first deploy only; the Control Panel's Configuration tab (see
# controlpanel/plugin.js) can change it afterwards without a redeploy — lifecycle.ignore_changes ensures
# a re-apply never resets a value set through the UI.
resource "aws_ssm_parameter" "chargeamps_base_url" {
  name  = var.chargeamps_base_url_parameter_name
  type  = "String"
  value = var.chargeamps_base_url
  tags  = local.tags

  lifecycle {
    ignore_changes = [value]
  }
}

# Retention, in days, that a new login gets. Each login's own retention is changed through the management API.
resource "aws_ssm_parameter" "chargeamps_default_retention_days" {
  name  = var.chargeamps_default_retention_days_parameter_name
  type  = "String"
  value = tostring(var.chargeamps_default_retention_days)
  tags  = local.tags

  lifecycle {
    ignore_changes = [value]
  }
}

# IANA time zone of Charge Amps timestamps that have no UTC offset (and of the session query
# parameters) — read by ChargeAmpsConfigLoader. Unverified against the real API: check the first stored
# sessions against the Charge Amps app and change it here or in the Control Panel if they are off by
# 1-2 hours. Seeded from var.chargeamps_api_time_zone on first deploy only.
resource "aws_ssm_parameter" "chargeamps_api_time_zone" {
  name  = var.chargeamps_api_time_zone_parameter_name
  type  = "String"
  value = var.chargeamps_api_time_zone
  tags  = local.tags

  lifecycle {
    ignore_changes = [value]
  }
}

# Spacing of the synthetic meter readings ChargeAmpsApi makes from sessions (metrics?sessions=true), in
# minutes — read by ChargeAmpsApi (falls back to 15 if missing or invalid). Seeded from
# var.chargeamps_synthetic_metrics_interval_minutes (default 15) on first deploy only; editable in the Control
# Panel afterwards.
resource "aws_ssm_parameter" "chargeamps_synthetic_metrics_interval_minutes" {
  name  = "/pal/chargeamps/synthetic-metrics-interval-minutes"
  type  = "String"
  value = tostring(var.chargeamps_synthetic_metrics_interval_minutes)
  tags  = local.tags

  lifecycle {
    ignore_changes = [value]
  }
}

# Lowest power, in kW, a charger is assumed to deliver in a night session (starts after 22:00, ends by 08:00,
# Europe/Stockholm time) in the synthetic readings and status changes ChargeAmpsApi makes from sessions
# (sessions=true): max(the session's average power, this power) from the start of the session until its energy is
# delivered. Read by ChargeAmpsApi (falls back to 7 if missing or invalid). Seeded from
# var.chargeamps_synthetic_night_charging_power_kw (default 7) on first deploy only; editable in the Control Panel afterwards.
resource "aws_ssm_parameter" "chargeamps_synthetic_night_charging_power_kw" {
  name  = "/pal/chargeamps/synthetic-night-charging-power-kw"
  type  = "String"
  value = tostring(var.chargeamps_synthetic_night_charging_power_kw)
  tags  = local.tags

  lifecycle {
    ignore_changes = [value]
  }
}

# How often ChargeAmpsMgmt polls, in minutes — shown read-only under the Control Panel's Terraformed
# tab. The schedule itself is an EventBridge Scheduler resource (eventbridge.tf), so it is changed
# through var.chargeamps_poll_interval_minutes, not the UI.
resource "aws_ssm_parameter" "chargeamps_poll_interval_minutes" {
  name  = "/pal/chargeamps/poll-interval-minutes"
  type  = "String"
  value = tostring(var.chargeamps_poll_interval_minutes)
  tags  = local.tags
}

# Whether the datalake integration (datalake.tf) is turned on — shown read-only under the Control
# Panel's Terraformed tab. Always reflects the current var.enable_data_lake (no ignore_changes).
resource "aws_ssm_parameter" "chargeamps_data_lake_enabled" {
  name  = "/pal/chargeamps/data-lake-enabled"
  type  = "String"
  value = tostring(var.enable_data_lake)
  tags  = local.tags
}
