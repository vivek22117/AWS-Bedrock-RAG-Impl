####################################################
# AWS provider configuration                       #
####################################################
provider "aws" {
  region = var.default_region
  #  profile = "default"
}


############################################################
# Terraform configuration block is used to define provider #
############################################################
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">=3.3.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 1.3"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 2.0"
    }
    template = {
      source  = "hashicorp/template"
      version = "~> 2.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "2.2.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "3.0.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 3.0"
    }
    docker = {
      source  = "kreuzwerker/docker"
      version = "3.0.2"
    }
  }
  required_version = ">= 1.5.7"


  backend "s3" {
    #    profile = "default"
    region  = "ap-south-1"
    encrypt = "true"
  }

}

# used for accessing Account ID and ARN
data "aws_caller_identity" "current" {}
data "aws_ecr_authorization_token" "ecr_token" {}

locals {
  ecr_address = format("%v.dkr.ecr.%v.amazonaws.com", data.aws_caller_identity.current.account_id, var.default_region)
}

provider "docker" {
  host = "unix:///var/run/docker.sock"

  registry_auth {
    address  = local.ecr_address
    password = data.aws_ecr_authorization_token.ecr_token.password
    username = data.aws_ecr_authorization_token.ecr_token.user_name
  }
}


