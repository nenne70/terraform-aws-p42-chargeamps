# terraform-aws-p42-chargeamps

Infrastructure for the multitenant Charge Amps piece (`lambda-cs-p42-chargeamps`). One instance per AWS account.

## What it deploys

- Lambdas: `ChargeAmpsMgmt`, `ChargeAmpsDispatcher`, `ChargeAmpsPollWorker`, `ChargeAmpsHistoryWorker`
  (the last three from one `ChargeAmpsWorker` package), `ChargeAmpsEventHandler`, `ChargeAmpsApi`.
- EventBridge Scheduler (dispatcher) and a PAL bus rule (`PlaceOfUseCreated`).
- SQS queues `ChargeAmpsPoll` and `ChargeAmpsHistory`, each with a dead-letter queue.
- DynamoDB `ChargeAmps` (data) and `ChargeAmpsAccounts` (logins, KMS-encrypted tokens).
- KMS key `alias/pal-chargeamps-credentials`. No Secrets Manager.
- SSM parameters under `/pal/chargeamps/`.
- HTTP API `/chargeamps/v1` from `openapi/chargeamps.yaml` (IAM/SigV4). No callbacks API.
- Optional Control Panel plugin and datalake.

## Before applying

The build pipeline (`terraform-github-p42_build`) must have uploaded version v1.0.0 of `ChargeAmpsMgmt`,
`ChargeAmpsWorker`, `ChargeAmpsEventHandler` and `ChargeAmpsApi` to the artifact bucket.

## After the first apply

1. Set the shared API key:
   `aws ssm put-parameter --name /pal/chargeamps/api-key --type SecureString --overwrite --value <key>`
2. Add each login (SigV4): `PUT /management/locations/{locationid}/credentials` with `{"email","password"}`.
3. Optionally set `PUT /management/locations/{locationid}/settings`
   (`enabled`, `fetchHistory`, `historyDays`, `retentionDays`).
4. Check `GET /management/accounts` after one poll interval.

RFID tags are managed live in Charge Amps through
`/management/locations/{locationid}/organisations/{organisationid}/rfids` (list, get, create, revoke). The login needs
the corresponding rights in Charge Amps. See `openapi/chargeamps.yaml`.
5. Compare a stored session with the Charge Amps app. If times are 1-2 hours off, set `/pal/chargeamps/api-time-zone`
   to `Europe/Stockholm`.

## Changing the API key

Save the new value over `/pal/chargeamps/api-key`. No `terraform apply` is needed, and Terraform never overwrites it.
The Lambdas cache the key and read it again when Charge Amps rejects it. A wrong key marks no login as failed; it
raises the `SystemIssueEvent` `ChargeAmpsApiKeyInvalid`.

## Main variables

See `variables.tf` and `examples/example.tf`.

| Variable | Default | Meaning |
|---|---|---|
| `chargeamps_poll_interval_minutes` | 15 | 5, 10 or 15 |
| `chargeamps_default_retention_days` | 90 | Retention of a new login |
| `chargeamps_poll_worker_concurrency` | 20 | Logins polled at once, throttles calls to Charge Amps |
| `chargeamps_history_worker_concurrency` | 2 | History months fetched at once |
| `enable_data_lake` / `data_lake_config` | off | Firehose to Parquet with a Glue table |

## Capacity

With 1,000 logins and 2 chargers each, one run is about 5,000 Charge Amps calls (6 per second at 15 minutes,
17 at 5 minutes). Watch for dropped polls ("the workers are behind") and raise the concurrency if they appear.
This is an estimate and has not been load tested.

## Operations

- No CloudWatch alarms are created. Watch the two dead-letter queues and the Lambda errors.
- Credential parameters are created by the API, not by Terraform. `terraform destroy` leaves them behind.
- `ChargeAmpsAccounts` has deletion protection.
