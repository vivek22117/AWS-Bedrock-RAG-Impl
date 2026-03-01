import logging

import boto3
import uvicorn
from fastapi import FastAPI, File, HTTPException, UploadFile
from mangum import Mangum

from api.schemas import SubmitQueryRequest, UploadResponse
from core.settings import DEFAULT_REGION, RESEARCH_DOC_S3
from models.query import QueryModel
from services.document_index_service import populate_data
from services.query_service import get_query, submit_query


logger = logging.getLogger(__name__)
logger.setLevel(logging.INFO)

app = FastAPI()
handler = Mangum(app)
s3_client = boto3.client("s3", region_name=DEFAULT_REGION)


@app.get("/")
def index():
    return {"Hello": "World"}


@app.get("/get_query")
def get_query_endpoint(query_id: str) -> str | None:
    query = get_query(query_id)
    if query is None:
        raise HTTPException(status_code=404, detail=f"Query '{query_id}' not found.")
    if query.is_complete:
        return query.answer_text
    return None


@app.post("/upload-research-doc", response_model=UploadResponse)
def upload_doc(file: UploadFile = File(...)):
    if not RESEARCH_DOC_S3:
        raise HTTPException(status_code=500, detail="RESEARCH_DOC_S3 is not configured.")

    try:
        logger.info("Uploading file %s to bucket %s", file.filename, RESEARCH_DOC_S3)
        file_content = file.file.read()
        s3_client.put_object(
            Bucket=RESEARCH_DOC_S3,
            Key=file.filename,
            Body=file_content,
            ContentType=file.content_type,
        )
        populate_data(reset=False)
        return UploadResponse(
            message=f"File '{file.filename}' uploaded successfully.",
            status="success",
        )
    except HTTPException:
        raise
    except Exception as error:
        logger.exception("upload-research-doc failed: %s", error)
        raise HTTPException(status_code=500, detail="Internal Server Error")


@app.post("/submit_query")
def submit_query_endpoint(request: SubmitQueryRequest) -> QueryModel:
    return submit_query(request.query_text)


if __name__ == "__main__":
    uvicorn.run("app_api_handler:app", host="0.0.0.0", port=8000)

