data "aws_iam_policy_document" "lambda_role_doc" {
  statement {
    effect = "Allow"
    actions = [
      "sts:AssumeRole",
    ]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda_instance_role" {
  name               = "${var.environment}-${var.component_name}"
  assume_role_policy = data.aws_iam_policy_document.lambda_role_doc.json

  lifecycle {
    ignore_changes = [tags["CreatedOn"]]
  }

  tags = merge(var.common_tags, tomap({
    "CreatedOn" = timestamp()
    "Name"      = "${var.environment}-${var.component_name}"
  }))
}

data "template_file" "lambda_policy_template" {
  template = file("${path.module}/${var.lambda_policy_template_doc}")

  vars = merge(var.template_var_config, {
    urs_request_details_dynamodb_arn = var.urs_request_details_dynamodb_arn,
    course_reg_data_bucket           = var.dd_sol_rag_data_bucket
    aws_region                       = var.default_region
    account_id                       = var.aws_account_id
    env                              = var.environment
  })
}


resource "aws_iam_policy" "lambda_policy" {
  name        = "${var.environment}-${var.component_name}"
  description = "Policy to access AWS resources from lambda"
  path        = "/"
  policy      = data.template_file.lambda_policy_template.rendered

  lifecycle {
    ignore_changes = [tags["CreatedOn"]]
  }

  tags = merge(var.common_tags, tomap({
    "CreatedOn" = timestamp()
    "Name"      = "${var.environment}-${var.component_name}"
  }))
}


resource "aws_iam_role_policy_attachment" "lambda_role_policy_att" {
  policy_arn = aws_iam_policy.lambda_policy.arn
  role       = aws_iam_role.lambda_instance_role.name
}