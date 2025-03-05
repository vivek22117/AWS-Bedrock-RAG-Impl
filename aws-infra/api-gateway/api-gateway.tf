############################################
#     Configure API Gateway Logging        #
############################################
data "aws_iam_policy_document" "dd_sol_rag_role_doc" {
  statement {
    effect = "Allow"
    actions = [
      "sts:AssumeRole",
    ]

    principals {
      type        = "Service"
      identifiers = ["apigateway.amazonaws.com"]
    }
  }
}


resource "aws_iam_role" "dd_sol_rag_api_role" {
  name_prefix        = "${var.environment}-${var.component_name}"
  assume_role_policy = data.aws_iam_policy_document.dd_sol_rag_role_doc.json

  lifecycle {
    ignore_changes = [tags["CreatedOn"]]
  }

  tags = merge(var.common_tags, tomap({
    "CreatedOn" = timestamp()
    "Name"      = "${var.environment}-${var.component_name}-gateway-role"
  }))
}

resource "aws_api_gateway_account" "dd_sol_rag_api_config" {
  cloudwatch_role_arn = aws_iam_role.dd_sol_rag_api_role.arn
}


data "template_file" "dd_sol_rag_api_policy_template" {
  template = file("${path.module}/${var.gateway_policy_template_doc}")

  vars = var.gateway_template_var_config
}

resource "aws_iam_policy" "dd_sol_rag_api_policy" {
  name        = "${var.environment}-${var.component_name}-api-policy"
  description = "Policy to access AWS resources from Api Gateway"
  path        = "/"
  policy      = data.template_file.dd_sol_rag_api_policy_template.rendered

  lifecycle {
    ignore_changes = [tags["CreatedOn"]]
  }

  tags = merge(var.common_tags, tomap({
    "CreatedOn" = timestamp()
    "Name"      = "${var.environment}-${var.component_name}-api-policy"
  }))
}


resource "aws_iam_role_policy_attachment" "dd_sol_rag_api_role_policy_att" {
  policy_arn = aws_iam_policy.dd_sol_rag_api_policy.arn
  role       = aws_iam_role.dd_sol_rag_api_role.name
}

############################################
#             API Gateway REST API         #
############################################
resource "aws_api_gateway_rest_api" "dd_sol_rag_rest_api" {
  # The name of the REST API
  name = "${var.environment}-${var.component_name}-api"

  description = "REST API for DD-Sol rag implementation!"

  endpoint_configuration {
    types = ["REGIONAL"]
  }

  binary_media_types = ["multipart/form-data","application/json"]
}

