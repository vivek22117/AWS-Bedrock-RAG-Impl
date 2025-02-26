import boto3
import os
from langchain_aws import BedrockEmbeddings

# Get region from environment variable or default to 'ap-south-1'
region = os.environ.get("REGION", "ap-south-1")

def get_embedding_function():
    # Create a Bedrock Runtime client without explicitly creating a session
    session = boto3.Session(region_name=region)
    bedrock_client = session.client("bedrock-runtime", region_name=region)

    embeddings = BedrockEmbeddings(
        client=bedrock_client,
        model_id="amazon.titan-embed-text-v2:0"
    )
    return embeddings
