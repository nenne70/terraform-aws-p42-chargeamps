module "chargeamps" {
  source = "../"

  eventbus        = "playhouse-dev"
  artifact_bucket = "playhouse-artifacts"

  swagger_bucket_name      = "swaggerdevplayhousepiece42com-website"
  controlpanel_bucket_name = "controlpaneldevplayhousepiece42com-website"

  domain_name     = "dev.playhouse.piece42.com"
  domain_id       = "api.dev.playhouse.piece42.com"
  certificate_arn = "arn:aws:acm:eu-west-1:904639296113:certificate/2f49c019-5b38-4c98-8061-2646682e4953"
  issuer          = "https://cognito-idp.eu-west-1.amazonaws.com/eu-west-1_En0pxcazr"
  audience        = "2ih53naeaunk8btb38jlaogk3l"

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
    role_arn = "arn:aws:iam::904639296113:role/TerraformAdministrator"
  }
}

variable "common_tags" {
  type = map(any)
  default = {
    Project   = "ChargeAmps",
    Terraform = "PAL"
  }
}
