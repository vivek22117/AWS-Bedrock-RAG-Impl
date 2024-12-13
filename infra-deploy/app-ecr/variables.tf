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

#####===============Local variables==================#####
variable "common_tags" {
  type = map(string)
  validation {
    condition     = alltrue([for t in ["Owner", "Team", "Env", "Monitoring", "Project", "Terraform", "Org"] : contains(keys(var.common_tags), t)])
    error_message = "Please specify required tags, ['Owner', 'Team', 'Env', 'Monitoring', 'Project', 'Terraform', 'Org']."
  }
}

