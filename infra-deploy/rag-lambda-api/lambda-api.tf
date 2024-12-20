##########################################################
#        API Gateway module implementation               #
##########################################################
module "rag_api_processor" {
  depends_on = [
    module.rag_api,
    module.rag_api_processor,
    module.rag_user_request_table
  ]
  source = "../../aws-infra/lambda"

  environment = var.environment
  common_tags = var.common_tags

  component_name           = var.component_name
  description              = var.description
  processor_lambda_handler = var.processor_lambda_handler
  processor_lambda_memory  = var.processor_lambda_memory
  processor_lambda_timeout = var.processor_lambda_timeout
  lambda_runtime           = var.lambda_runtime
  lambda_image_uri         = "${data.terraform_remote_state.dd_sol_rag_ecr_image_uri.outputs.ecr_registry_url}:latest"

  lambda_env_variables = {
    ENVIRONMENT               = var.environment
    REGION                    = var.default_region
    LOG_LEVEL                 = "DEBUG"
    TZ                        = "Asia/Kolkata"
    RESEARCH_DOC_S3           = data.terraform_remote_state.s3_buckets.outputs.dd_sol_rag_data_s3_name
    RAG_PROCESSOR_LAMBDA_NAME = module.rag_api_processor.lambda_fun_name
  }

  lambda_package_s3_bucket     = aws_s3_object.dd_sol_rag_api_package.bucket
  lambda_package_s3_bucket_key = aws_s3_object.dd_sol_rag_api_package.key
  lambda_sourcecode_hash       = data.archive_file.lambda_source_package.output_base64sha256

  log_group_retention_in_days = var.log_group_retention_in_days
  lambda_policy_template_doc  = var.lambda_policy_template_doc

  template_var_config = {
    package_s3_bucket = aws_s3_object.dd_sol_rag_api_package.bucket
  }

  lambda_layers                  = var.lambda_layers
  publish                        = var.publish
  vpc_config                     = var.vpc_config
  tracing_config                 = var.tracing_config
  dead_letter_config             = var.dead_letter_config
  reserved_concurrent_executions = var.reserved_concurrent_executions

  dd_sol_rag_data_bucket           = data.terraform_remote_state.s3_buckets.outputs.dd_sol_rag_data_s3_name
  urs_request_details_dynamodb_arn = module.rag_user_request_table.dynamo_db_arn
}

