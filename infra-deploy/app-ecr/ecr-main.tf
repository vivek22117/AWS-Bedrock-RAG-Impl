####################################################
#        RAG API Module Implementation             #
####################################################
module "rag_api_ecr_resources" {
  source = "../../aws-infra/ecr-infra"

  default_region = var.default_region
  common_tags    = var.common_tags
  environment    = var.environment

  enabled = var.enabled

  max_image_count = var.max_image_count
  repo_name       = var.repo_name
}
