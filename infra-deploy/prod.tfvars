component_name           = "dd-sol-rag"

enabled   = true
repo_name = "dd-sol-rag"
max_image_count = 5

description              = "Lambda function to process DD-Sol rag impl apis"
processor_lambda_timeout = 90
processor_lambda_memory  = 384
processor_lambda_handler = "app.lambda_handler"
lambda_runtime           = "python3.9"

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

#########################################
#      API Gateway config               #
#########################################
gateway_policy_template_doc     = "policy-doc/gateway-policy.json"
gateway_template_var_config     = {}

domain            = "doubledigit-solutions.com"
alternate_domains = "rag-api.doubledigit-solutions.com"

common_tags = {
  "Owner"      = "DD-Solutions"
  "Team"       = "DevOps Team"
  "Env"        = "prod"
  "Monitoring" = "True"
  "Project"    = "dd-sol-rag"
  "Terraform"  = "True"
  "Org"        = "DD-Solutions"
}

