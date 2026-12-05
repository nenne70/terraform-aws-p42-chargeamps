# "ChargeAmps" table — matches ChargeAmp42Shared.Clients.ChargeAmpsDdbTable.DefaultTableName in
# lambda-cs-p42-chargeamps. Partition key "id" (e.g. "CP#<charge point id>" or the location id itself, e.g. "loc_…"),
# sort key "profile" (e.g. "SESSION#<start>#<id>", "METER#<ts>#<connector>", "STATUS#<ts>#<connector>").
# See ChargeAmpsDynamoMapper for the full key layout. Charge point registry and latest-state items have
# no "ttl"; everything else expires after the retention of its login, counted from its own time.
#
# Global secondary index PlaceOfUseIndex (matches ChargeAmpsDynamoMapper.PlaceOfUseIndexName): sparse, hash key
# "place_of_use_id" (a "pou_…" id), range key "id", keys only. Only the items that carry a place_of_use_id are in it —
# the charge point items (<location id> / CP#<charge point id>) that have one, set manually for now and later by an
# event; the poller updates those items without touching the attribute. ChargeAmpsApi queries the index to find the
# charge points of a place of use (the charge point id is the "profile" without its "CP#" prefix).
resource "aws_dynamodb_table" "chargeamps_ddb" {
  name         = "ChargeAmps"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"      # e.g. CP#<charge point id>
  range_key    = "profile" # e.g. SESSION#<start>#<session id>

  attribute {
    name = "id"
    type = "S"
  }

  attribute {
    name = "profile"
    type = "S"
  }

  attribute {
    name = "place_of_use_id"
    type = "S"
  }

  global_secondary_index {
    name            = "PlaceOfUseIndex"
    hash_key        = "place_of_use_id"
    range_key       = "id"
    projection_type = "KEYS_ONLY"
  }

  ttl {
    attribute_name = "ttl"
    enabled        = true
  }

  point_in_time_recovery {
    enabled = true
  }

  # Only turned on when the datalake integration (datalake.tf) is enabled — it's the only consumer of
  # this stream. See var.enable_data_lake.
  stream_enabled   = var.enable_data_lake
  stream_view_type = var.enable_data_lake ? "NEW_IMAGE" : null

  tags = merge(
    local.tags,
    {
      Description = "Charge Amps DynamoDB Table. Stores charge points - charging sessions - meter readings and status changes."
  })
}

# Matches ChargeAmpsAccountStore.DefaultTableName and AccountIndexName.
resource "aws_dynamodb_table" "chargeamps_accounts" {
  name         = "ChargeAmpsAccounts"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"   # location id, loc_…
  range_key    = "kind" # ACCOUNT | CREDENTIALS | TOKENS | APIKEY

  attribute {
    name = "id"
    type = "S"
  }

  attribute {
    name = "kind"
    type = "S"
  }

  attribute {
    name = "entity"
    type = "S"
  }

  # Sparse: only the ACCOUNT items have "entity", so listing the logins never reads a secret.
  global_secondary_index {
    name            = "AccountIndex"
    hash_key        = "entity"
    range_key       = "id"
    projection_type = "ALL"
  }

  point_in_time_recovery {
    enabled = true
  }

  deletion_protection_enabled = true

  tags = merge(local.tags, { Description = "Charge Amps logins: registry and KMS-encrypted secrets." })
}