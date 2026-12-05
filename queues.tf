# The dispatcher queues one message per login and run; history is a separate, slower queue so that it never delays
# the polls.

resource "aws_sqs_queue" "poll_dlq" {
  name                      = "ChargeAmpsPollDlq"
  message_retention_seconds = 1209600
  tags                      = local.tags
}

# A poll older than the interval is of no use: the next run replaces it.
resource "aws_sqs_queue" "poll" {
  name                       = "ChargeAmpsPoll"
  visibility_timeout_seconds = 6 * local.poll_worker_timeout
  message_retention_seconds  = 3600
  redrive_policy             = jsonencode({ deadLetterTargetArn = aws_sqs_queue.poll_dlq.arn, maxReceiveCount = 2 })
  tags                       = local.tags
}

resource "aws_sqs_queue" "history_dlq" {
  name                      = "ChargeAmpsHistoryDlq"
  message_retention_seconds = 1209600
  tags                      = local.tags
}

resource "aws_sqs_queue" "history" {
  name                       = "ChargeAmpsHistory"
  visibility_timeout_seconds = 6 * local.history_worker_timeout
  message_retention_seconds  = 1209600
  redrive_policy             = jsonencode({ deadLetterTargetArn = aws_sqs_queue.history_dlq.arn, maxReceiveCount = 5 })
  tags                       = local.tags
}

# maximum_concurrency is the throttle on the calls to Charge Amps (each worker handles one message at a time).
resource "aws_lambda_event_source_mapping" "poll" {
  event_source_arn = aws_sqs_queue.poll.arn
  function_name    = module.chargeamps_poll_worker_lambda.function_name
  batch_size       = 1

  scaling_config {
    maximum_concurrency = var.chargeamps_poll_worker_concurrency
  }

  depends_on = [aws_iam_role_policy_attachment.chargeamps]
}

resource "aws_lambda_event_source_mapping" "history" {
  event_source_arn = aws_sqs_queue.history.arn
  function_name    = module.chargeamps_history_worker_lambda.function_name
  batch_size       = 1

  scaling_config {
    maximum_concurrency = var.chargeamps_history_worker_concurrency
  }

  depends_on = [aws_iam_role_policy_attachment.chargeamps]
}
