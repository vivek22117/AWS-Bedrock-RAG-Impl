##########################################################
#        API Gateway module implementation               #
##########################################################
module "course_reg_api_processor" {
  depends_on = [
  ]
  source = "../aws-infra/lambda"

  environment = var.environment
  common_tags = var.common_tags

  component_name           = var.component_name
  description              = var.description
  processor_lambda_handler = var.processor_lambda_handler
  processor_lambda_memory  = var.processor_lambda_memory
  processor_lambda_timeout = var.processor_lambda_timeout
  lambda_runtime           = var.lambda_runtime

  lambda_env_variables = {
    ENVIRONMENT             = var.environment
    REGION                  = var.default_region
    TZ                      = "Asia/Kolkata"
    PINPOINT_APPLICATION_ID = "4ca20362f6e849f2a2ae62338296bc1a"
    BRAND_NAME              = "DD Edu"
    OTP_SESSION_DB          = module.course_reg_otp_login_table.dynamo_db_name
    USER_DETAILS_DB         = module.course_reg_table.dynamo_db_name
    BROCHURE_S3             = "prod-course-reg-data-${data.aws_caller_identity.current.account_id}-${var.default_region}"
  }

  lambda_package_s3_bucket     = aws_s3_object.course_reg_api_package.bucket
  lambda_package_s3_bucket_key = aws_s3_object.course_reg_api_package.key
  lambda_sourcecode_hash       = data.archive_file.lambda_source_package.output_base64sha256

  log_group_retention_in_days = var.log_group_retention_in_days
  lambda_policy_template_doc  = var.lambda_policy_template_doc
  course_reg_data_bucket      = "prod-course-reg-data-${data.aws_caller_identity.current.account_id}-${var.default_region}"

  template_var_config = {
    package_s3_bucket = aws_s3_object.course_reg_api_package.bucket
  }

  lambda_layers                  = var.lambda_layers
  publish                        = var.publish
  vpc_config                     = var.vpc_config
  tracing_config                 = var.tracing_config
  dead_letter_config             = var.dead_letter_config
  reserved_concurrent_executions = var.reserved_concurrent_executions

  candidate_details_dynamodb_arn = module.course_reg_table.dynamo_db_arn
  otp_session_dynamodb_table_arn = module.course_reg_otp_login_table.dynamo_db_arn
  dd_sol_rag_data_bucket         = ""
}
