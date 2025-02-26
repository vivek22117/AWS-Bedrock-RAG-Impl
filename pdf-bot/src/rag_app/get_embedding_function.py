import os
# This function loads and returns the embedding model.
# get_embedding_function.py
from langchain_aws import BedrockEmbeddings

# Get the value of an environment variable
# region = os.environ.get('REGION')
region = 'ap-south-1'
def get_embedding_function():
    # Return the Bedrock embedding function to convert text to vectors
    embeddings = BedrockEmbeddings(region_name=region, model_id='amazon.titan-embed-text-v2:0')
    return embeddings
