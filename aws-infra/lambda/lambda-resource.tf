##########################################################
# Adding the lambda archive to the defined bucket        #
##########################################################
resource "aws_lambda_function" "lambda_processor" {
  function_name = "${var.environment}-${var.component_name}"
  description   = var.description

  role = aws_iam_role.lambda_instance_role.arn

  package_type = "Image"
  image_uri    = var.lambda_image_uri
  image_config {
    command = var.container_command
  }

  memory_size = var.processor_lambda_memory
  timeout     = var.processor_lambda_timeout

  reserved_concurrent_executions = var.reserved_concurrent_executions
  layers                         = var.lambda_layers
  publish                        = var.publish

  s3_bucket = var.lambda_image_uri == null ? var.lambda_package_s3_bucket : null
  s3_key    = var.lambda_image_uri == null ? var.lambda_package_s3_bucket_key : null

  source_code_hash = var.lambda_image_uri == null ? var.lambda_sourcecode_hash : null

  dynamic "dead_letter_config" {
    for_each = var.dead_letter_config == null ? [] : [var.dead_letter_config]
    content {
      target_arn = dead_letter_config.value.target_arn
    }
  }

  dynamic "environment" {
    for_each = length(keys(var.lambda_env_variables)) == 0 ? [] : [true]
    content {
      variables = merge(var.lambda_env_variables, {})
    }
  }

  dynamic "tracing_config" {
    for_each = var.tracing_config == null ? [] : [var.tracing_config]
    content {
      mode = tracing_config.value.mode
    }
  }

  dynamic "vpc_config" {
    for_each = var.vpc_config == null ? [] : [var.vpc_config]
    content {
      security_group_ids = vpc_config.value.security_group_ids
      subnet_ids         = vpc_config.value.subnet_ids
    }
  }

  lifecycle {
    ignore_changes = [tags["CreatedOn"]]
  }

  tags = merge(var.common_tags, tomap({
    "CreatedOn" = timestamp()
    "Name"      = "${var.environment}-${var.component_name}-processor"
  }))
}

resource "aws_cloudwatch_log_group" "lambda_processor_log_group" {
  name              = "/aws/lambda/${aws_lambda_function.lambda_processor.id}"
  retention_in_days = var.log_group_retention_in_days

  lifecycle {
    ignore_changes = [tags["CreatedOn"]]
  }

  tags = merge(var.common_tags, tomap({
    "CreatedOn" = timestamp()
    "Name"      = "${aws_lambda_function.lambda_processor.id}-lg"
  }))
}