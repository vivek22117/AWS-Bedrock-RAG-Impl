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


#####============================DynamoDB Table Configs========================================#####
variable "dynamodb_required" {
  type        = bool
  description = "Flag to create dynamoDB table"
  default     = false
}

variable "hash_key" {
  type        = string
  description = "DynamoDB table hash key"
}

variable "range_key" {
  type        = string
  description = "DynamoDB table range key"
  default     = null
}

variable "attributes" {
  description = "List of nested attribute definitions. Only required for hash_key and range_key attributes. Each attribute has two properties: name - (Required) The name of the attribute, type - (Required) Attribute type, which must be a scalar type: S, N, or B for (S)tring, (N)umber or (B)inary data"
  type        = list(map(string))
  default     = []
}

variable "billing_mode" {
  type        = string
  description = "DynamoDB Billing mode. Can be PROVISIONED or PAY_PER_REQUEST"
  default     = null
}

variable "db_read_capacity" {
  type        = number
  description = "DynamoDB read capacity"
  default     = null
}

variable "db_write_capacity" {
  type        = number
  description = "DynamoDB write capacity"
  default     = null
}

variable "enable_encryption" {
  type        = bool
  description = "Enable DynamoDB server-side encryption"
  default     = null
}

variable "enable_point_in_time_recovery" {
  type        = bool
  description = "Enable DynamoDB point in time recovery"
  default     = null
}

variable "ttl_enabled" {
  type        = bool
  description = "Enable DynamoDB point in time recovery"
  default     = false
}

variable "ttl_attribute_name" {
  type    = string
  default = ""
}

#####===============Local variables==================#####
variable "common_tags" {
  type = map(string)
  validation {
    condition     = alltrue([for t in ["Owner", "Team", "Env", "Monitoring", "Project", "Terraform", "Org"] : contains(keys(var.common_tags), t)])
    error_message = "Please specify required tags, ['Owner', 'Team', 'Env', 'Monitoring', 'Project', 'Terraform', 'Org']."
  }
}