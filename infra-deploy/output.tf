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
  value = module.rag_api_processor.invoke_url
}

output "execution_arn" {
  value = module.rag_api_processor.execution_arn
}

output "custom_domain_api" {
  value = module.rag_api_processor.custom_domain_api
}

output "user_details_dynamo_db_arn" {
  value = module.rag_user_request_table.dynamo_db_arn
}

output "user_details_dynamo_db_name" {
  value = module.rag_user_request_table.dynamo_db_name
}

output "rest_api_id" {
  value       = module.rag_api_processor.rest_api_id
}
