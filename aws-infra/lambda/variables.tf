#####==========================Default Variables================#####
variable "default_region" {
  type    = string
  default = "ap-south-1"
}

variable "environment" {
  type        = string
  description = "Environment to be configured 'dev', 'qa', 'prod'"
}

variable "component_name" {
  type        = string
  description = "Component name for resources"
  default = "dd-sol-rag"
}

#####=============================Application Variables=================#####
variable "description" {
  type        = string
  description = "Lambda description"
}

variable "processor_lambda_handler" {
  type        = string
  description = "Lambda handler name"
}

variable "processor_lambda_memory" {
  type        = string
  description = "Lambda memory size"
}

variable "processor_lambda_timeout" {
  type        = string
  description = "Lambda time out"
}

variable "lambda_runtime" {
  type        = string
  description = "Lambda runtime"
}

variable "lambda_package_s3_bucket" {
  type        = string
  description = "S3 bucket having lambda package"
}

variable "lambda_package_s3_bucket_key" {
  type        = string
  description = "S3 bucket key having lambda package"
}

variable "lambda_sourcecode_hash" {
  type        = string
  description = "Lambda package sourcecode hash"
}

variable "dead_letter_config" {
  description = "The ARN of an SNS topic or SQS queue to notify when an invocation fails."
  type = object({
    target_arn = string
  })
  default = null
}

variable "lambda_env_variables" {
  description = "A map that defines environment variables for the Lambda Function."
  type        = map(string)
  default     = {}
}

variable "tracing_config" {
  type = object({
    mode = string
  })
  default = null
}

variable "vpc_config" {
  type = object({
    security_group_ids = list(string)
    subnet_ids         = list(string)
  })
  default = null
}

variable "log_group_retention_in_days" {
  description = "Specifies the number of days you want to retain log events in the specified log group for VPC flow logs."
  type        = number
}

variable "reserved_concurrent_executions" {
  description = "The amount of reserved concurrent executions for this Lambda Function. A value of 0 disables Lambda Function from being triggered and -1 removes any concurrency limitations. Defaults to Unreserved Concurrency Limits -1."
  type        = number
  default     = 0
}

variable "lambda_layers" {
  type    = list(string)
  default = null
}

variable "publish" {
  description = "Whether to publish creation/change as new Lambda Function Version."
  type        = bool
  default     = false
}

variable "has_api_gateway_integration" {
  type        = bool
  description = "API Gateway integration flag"
  default     = false
}

variable "lambda_policy_template_doc" {
  type        = string
  description = "AWS IAM policy document doc path"
}

variable "template_var_config" {
  type        = map(string)
  description = "Variables defined to configure policy template placeholder"
}

variable "dd_sol_rag_data_bucket" {
  type = string
  description = "S3 bucket for users pdf files"
}

#####============================DynamoDB Table Variables========================================#####
variable "candidate_details_dynamodb_arn" {
  type        = string
  description = "user details dynamoDB table arn"
  default     = null
}

variable "otp_session_dynamodb_table_arn" {
  type        = string
  description = "user session details dynamoDB table arn"
  default     = null
}

#####===============Local variables==================#####
variable "common_tags" {
  type = map(string)
  validation {
    condition     = alltrue([for t in ["Owner", "Team", "Env", "Monitoring", "Project", "Terraform", "Org"] : contains(keys(var.common_tags), t)])
    error_message = "Please specify required tags, ['Owner', 'Team', 'Env', 'Monitoring', 'Project', 'Terraform', 'Org']."
  }
}

