import boto3
import os
import sys
from langchain_aws import BedrockEmbeddings

sys.path.append(os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))
# Now import the logger
from logger_module import logger, log_function_call 

# Get region from environment variable or default to 'ap-south-1'
region = os.environ.get("REGION", "ap-south-1")

@log_function_call
def get_embedding_function():
    logger.info("Initializing Bedrock embedding function...")

    # Create a Bedrock Runtime client
    session = boto3.Session(region_name=region)
    bedrock_client = session.client("bedrock-runtime", region_name=region)

    logger.info("Successfully created Bedrock Runtime client.")

    embeddings = BedrockEmbeddings(
        client=bedrock_client,
        model_id="amazon.titan-embed-text-v2:0"
    )

    logger.info("Bedrock Embeddings object created successfully.")
    return embeddings
