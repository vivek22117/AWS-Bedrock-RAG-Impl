output "lambda_arn" {
  value = module.rag_api_processor.lambda_arn
}

output "lambda_invoke_arn" {
  value = module.rag_api_processor.lambda_invoke_arn
}


output "lambda_fun_name" {
  value = module.rag_api_processor.lambda_fun_name
}

output "invoke_url" {
  value = module.course_reg_api.invoke_url
}

output "execution_arn" {
  value = module.course_reg_api.execution_arn
}

output "custom_domain_api" {
  value = module.course_reg_api.custom_domain_api
}

output "user_details_dynamo_db_arn" {
  value = module.rag_user_request_table.dynamo_db_arn
}

output "user_details_dynamo_db_name" {
  value = module.rag_user_request_table.dynamo_db_name
}

output "rest_api_id" {
  value       = module.course_reg_api.rest_api_id
}

output "ecr_repository_name" {
  value       = module.rag_api_ecr_resources.ecr_repository_name
  description = "ECR Registry name"
}

output "ecr_registry_id" {
  value       = module.rag_api_ecr_resources.ecr_registry_id
  description = "ECR Registry ID"
}

output "ecr_registry_url" {
  value       = module.rag_api_ecr_resources.ecr_registry_url
  description = "ECR Registry URL"
}