# Permission to Invoke Lambda function.
resource "aws_lambda_permission" "dd_sol_rag_execution_permission_policy" {
  action        = "lambda:InvokeFunction"
  function_name = var.dd_sol_rag_lambda_function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.dd_sol_rag_rest_api.execution_arn}/*/*"
}

#########################################################################
# API Gateway resource, which is a certain path inside the REST API     #
#########################################################################
resource "aws_api_gateway_resource" "post_dd_sol_rag_api_resource" {
  rest_api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  parent_id   = aws_api_gateway_rest_api.dd_sol_rag_rest_api.root_resource_id

  path_part = var.post_rag_request_path
}


#################################################################
# HTTP POST method to a API Gateway resource (REST endpoint)    #
#################################################################
resource "aws_api_gateway_method" "dd_sol_rag_api_method_POST" {
  rest_api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  resource_id = aws_api_gateway_resource.post_dd_sol_rag_api_resource.id

  http_method   = "POST"
  authorization = "NONE"
}

resource "aws_api_gateway_method_settings" "post_dd_sol_rag_enable_logging" {
  rest_api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  stage_name  = aws_api_gateway_deployment.dd_sol_rag_api_deployment.stage_name
  method_path = "${aws_api_gateway_resource.post_dd_sol_rag_api_resource.path_part}/${aws_api_gateway_method.dd_sol_rag_api_method_POST.http_method}"

  settings {
    metrics_enabled    = true
    data_trace_enabled = true
    logging_level      = "INFO"
  }
}


resource "aws_api_gateway_method_response" "post_dd_sol_rag_api_method_response_200" {
  depends_on = [aws_api_gateway_method.dd_sol_rag_api_method_POST]

  rest_api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  resource_id = aws_api_gateway_resource.post_dd_sol_rag_api_resource.id
  http_method = aws_api_gateway_method.dd_sol_rag_api_method_POST.http_method
  status_code = "200"

  response_parameters = {
    "method.response.header.Access-Control-Allow-Origin" = true
  }
}

resource "aws_api_gateway_integration" "dd_sol_rag_api_integration" {
  rest_api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  resource_id = aws_api_gateway_resource.post_dd_sol_rag_api_resource.id
  http_method = aws_api_gateway_method.dd_sol_rag_api_method_POST.http_method

  type                    = "AWS_PROXY"
  integration_http_method = "POST"
  uri                     = var.dd_sol_rag_lambda_function_uri
}

##########################################################
#            POST API for doc Upload                  #
##########################################################
resource "aws_api_gateway_resource" "post_doc_upload_resource" {
  rest_api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  parent_id   = aws_api_gateway_rest_api.dd_sol_rag_rest_api.root_resource_id

  path_part = var.post_pdf_upload_path
}


resource "aws_api_gateway_method" "doc_upload_api_method_POST" {
  rest_api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  resource_id = aws_api_gateway_resource.post_doc_upload_resource.id

  http_method   = "POST"
  authorization = "NONE"
}

resource "aws_api_gateway_method_settings" "post_doc_upload_enable_logging" {
  rest_api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  stage_name  = aws_api_gateway_deployment.dd_sol_rag_api_deployment.stage_name
  method_path = "${aws_api_gateway_resource.post_doc_upload_resource.path_part}/${aws_api_gateway_method.doc_upload_api_method_POST.http_method}"

  settings {
    metrics_enabled    = true
    data_trace_enabled = true
    logging_level      = "INFO"
  }
}


resource "aws_api_gateway_method_response" "post_doc_upload_api_method_response_200" {
  depends_on = [aws_api_gateway_method.doc_upload_api_method_POST]

  rest_api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  resource_id = aws_api_gateway_resource.post_doc_upload_resource.id
  http_method = aws_api_gateway_method.doc_upload_api_method_POST.http_method
  status_code = "200"

  response_parameters = {
    "method.response.header.Access-Control-Allow-Origin" = true
  }
}

resource "aws_api_gateway_integration" "doc_upload_api_integration" {
  rest_api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  resource_id = aws_api_gateway_resource.post_doc_upload_resource.id
  http_method = aws_api_gateway_method.doc_upload_api_method_POST.http_method

  type                    = "AWS_PROXY"
  integration_http_method = "POST"
  uri                     = var.dd_sol_rag_lambda_function_uri
}

##########################################################
#            GET API for query                  #
##########################################################
resource "aws_api_gateway_resource" "get_query_resource" {
  rest_api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  parent_id   = aws_api_gateway_rest_api.dd_sol_rag_rest_api.root_resource_id

  path_part = var.get_query_path
}


resource "aws_api_gateway_method" "query_method_GET" {
  rest_api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  resource_id = aws_api_gateway_resource.get_query_resource.id

  http_method   = "GET"
  authorization = "NONE"
}

resource "aws_api_gateway_method_settings" "get_query_enable_logging" {
  rest_api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  stage_name  = aws_api_gateway_deployment.dd_sol_rag_api_deployment.stage_name
  method_path = "${aws_api_gateway_resource.get_query_resource.path_part}/${aws_api_gateway_method.query_method_GET.http_method}"

  settings {
    metrics_enabled    = true
    data_trace_enabled = true
    logging_level      = "INFO"
  }
}


resource "aws_api_gateway_method_response" "get_query_api_method_response_200" {
  depends_on = [aws_api_gateway_method.query_method_GET]

  rest_api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  resource_id = aws_api_gateway_resource.get_query_resource.id
  http_method = aws_api_gateway_method.query_method_GET.http_method
  status_code = "200"

  response_parameters = {
    "method.response.header.Access-Control-Allow-Origin" = true
  }
}

resource "aws_api_gateway_integration" "get_query_api_integration" {
  rest_api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  resource_id = aws_api_gateway_resource.get_query_resource.id
  http_method = aws_api_gateway_method.query_method_GET.http_method

  type                    = "AWS_PROXY"
  integration_http_method = "POST"
  uri                     = var.dd_sol_rag_lambda_function_uri
}


#----------------------------------------------------#
#               Enable CORS                          #
#----------------------------------------------------#
resource "aws_api_gateway_method" "post_options_method" {
  rest_api_id   = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  resource_id   = aws_api_gateway_resource.post_dd_sol_rag_api_resource.id
  http_method   = "OPTIONS"
  authorization = "NONE"
}

resource "aws_api_gateway_method_response" "post_options_200" {
  depends_on = [aws_api_gateway_method.post_options_method]

  rest_api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  resource_id = aws_api_gateway_resource.post_dd_sol_rag_api_resource.id
  http_method = aws_api_gateway_method.post_options_method.http_method
  status_code = "200"

  response_models = {
    "application/json" = "Empty"
  }
  response_parameters = {
    "method.response.header.Access-Control-Allow-Headers" = true,
    "method.response.header.Access-Control-Allow-Methods" = true,
    "method.response.header.Access-Control-Allow-Origin"  = true
  }
}


resource "aws_api_gateway_integration" "post_options_integration" {
  rest_api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  resource_id = aws_api_gateway_resource.post_dd_sol_rag_api_resource.id
  http_method = aws_api_gateway_method.post_options_method.http_method
  type        = "MOCK"

  request_templates = {
    "application/json" = <<EOF
      {
        "statusCode": 200
        }
    EOF

  }
}

resource "aws_api_gateway_integration_response" "post_options_integration_response" {
  rest_api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  resource_id = aws_api_gateway_resource.post_dd_sol_rag_api_resource.id
  http_method = aws_api_gateway_method.post_options_method.http_method
  status_code = aws_api_gateway_method_response.post_options_200.status_code

  response_parameters = {
    "method.response.header.Access-Control-Allow-Headers" = "'Content-Type,X-Amz-Date,Authorization,X-Api-Key,X-Amz-Security-Token'"
    "method.response.header.Access-Control-Allow-Methods" = "'GET,OPTIONS'"
    "method.response.header.Access-Control-Allow-Origin"  = "'*'"
  }
}


####################################
#     API Gateway deployment       #
####################################
resource "aws_api_gateway_deployment" "dd_sol_rag_api_deployment" {
  depends_on = [
    aws_api_gateway_integration.dd_sol_rag_api_integration,
  ]

  rest_api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  stage_name  = var.environment

  triggers = {
    redeployment = sha1(jsonencode([aws_api_gateway_resource.post_dd_sol_rag_api_resource.id, aws_api_gateway_method.dd_sol_rag_api_method_POST.id,
      aws_api_gateway_integration.dd_sol_rag_api_integration.id, aws_lambda_permission.dd_sol_rag_execution_permission_policy.id,
      aws_api_gateway_resource.post_doc_upload_resource.id, aws_api_gateway_method.doc_upload_api_method_POST.id, aws_api_gateway_integration.doc_upload_api_integration.id,
      aws_api_gateway_resource.get_query_resource.id, aws_api_gateway_method.query_method_GET.id, aws_api_gateway_integration.get_query_api_integration.id]))
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_api_gateway_usage_plan" "dd_sol_rag_api_usage_plan" {
  name = "${var.environment}-${var.component_name}"

  description = "Usage plan for DD-Sol rag impl API"
  api_stages {
    api_id = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
    stage  = aws_api_gateway_deployment.dd_sol_rag_api_deployment.stage_name
  }

  throttle_settings {
    burst_limit = 500
    rate_limit  = 50.0
  }
}

