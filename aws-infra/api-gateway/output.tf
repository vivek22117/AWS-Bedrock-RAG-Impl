output "invoke_url" {
  value = aws_api_gateway_deployment.dd_sol_rag_api_deployment.invoke_url
}

output "execution_arn" {
  value = aws_api_gateway_rest_api.dd_sol_rag_rest_api.execution_arn
}

output "custom_domain_api" {
  value = "https://${aws_api_gateway_base_path_mapping.dd_sol_rag_api.domain_name}"
}

output "rest_api_id" {
  value       = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
}
