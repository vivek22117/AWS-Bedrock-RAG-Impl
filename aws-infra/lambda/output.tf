output "lambda_arn" {
  value = aws_lambda_function.lambda_processor.arn
}

output "lambda_invoke_arn" {
  value = aws_lambda_function.lambda_processor.invoke_arn
}

output "lambda_fun_name" {
  value = aws_lambda_function.lambda_processor.id
}