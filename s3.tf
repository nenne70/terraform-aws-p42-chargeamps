# Upload the Charge Amps Control Panel plugin to the Control Panel S3 bucket.
resource "aws_s3_object" "controlpanel_plugin" {
  count = var.controlpanel_bucket_name != "" ? 1 : 0

  bucket       = var.controlpanel_bucket_name
  key          = "plugins/chargeamps/plugin.js"
  source       = "${path.module}/controlpanel/plugin.js"
  content_type = "application/javascript"
  etag         = filemd5("${path.module}/controlpanel/plugin.js")

  tags = local.tags
}
