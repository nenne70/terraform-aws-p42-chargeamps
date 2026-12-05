# The three workers are one package (ChargeAmpsWorker) with a handler each.

module "chargeamps_mgmt_lambda" {
  source = "github.com/piece42/terraform-aws-p42_lambda?ref=v1.2.7"

  function_name  = "ChargeAmpsMgmt"
  artifact_name  = "ChargeAmpsMgmt"
  lambda_package = "ChargeAmpsMgmt.zip"

  handler          = "ChargeAmpsMgmt::ChargeAmpsMgmt.ChargeAmpsMgmtFunction::FunctionHandler"
  lambda_bucket_id = var.artifact_bucket
  lambda_version   = local.lambda_versions["chargeamps_mgmt"]
  memory_size      = 512
  timeout          = 29
  architectures    = ["x86_64"]
  environment_variables = {
    "CHARGEAMPS_API_KEY_MODE" = var.chargeamps_api_key_mode
    "POWERTOOLS_LOG_LEVEL"    = "Information"
    "EVENTBUS_NAME"           = var.eventbus
  }
  tags = merge(local.tags, { Description = "Charge Amps management API: logins, settings, manual refresh." })
}

module "chargeamps_dispatcher_lambda" {
  source = "github.com/piece42/terraform-aws-p42_lambda?ref=v1.2.7"

  function_name  = "ChargeAmpsDispatcher"
  artifact_name  = "ChargeAmpsWorker"
  lambda_package = "ChargeAmpsWorker.zip"

  handler          = "ChargeAmpsWorker::ChargeAmpsWorker.DispatcherFunction::FunctionHandler"
  lambda_bucket_id = var.artifact_bucket
  lambda_version   = local.lambda_versions["chargeamps_worker"]
  memory_size      = 512
  timeout          = 120
  architectures    = ["x86_64"]
  environment_variables = {
    "POWERTOOLS_LOG_LEVEL" = "Information"
    "POLL_QUEUE_URL"       = aws_sqs_queue.poll.url
  }
  tags = merge(local.tags, { Description = "Charge Amps scheduler target: queues one poll per login." })
}

module "chargeamps_poll_worker_lambda" {
  source = "github.com/piece42/terraform-aws-p42_lambda?ref=v1.2.7"

  function_name  = "ChargeAmpsPollWorker"
  artifact_name  = "ChargeAmpsWorker"
  lambda_package = "ChargeAmpsWorker.zip"

  handler          = "ChargeAmpsWorker::ChargeAmpsWorker.PollWorkerFunction::FunctionHandler"
  lambda_bucket_id = var.artifact_bucket
  lambda_version   = local.lambda_versions["chargeamps_worker"]
  memory_size      = 512
  timeout          = local.poll_worker_timeout
  architectures    = ["x86_64"]
  environment_variables = {
    "CHARGEAMPS_API_KEY_MODE" = var.chargeamps_api_key_mode
    "POWERTOOLS_LOG_LEVEL"    = "Information"
    "EVENTBUS_NAME"           = var.eventbus
    "HISTORY_QUEUE_URL"       = aws_sqs_queue.history.url
    "POLL_INTERVAL_MINUTES"   = tostring(var.chargeamps_poll_interval_minutes)
  }
  tags = merge(local.tags, { Description = "Charge Amps poll worker: one login per message." })
}

module "chargeamps_history_worker_lambda" {
  source = "github.com/piece42/terraform-aws-p42_lambda?ref=v1.2.7"

  function_name  = "ChargeAmpsHistoryWorker"
  artifact_name  = "ChargeAmpsWorker"
  lambda_package = "ChargeAmpsWorker.zip"

  handler          = "ChargeAmpsWorker::ChargeAmpsWorker.HistoryWorkerFunction::FunctionHandler"
  lambda_bucket_id = var.artifact_bucket
  lambda_version   = local.lambda_versions["chargeamps_worker"]
  memory_size      = 512
  timeout          = local.history_worker_timeout
  architectures    = ["x86_64"]
  environment_variables = {
    "CHARGEAMPS_API_KEY_MODE" = var.chargeamps_api_key_mode
    "POWERTOOLS_LOG_LEVEL"    = "Information"
  }
  tags = merge(local.tags, { Description = "Charge Amps history worker: one month of one charge point per message." })
}

module "chargeamps_event_handler_lambda" {
  source = "github.com/piece42/terraform-aws-p42_lambda?ref=v1.2.7"

  function_name  = "ChargeAmpsEventHandler"
  artifact_name  = "ChargeAmpsEventHandler"
  lambda_package = "ChargeAmpsEventHandler.zip"

  handler          = "ChargeAmpsEventHandler::ChargeAmpsEventHandler.ChargeAmpsEventHandlerFunction::FunctionHandler"
  lambda_bucket_id = var.artifact_bucket
  lambda_version   = local.lambda_versions["chargeamps_event_handler"]
  memory_size      = 512
  timeout          = 30
  architectures    = ["x86_64"]
  environment_variables = {
    "POWERTOOLS_LOG_LEVEL" = "Information"
    "EVENTBUS_NAME"        = var.eventbus
  }
  tags = merge(local.tags, { Description = "Charge Amps PAL bus event handler." })
}

module "chargeamps_api_lambda" {
  source = "github.com/piece42/terraform-aws-p42_lambda?ref=v1.2.7"

  function_name  = "ChargeAmpsApi"
  artifact_name  = "ChargeAmpsApi"
  lambda_package = "ChargeAmpsApi.zip"

  handler          = "ChargeAmpsApi::ChargeAmpsApi.ChargeAmpsApiFunction::FunctionHandler"
  lambda_bucket_id = var.artifact_bucket
  lambda_version   = local.lambda_versions["chargeamps_api"]
  memory_size      = 384
  timeout          = 29
  architectures    = ["x86_64"]
  environment_variables = {
    "POWERTOOLS_LOG_LEVEL" = "Information"
  }
  tags = merge(local.tags, { Description = "Charge Amps read API." })
}
