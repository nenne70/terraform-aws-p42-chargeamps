module "chargeamps" {
  source = "../"

  eventbus        = "playground-dev"
  artifact_bucket = "p42-playground-artifacts"

  swagger_bucket_name      = "swaggerdevplaygroundpiece42com-website"
  controlpanel_bucket_name = "playground-dev-controlpanel"

  domain_name     = "dev.playground.piece42.com"
  domain_id       = "example-domain-id"
  certificate_arn = "arn:aws:acm:eu-west-1:<account id>:certificate/example"
  issuer          = "https://cognito-idp.eu-west-1.amazonaws.com/example-pool-id"
  audience        = "example-client-id"

  # chargeamps_poll_interval_minutes = 5 # 5, 10 or 15
  # chargeamps_api_time_zone         = "UTC" # verify against the first real data

  # enable_data_lake = true
  # data_lake_config = {
  #   bucket_name = "data-lake-bucket-<account id>"
  # }
}

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0, < 7.0"
    }
  }
}

provider "aws" {
  region = "eu-west-1"

  assume_role {
    role_arn = "arn:aws:iam::<account id>:role/TerraformAdministrator"
  }
}

variable "common_tags" {
  type = map(any)
  default = {
    Project   = "ChargeAmps",
    Terraform = "PAL"
  }
}
