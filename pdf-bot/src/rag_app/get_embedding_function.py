import boto3
import os
import logging
from langchain_aws import BedrockEmbeddings

# Configure logging
logging.basicConfig(level=logging.INFO, format="%(asctime)s - %(levelname)s - %(message)s")

# Get region from environment variable or default to 'ap-south-1'
region = os.environ.get("REGION", "ap-south-1")

def get_embedding_function():
    logging.info("Initializing Bedrock embedding function...")

    # Create a Bedrock Runtime client
    session = boto3.Session(region_name=region)
    bedrock_client = session.client("bedrock-runtime", region_name=region)

    logging.info("Successfully created Bedrock Runtime client.")

    embeddings = BedrockEmbeddings(
        client=bedrock_client,
        model_id="amazon.titan-embed-text-v2:0"
    )

    logging.info("Bedrock Embeddings object created successfully.")

    return embeddings
