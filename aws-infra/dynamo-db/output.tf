output "dynamo_db_arn" {
  value = try(aws_dynamodb_table.dynamodb_table.arn, null)
}

output "dynamo_db_name" {
  value = try(aws_dynamodb_table.dynamodb_table.name, null)
}
