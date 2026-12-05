# Adds datalake capability to the ChargeAmps table/stream (enabled in dynamodb.tf via the same
# var.enable_data_lake flag): terraform-aws-p42_ddb in ADD_LAKE mode wires the table's DynamoDB stream to a
# Kinesis Firehose delivery stream (Parquet conversion via the Glue table in glue.tf), landing in
# var.data_lake_config.bucket_name, partitioned by charge_point_id/year/month (year/month are derived from
# `ts` by datalake_transform.tf's Lambda). Same pattern as terraform-aws-xitapi-ferroamp's datalake.tf.
module "add_data_lake_to_chargeamps" {
  count  = var.enable_data_lake ? 1 : 0
  source = "github.com/piece42/terraform-aws-p42_ddb.git?ref=v0.9.3"
  # source = "../terraform-aws-p42_ddb"

  table_name               = aws_dynamodb_table.chargeamps_ddb.name
  dynamodb_stream_arn      = aws_dynamodb_table.chargeamps_ddb.stream_arn
  artifact_bucket          = var.artifact_bucket
  controlpanel_bucket_name = var.controlpanel_bucket_name
  mode                     = "ADD_LAKE"

  firehose_s3_bucket_name              = var.data_lake_config.bucket_name
  firehose_s3_prefix                   = var.data_lake_config.prefix
  firehose_enable_dynamic_partitioning = true
  firehose_enable_parquet              = true
  firehose_glue_catalog_database_name  = var.data_lake_config.glue_database_name
  firehose_glue_catalog_table_name     = aws_glue_catalog_table.chargeamps_parquet[0].name
  firehose_compression_format          = var.data_lake_config.compression_format
  firehose_transform_lambda_arn        = local.chargeamps_datalake_transform_lambda_arn
  firehose_partition_keys = [
    {
      name = "charge_point_id"
      type = "STRING"
    },
    {
      name = "year"
      type = "STRING"
    },
    {
      name = "month"
      type = "STRING"
    }
  ]
  buffering_interval = var.data_lake_config.buffering_interval

  tags = local.tags

  # firehose_transform_lambda_arn above is a statically built string (see datalake_transform.tf), so
  # Terraform has no implicit dependency on the Lambda; restore the ordering explicitly.
  depends_on = [aws_lambda_function.chargeamps_datalake_transform]
}
