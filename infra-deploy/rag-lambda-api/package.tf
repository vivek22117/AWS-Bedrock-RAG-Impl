locals {
  # Relative paths change if this configuration is
  lambda_src_path          = "${path.module}/../pdf-bot"
}

##########################################################
# Automatically install dependencies to be packaged      #
##########################################################
data "archive_file" "lambda_source_package" {

  type        = "zip"
  source_dir  = local.lambda_src_path
  output_path = "${path.module}/../pdf-bot/package/lambda_processor.zip"

  excludes = [
    "__pycache__",
    "core/__pycache__",
    "tests"
  ]
}

####################################################
#adding the lambda archive to the defined bucket   #
####################################################
resource "aws_s3_object" "dd_sol_rag_api_package" {
  depends_on = [data.archive_file.lambda_source_package]

  bucket      = data.terraform_remote_state.s3_buckets.outputs.artifactory_s3_name
  key         = "dd-sol-rag/dd-sol-rag-api/package.zip"
  source      = data.archive_file.lambda_source_package.output_path
  source_hash = data.archive_file.lambda_source_package.output_base64sha256
}


