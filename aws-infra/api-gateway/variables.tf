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
  default     = "dd-sol-rag"
}

##########=========API Paths=================#########
variable "post_rag_request_path" {
  type        = string
  description = "URL path to get reg new user!"
}

variable "post_pdf_upload_path" {
  type        = string
  description = "URL path to get upload resume!"
}

variable "get_query_path" {
  type        = string
  description = "URL path to get upload resume!"
}

#########========================================#############

variable "dd_sol_rag_lambda_function_uri" {
  description = "ARN of the Lambda function for the API Gateway integration"
  type        = string
}

variable "dd_sol_rag_lambda_function_name" {
  description = "Name of the Lambda function for the API Gateway integration"
  type        = string
}

variable "gateway_policy_template_doc" {
  type        = string
  description = "AWS IAM policy document doc path"
}

variable "gateway_template_var_config" {
  type        = map(string)
  description = "Variables defined to configure policy template placeholder"
  default     = null
}

variable "domain" {
  type        = string
  description = "Domain name registered with AWS Route 53"
}

variable "alternate_domains" {
  type        = string
  description = "Alternate domains name registered with AWS Route 53"
}

variable "acm_cert_arn" {
  type        = string
  description = "Alternate domains cert ARN"
}

#####===============Local variables==================#####
variable "common_tags" {
  type = map(string)
  validation {
    condition     = alltrue([for t in ["Owner", "Team", "Env", "Monitoring", "Project", "Terraform", "Org"] : contains(keys(var.common_tags), t)])
    error_message = "Please specify required tags, ['Owner', 'Team', 'Env', 'Monitoring', 'Project', 'Terraform', 'Org']."
  }
}
