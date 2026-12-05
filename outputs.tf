output "table_name" {
  description = "Name of the DynamoDB table storing Charge Amps charge points, sessions, meter readings and status changes."
  value       = aws_dynamodb_table.chargeamps_ddb.name
}

output "table_arn" {
  description = "ARN of the ChargeAmps DynamoDB table."
  value       = aws_dynamodb_table.chargeamps_ddb.arn
}

output "accounts_table_arn" {
  description = "ARN of the ChargeAmpsAccounts table (login registry and encrypted tokens)."
  value       = aws_dynamodb_table.chargeamps_accounts.arn
}

output "credentials_kms_key_arn" {
  description = "ARN of the KMS key of the credentials and tokens."
  value       = aws_kms_key.chargeamps_credentials.arn
}

output "poll_dlq_url" {
  description = "Dead-letter queue of the polls."
  value       = aws_sqs_queue.poll_dlq.url
}

output "history_dlq_url" {
  description = "Dead-letter queue of the history fetches."
  value       = aws_sqs_queue.history_dlq.url
}

output "mgmt_function_name" {
  description = "Name of the ChargeAmpsMgmt Lambda function."
  value       = module.chargeamps_mgmt_lambda.function_name
}

output "event_handler_function_name" {
  description = "Name of the ChargeAmpsEventHandler Lambda function."
  value       = module.chargeamps_event_handler_lambda.function_name
}

output "api_function_name" {
  description = "Name of the ChargeAmpsApi Lambda function."
  value       = module.chargeamps_api_lambda.function_name
}

output "data_lake_enabled" {
  description = "Whether the datalake integration (see datalake.tf) is turned on."
  value       = var.enable_data_lake
}

output "data_lake_glue_table_name" {
  description = "Name of the Glue Data Catalog table cataloging the Charge Amps datalake data, or null when var.enable_data_lake is false."
  value       = try(aws_glue_catalog_table.chargeamps_parquet[0].name, null)
}

output "data_lake_table_stream_arn" {
  description = "ARN of the ChargeAmps DynamoDB table's stream feeding the datalake, or null when var.enable_data_lake is false."
  value       = var.enable_data_lake ? aws_dynamodb_table.chargeamps_ddb.stream_arn : null
}

output "worker_function_names" {
  description = "Names of the dispatcher, poll worker and history worker."
  value = [
    module.chargeamps_dispatcher_lambda.function_name,
    module.chargeamps_poll_worker_lambda.function_name,
    module.chargeamps_history_worker_lambda.function_name,
  ]
}
