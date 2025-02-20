#!/bin/bash

# Set the Hosted Zone Name
HOSTED_ZONE_NAME="doubledigit-solutions.com"

# Fetch the Hosted Zone ID
ZONE_ID=$(aws route53 list-hosted-zones --query "HostedZones[?Name=='$HOSTED_ZONE_NAME.'].Id" --output text)

# Check if the hosted zone exists
if [ -z "$ZONE_ID" ]; then
    echo "Error: Hosted Zone '$HOSTED_ZONE_NAME' not found."
    exit 1
fi

# Trim leading '/hostedzone/' from ID
ZONE_ID_CLEAN=${ZONE_ID//\/hostedzone\//}

echo "Checking Hosted Zone: $ZONE_ID_CLEAN ($HOSTED_ZONE_NAME)"

# Fetch all records and filter using grep
aws route53 list-resource-record-sets --hosted-zone-id "$ZONE_ID_CLEAN" --output text | grep -E '\.cloudfront\.net\.|\.amazonses\.com'
