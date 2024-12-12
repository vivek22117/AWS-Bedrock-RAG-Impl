#####################
# SSL custom domain #
#####################
data "aws_route53_zone" "public" {
  name         = var.domain
  private_zone = false
}

resource "aws_api_gateway_domain_name" "api" {
  domain_name     = var.alternate_domains
  certificate_arn = var.acm_cert_arn
#
#  endpoint_configuration {
#    types = ["REGIONAL"]
#  }
}

resource "aws_api_gateway_base_path_mapping" "dd_sol_rag_api" {
  api_id      = aws_api_gateway_rest_api.dd_sol_rag_rest_api.id
  stage_name  = aws_api_gateway_deployment.dd_sol_rag_api_deployment.stage_name
  domain_name = aws_api_gateway_domain_name.api.domain_name
  base_path = "api"
}

resource "aws_route53_record" "api" {
  name    = aws_api_gateway_domain_name.api.domain_name
  type    = "A"
  zone_id = data.aws_route53_zone.public.zone_id

  alias {
    name                   = aws_api_gateway_domain_name.api.cloudfront_domain_name
    zone_id                = aws_api_gateway_domain_name.api.cloudfront_zone_id
    evaluate_target_health = false
  }
}

