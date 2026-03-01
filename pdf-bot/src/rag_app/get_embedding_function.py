import logging

import boto3
from langchain_aws import BedrockEmbeddings

from core.settings import DEFAULT_REGION


logger = logging.getLogger(__name__)


def get_embedding_function() -> BedrockEmbeddings:
    logger.info("Initializing Bedrock embedding function in region=%s", DEFAULT_REGION)
    session = boto3.Session(region_name=DEFAULT_REGION)
    bedrock_client = session.client("bedrock-runtime", region_name=DEFAULT_REGION)
    return BedrockEmbeddings(
        client=bedrock_client,
        model_id="amazon.titan-embed-text-v2:0",
    )

