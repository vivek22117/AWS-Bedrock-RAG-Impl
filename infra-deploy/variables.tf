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
}

#################################
# ECR Variables                 #
#################################
variable "enabled" {
  type        = bool
  description = "True will allow to create ECR"
}

variable "repo_name" {
  type        = string
  description = "ECR repository name"
}

variable "max_image_count" {
  type        = number
  description = "Total number of images allowed in ECR"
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

variable "reserved_concurrent_executions" {
  description = "The amount of reserved concurrent executions for this Lambda Function. A value of 0 disables Lambda Function from being triggered and -1 removes any concurrency limitations. Defaults to Unreserved Concurrency Limits -1."
  type        = number
}

variable "lambda_layers" {
  type = list(string)
}

variable "publish" {
  description = "Whether to publish creation/change as new Lambda Function Version."
  type        = bool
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

variable "lambda_policy_template_doc" {
  type        = string
  description = "AWS IAM policy document doc path"
}

#####============================API Gateway Lambda Integration Flag=====================================#####
variable "has_api_gateway_integration" {
  type        = bool
  description = "API Gateway integration flag"
  default     = false
}


#####============================API Gateway Configs=====================================#####
variable "gateway_policy_template_doc" {
  type        = string
  description = "AWS IAM policy document doc path"
}

variable "gateway_template_var_config" {
  type        = map(string)
  description = "Variables defined to configure policy template placeholder"
}

variable "domain" {
  type        = string
  description = "Domain name registered with AWS Route 53"
}

variable "alternate_domains" {
  type        = string
  description = "Alternate domains name registered with AWS Route 53"
}

#####===============Local variables==================#####
variable "common_tags" {
  type = map(string)
  validation {
    condition     = alltrue([for t in ["Owner", "Team", "Env", "Monitoring", "Project", "Terraform", "Org"] : contains(keys(var.common_tags), t)])
    error_message = "Please specify required tags, ['Owner', 'Team', 'Env', 'Monitoring', 'Project', 'Terraform', 'Org']."
  }
}

