from pydantic import BaseModel, Field


class SubmitQueryRequest(BaseModel):
    query_text: str = Field(min_length=1)


class UploadResponse(BaseModel):
    message: str
    status: str
