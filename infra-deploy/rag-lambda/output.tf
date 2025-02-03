output "lambda_arn" {
  value = module.rag_api_processor.lambda_arn
}

output "lambda_invoke_arn" {
  value = module.rag_api_processor.lambda_invoke_arn
}

output "lambda_fun_name" {
  value = module.rag_api_processor.lambda_fun_name
}

output "user_details_dynamo_db_arn" {
  value = module.rag_user_request_table.dynamo_db_arn
}

output "user_details_dynamo_db_name" {
  value = module.rag_user_request_table.dynamo_db_name
}