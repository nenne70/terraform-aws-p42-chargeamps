# Firehose data-transformation Lambda for the Charge Amps datalake — derives year/month partition
# fields from `ts` (see datalake/firehose_transform/handler.py for why this is needed and
# datalake.tf for how it's wired in as firehose_transform_lambda_arn).
#
# Deployed straight from source here via archive_file rather than through the artifact-bucket
# pipeline the other Lambdas in this module use (lambdas.tf) — it's small, dependency-free, and
# has no separate lambda-cs-p42-chargeamps-side release cadence to track.
#
# terraform-aws-p42_ddb's firehose submodule grants its own Firehose service role
# lambda:InvokeFunction/GetFunctionConfiguration on firehose_transform_lambda_arn itself (see
# modules/firehose/iam.tf there), so no aws_lambda_permission resource is needed on our side.

locals {
  chargeamps_datalake_transform_function_name = "ChargeAmpsDatalakeTransform"

  # Lambda function ARNs are fully deterministic (account + region + function name, no
  # server-assigned suffix), so this is built as a plain string rather than referenced via
  # aws_lambda_function.chargeamps_datalake_transform[0].arn. terraform-aws-p42_ddb's own ssm.tf
  # conditions an SSM parameter's `count` on this value's nullness
  # (aws_ssm_parameter.ddb_firehose_transform_lambda_arn) — on the apply that first creates this
  # Lambda, the resource's own .arn attribute is "known after apply", and a count that depends on
  # an unknown value is a hard Terraform error ("Invalid count argument"). Passing this
  # statically-built ARN instead sidesteps that entirely, on every apply including the first.
  chargeamps_datalake_transform_lambda_arn = "arn:aws:lambda:${data.aws_region.current.id}:${local.account_id}:function:${local.chargeamps_datalake_transform_function_name}"
}

data "archive_file" "chargeamps_datalake_transform" {
  count = var.enable_data_lake ? 1 : 0

  type        = "zip"
  source_file = "${path.module}/datalake/firehose_transform/handler.py"
  output_path = "${path.module}/.terraform-artifacts/chargeamps-datalake-transform.zip"
}

resource "aws_iam_role" "chargeamps_datalake_transform" {
  count = var.enable_data_lake ? 1 : 0

  name = "ChargeAmpsDatalakeTransformRole"

  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Principal = {
          Service = "lambda.amazonaws.com"
        },
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = local.tags
}

resource "aws_iam_role_policy_attachment" "chargeamps_datalake_transform_logs" {
  count = var.enable_data_lake ? 1 : 0

  role       = aws_iam_role.chargeamps_datalake_transform[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_lambda_function" "chargeamps_datalake_transform" {
  count = var.enable_data_lake ? 1 : 0

  function_name = local.chargeamps_datalake_transform_function_name
  description   = "Derives year/month partition fields from ts for the Charge Amps datalake Firehose stream. See glue.tf."

  role             = aws_iam_role.chargeamps_datalake_transform[0].arn
  handler          = "handler.lambda_handler"
  runtime          = "python3.12"
  architectures    = ["arm64"]
  memory_size      = 128
  timeout          = 60
  filename         = data.archive_file.chargeamps_datalake_transform[0].output_path
  source_code_hash = data.archive_file.chargeamps_datalake_transform[0].output_base64sha256

  tags = merge(
    local.tags,
    {
      # Lambda tag values are restricted to [\p{L}\p{Z}\p{N}_.:/=+\-@]* — no parentheses/commas/
      # etc, unlike most free-text description fields (including this resource's own top-level
      # `description` above, which isn't a tag and has no such restriction).
      Description = "Charge Amps datalake Firehose transform Lambda - derives year and month from ts."
    }
  )
}
