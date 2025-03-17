# FastAPI application and Lambda integration
# This file contains the FastAPI app that provides the API for interacting with the system.
# app_api_handler.py
import json
import logging
import os
import boto3
import uvicorn
from fastapi import FastAPI, File, UploadFile, HTTPException
from mangum import Mangum
from pydantic import BaseModel
from populate_database import populate_data
from helper import create_expiry
from query_model import QueryModel
from rag_app.query_rag import query_rag

WORKER_LAMBDA_NAME = os.environ.get("RAG_PROCESSOR_LAMBDA_NAME", None)

# AWS S3 Configuration
# s3_bucket_name = os.environ.get("RESEARCH_DOC_S3")
s3_bucket_name = "prod-dd-sol-rag-data-512283063843-ap-south-1"
s3_region = "ap-south-1"

# Initialize S3 Client
s3_client = boto3.client("s3", region_name=s3_region)

app = FastAPI()
handler = Mangum(app)  # Entry point for AWS Lambda.

# Configure logging
logger = logging.getLogger()
logger.setLevel(logging.INFO)


class SubmitQueryRequest(BaseModel):
    query_text: str


@app.get("/")
def index():
    return {"Hello": "World"}


@app.get("/get_query")
def get_query_endpoint(query_id: str) -> str | None:
    query = QueryModel.get_item(query_id)
    if query.is_complete:
        return query.answer_text
    return None


@app.post("/upload-research-doc")
async def upload_doc(file: UploadFile = File(...)):
    try:
        if not file:
            raise HTTPException(status_code=400, detail="No file provided")

        logging.info(f"Uploading file: {file.filename}, Content-Type: {file.content_type}")

        # Read file content
        file_content = await file.read()
        if not file_content:
            raise HTTPException(status_code=400, detail="Uploaded file is empty")

        # Upload to S3
        s3_client.put_object(
            Bucket=s3_bucket_name,
            Key=file.filename,
            Body=file_content,
            ContentType=file.content_type
        )

        logging.info(f"File '{file.filename}' uploaded successfully to {s3_bucket_name}")
        populate_data()
        return {
            "message": f"File '{file.filename}' uploaded successfully.",
            "status": "success"
        }
    
    except HTTPException as e:
        logging.error(f"HTTP Error: {e.detail}")
        raise e
    
    except Exception as e:
        logging.error(f"Unexpected error: {str(e)}")
        raise HTTPException(status_code=500, detail="Internal Server Error")


@app.post("/submit_query")
def submit_query_endpoint(request: SubmitQueryRequest) -> QueryModel:
    # Create the query item, and put it into the data-base.
    new_query = QueryModel(query_text=request.query_text)

    if WORKER_LAMBDA_NAME:
        # Make an async call to the worker (the RAG/AI app).
        new_query.put_item()
        invoke_worker(new_query)
    else:
        # Make a synchronous call to the worker (the RAG/AI app).
        query_response = query_rag(request.query_text)
        new_query.answer_text = query_response.response_text
        new_query.sources = query_response.sources
        new_query.is_complete = True
        new_query.expiry = create_expiry()
        new_query.put_item()

    return new_query


def invoke_worker(query: QueryModel):
    # Initialize the Lambda client
    lambda_client = boto3.client("lambda")

    # Get the QueryModel as a dictionary.
    payload = query.model_dump()

    # Invoke another Lambda function asynchronously
    response = lambda_client.invoke(
        FunctionName=WORKER_LAMBDA_NAME,
        InvocationType="Event",
        Payload=json.dumps(payload),
    )

    logging.info(f"✅ Worker Lambda invoked: {response}")


if __name__ == "__main__":
    # Run this as a server directly.
    port = 8000
    print(f"Running the FastAPI server on port {port}.")
    uvicorn.run("app_api_handler:app", host="0.0.0.0", port=port)
