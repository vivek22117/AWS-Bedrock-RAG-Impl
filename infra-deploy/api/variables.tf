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

