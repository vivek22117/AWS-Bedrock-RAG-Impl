module "course_reg_api" {
  depends_on = [
  ]

  source = "../aws-infra/api-gateway"

  environment    = var.environment
  common_tags    = var.common_tags
  component_name = var.component_name

  course_reg_lambda_function_name = module.course_reg_api_processor.lambda_fun_name
  course_reg_lambda_function_uri  = module.course_reg_api_processor.lambda_invoke_arn

  gateway_template_var_config = {}
  gateway_policy_template_doc = var.gateway_policy_template_doc

  alternate_domains = var.alternate_domains
  domain            = var.domain
  acm_cert_arn      = data.terraform_remote_state.dd_sol_rag_acm_cert_arn.outputs.dd_sol_rag_api_acm_cert_arn

  dd_sol_rag_lambda_function_name = module.course_reg_api_processor.lambda_fun_name
  dd_sol_rag_lambda_function_uri = module.course_reg_api_processor.lambda_invoke_arn

  post_pdf_upload_path = "upload-research-doc"
  post_rag_request_path = "submit-rag-request"
}