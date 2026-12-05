"""Kinesis Data Firehose data-transformation Lambda for the Charge Amps datalake.

Wired in as datalake_transform.tf's `firehose_transform_lambda_arn` (see datalake.tf). Runs on
each record *after* terraform-aws-p42_ddb's bundled DynamoDB-stream processor has already
flattened the ChargeAmps table's DynamoDB item into plain JSON (e.g. {"id": "CP#2602095338M",
"charge_point_id": "2602095338M", "ts": "2026-10-01T21:00:00.000Z", ...} — see the ChargeAmps item shape
documented in glue.tf) and handed it to Firehose.

Its only job: derive `year` and `month` partition fields from `ts`, since Firehose's dynamic
partitioning can only extract a value that already exists as a top-level field (a plain JQ
`.fieldname` lookup — see terraform-aws-p42_ddb's modules/firehose/locals.tf
`metadata_extraction_query`), and `ts` isn't named "timestamp" or "date" (the two names the
bundled default stream processor is documented to auto-derive year/month/day/hour from), so we
can't rely on that. `charge_point_id` needs no such transform — it's already a top-level field.

See https://docs.aws.amazon.com/firehose/latest/dev/data-transformation.html for the Firehose
Lambda transformation record contract this implements.
"""

import base64
import json

# A record is dropped into the delivery stream's configured S3 error output prefix (not
# retried indefinitely) rather than crashing the whole invocation, so one malformed item
# doesn't block every other record in the batch.
_PROCESSING_FAILED = "ProcessingFailed"
_OK = "Ok"


def lambda_handler(event, context):
    output_records = []

    for record in event["records"]:
        try:
            payload = json.loads(base64.b64decode(record["data"]))
            # Location items (a name) have no charge point to partition on and are not charger data.
            if payload.get("item_type") == "location":
                output_records.append(
                    {"recordId": record["recordId"], "result": "Dropped", "data": record["data"]}
                )
                continue

            ts = payload.get("ts")

            # ts is expected to be an ISO-8601 string, e.g. "2026-10-01T21:00:00.000Z".
            if not isinstance(ts, str) or len(ts) < 7 or ts[4] != "-":
                raise ValueError(f"record {record['recordId']} has no usable 'ts': {ts!r}")

            payload["year"] = ts[0:4]
            payload["month"] = ts[5:7]

            output_records.append(
                {
                    "recordId": record["recordId"],
                    "result": _OK,
                    "data": base64.b64encode(json.dumps(payload).encode("utf-8")).decode(
                        "utf-8"
                    ),
                }
            )
        except Exception:
            # Leave the original (untransformed) data in place for the error-output record so
            # it can be inspected/replayed later.
            output_records.append(
                {
                    "recordId": record["recordId"],
                    "result": _PROCESSING_FAILED,
                    "data": record["data"],
                }
            )

    return {"records": output_records}
