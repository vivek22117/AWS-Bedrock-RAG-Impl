# This function loads and returns the embedding model.
# get_embedding_function.py

from langchain_aws import BedrockEmbeddings


def get_embedding_function():
    # Return the Bedrock embedding function to convert text to vectors
    embeddings = BedrockEmbeddings(region_name='ap-south-1')
    return embeddings
