# Glue Data Catalog schema for the Charge Amps datalake table (see datalake.tf), partitioned by
# charge_point_id/year/month. The ChargeAmps DynamoDB table holds several item types (see
# ChargeAmpsDynamoMapper in lambda-cs-p42-chargeamps), so the columns are the union of their
# attributes; `item_type` says which one a row is, and attributes an item doesn't have are null. Filter
# on item_type in queries, e.g. WHERE item_type = 'session'. Example rows (the DynamoDB stream's
# NEW_IMAGE plus the year/month fields datalake_transform.tf's Lambda derives from `ts`):
#
# {"id": "CP#2602095338M", "profile": "SESSION#2026-10-01T21:00:00.000Z#0000000042", "item_type": "session",
#  "charge_point_id": "2602095338M", "location_id": "loc_f19b...", "ts": "2026-10-01T21:00:00.000Z",
#  "session_id": 42, "connector_id": 1, "start_time": "2026-10-01T21:00:00.000Z",
#  "end_time": "2026-10-02T05:00:00.000Z", "total_consumption_kwh": 28.679, "source": "poll", ...}
#
# {"id": "CP#2602095338M", "profile": "METER#2026-10-01T21:05:00.000Z#1", "item_type": "meter_reading",
#  "connector_id": 1, "total_consumption_kwh": 0.6, "charging_power_kw": 7.4, "current_l1": 16.0,
#  "voltage_l1": 231.0, "status": "Charging", "source": "poll", ...}
#
# The Glue database itself (var.data_lake_config.glue_database_name, default "pal_analytics") is not
# created here — same "database must already exist" convention as the Ferroamp piece.
locals {
  chargeamps_glue_columns = [
    # Keys and common attributes (every item)
    { name = "id", type = "string" },
    { name = "profile", type = "string" },
    { name = "item_type", type = "string" }, # chargepoint, chargepoint_info, session, session_event, meter_reading, status_change, state
    { name = "created_at", type = "string" },
    { name = "ts", type = "string" },
    { name = "ttl", type = "bigint" },
    { name = "location_id", type = "string" },
    { name = "connector_id", type = "int" },
    { name = "source", type = "string" }, # poll, management
    # chargepoint
    { name = "name", type = "string" },
    { name = "type", type = "string" },
    { name = "ocpp_version", type = "string" },
    { name = "firmware_version", type = "string" },
    { name = "connector_ids", type = "string" },
    { name = "updated_at", type = "string" },
    # session
    { name = "session_id", type = "int" },
    { name = "start_time", type = "string" },
    { name = "end_time", type = "string" },
    { name = "session_type", type = "string" },
    # session (energy of the session) and meter_reading (energy of the session so far), kWh
    { name = "total_consumption_kwh", type = "double" },
    # meter_reading
    { name = "charging_power_kw", type = "double" },
    { name = "current_l1", type = "double" },
    { name = "current_l2", type = "double" },
    { name = "current_l3", type = "double" },
    { name = "voltage_l1", type = "double" },
    { name = "voltage_l2", type = "double" },
    { name = "voltage_l3", type = "double" },
    # meter_reading, status_change, state
    { name = "status", type = "string" },
    # status_change
    { name = "previous_status", type = "string" },
  ]
}

resource "aws_glue_catalog_table" "chargeamps_parquet" {
  count = var.enable_data_lake ? 1 : 0

  name          = "chargeamps"
  database_name = var.data_lake_config.glue_database_name
  table_type    = "EXTERNAL_TABLE"
  description   = "Charge Amps charge points, charging sessions, meter readings and status changes in parquet format, partitioned by charge_point_id, year and month"

  partition_keys {
    name = "charge_point_id"
    type = "string"
  }

  partition_keys {
    name = "year"
    type = "string"
  }

  partition_keys {
    name = "month"
    type = "string"
  }

  storage_descriptor {
    location      = "s3://${var.data_lake_config.bucket_name}/${var.data_lake_config.prefix}/"
    input_format  = "org.apache.hadoop.hive.ql.io.parquet.MapredParquetInputFormat"
    output_format = "org.apache.hadoop.hive.ql.io.parquet.MapredParquetOutputFormat"

    ser_de_info {
      name                  = "parquet"
      serialization_library = "org.apache.hadoop.hive.ql.io.parquet.serde.ParquetHiveSerDe"

      parameters = {
        "serialization.format" = "1"
      }
    }

    dynamic "columns" {
      for_each = local.chargeamps_glue_columns
      content {
        name = columns.value.name
        type = columns.value.type
      }
    }
  }

  parameters = {
    "classification"     = "parquet"
    "EXTERNAL"           = "TRUE"
    "typeOfData"         = "file"
    "projection.enabled" = "true"

    # charge_point_id projection (injected: values come from the actual S3 paths — charge points are not
    # known ahead of time, unlike year/month below)
    "projection.charge_point_id.type" = "injected"

    # Year projection
    "projection.year.type"  = "integer"
    "projection.year.range" = "2020,2040"

    # Month projection
    "projection.month.type"   = "integer"
    "projection.month.range"  = "1,12"
    "projection.month.digits" = "2"

    # Storage location template
    "storage.location.template" = "s3://${var.data_lake_config.bucket_name}/${var.data_lake_config.prefix}/charge_point_id=$${charge_point_id}/year=$${year}/month=$${month}/"
  }
}
