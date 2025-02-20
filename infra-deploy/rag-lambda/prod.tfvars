component_name = "dd-sol-rag"

description              = "Lambda function to process DD-Sol rag impl apis"
processor_lambda_timeout = 90
processor_lambda_memory  = 384
lambda_runtime           = "python3.11"

#############################################
# Lambda event source mapping variable      #
#############################################
log_group_retention_in_days = 30
lambda_policy_template_doc  = "policy-doc/lambda-access-policy.json"

publish                        = false
reserved_concurrent_executions = null
lambda_layers                  = null
dead_letter_config             = null
tracing_config                 = null
vpc_config                     = null


common_tags = {
  "Owner"      = "DD-Solutions"
  "Team"       = "DevOps Team"
  "Env"        = "prod"
  "Monitoring" = "True"
  "Project"    = "dd-sol-rag"
  "Terraform"  = "True"
  "Org"        = "DD-Solutions"
}

