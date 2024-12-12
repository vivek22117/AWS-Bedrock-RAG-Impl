####################################################
#          AWS DynamoDB for Daily Tasks            #
####################################################
resource "aws_dynamodb_table" "dynamodb_table" {
  name = "${var.environment}-${var.component_name}-table"

  hash_key     = var.hash_key
  range_key    = var.range_key
  billing_mode = var.billing_mode

  read_capacity  = var.db_read_capacity
  write_capacity = var.db_write_capacity

  server_side_encryption {
    enabled = var.enable_encryption
  }

  point_in_time_recovery {
    enabled = var.enable_point_in_time_recovery
  }

  dynamic "attribute" {
    for_each = var.attributes

    content {
      name = attribute.value.name
      type = attribute.value.type
    }
  }

  ttl {
    attribute_name = var.ttl_attribute_name
    enabled        = var.ttl_enabled
  }

  lifecycle {
    ignore_changes = [tags["CreatedOn"]]
  }

  tags = merge(var.common_tags, tomap({
    "CreatedOn" = timestamp()
    "Name"      = "${var.environment}-${var.component_name}"
  }))
}
