# The logins (one Charge Amps account per PAL location), all in table ChargeAmpsAccounts, written by the Lambdas:
#   - kind ACCOUNT: settings and poll state, no secrets;
#   - kinds CREDENTIALS, TOKENS and APIKEY: KMS ciphertext, encrypted with the key below.
# A separate table from "ChargeAmps" on purpose: that table's stream feeds the data lake and ChargeAmpsApi reads it.

resource "aws_kms_key" "chargeamps_credentials" {
  description             = "Encrypts the Charge Amps credentials, tokens and API keys in ChargeAmpsAccounts."
  enable_key_rotation     = true
  deletion_window_in_days = 30
  tags                    = local.tags
}

# Must match KmsSecretCipher.DefaultKeyAlias in lambda-cs-p42-chargeamps.
resource "aws_kms_alias" "chargeamps_credentials" {
  name          = "alias/pal-chargeamps-credentials"
  target_key_id = aws_kms_key.chargeamps_credentials.key_id
}
