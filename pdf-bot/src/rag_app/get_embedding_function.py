import boto3
import os
# This function loads and returns the embedding model.
# get_embedding_function.py
from langchain_aws import BedrockEmbeddings

# Get the value of an environment variable
region = os.environ.get('REGION', 'ap-south-1')


def get_embedding_function():
    # Create a session to ensure correct credentials are used
    session = boto3.Session()  # This ensures it uses the IAM role from EC2

    embeddings = BedrockEmbeddings(
        client=session.client("bedrock-runtime", region_name="ap-south-1"),
        model_id="amazon.titan-embed-text-v2:0"
    )
    return embeddings
