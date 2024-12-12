##########################################################
#     User session details table  implementation         #
##########################################################
module "rag_user_request_table" {
  source = "../aws-infra/dynamo-db"

  common_tags    = var.common_tags
  component_name = "dd-sol-rag-usr-request"
  environment    = var.environment

  billing_mode                  = "PROVISIONED"
  db_read_capacity              = 2
  db_write_capacity             = 2
  enable_encryption             = false
  enable_point_in_time_recovery = false
  hash_key                      = "requestId"

  attributes = [
    {
      name = "requestId"
      type = "S"
    }
  ]

  ttl_enabled                   = true
  ttl_attribute_name            = "ExpiresAt"
}
