import logging
import time
import uuid
from typing import Optional

import boto3
from botocore.exceptions import ClientError
from pydantic import BaseModel, Field

from core.settings import TABLE_NAME
from core.time_utils import create_expiry


logger = logging.getLogger(__name__)


class QueryModel(BaseModel):
    query_id: str = Field(default_factory=lambda: uuid.uuid4().hex)
    create_time: int = Field(default_factory=lambda: int(time.time()))
    query_text: str
    answer_text: Optional[str] = None
    sources: list[str] = Field(default_factory=list)
    is_complete: bool = False
    expiry: int = Field(default_factory=create_expiry)

    @classmethod
    def get_table(cls):
        """Return the DynamoDB table resource for query records."""
        if not TABLE_NAME:
            raise ValueError("TABLE_NAME environment variable is not set.")
        dynamodb = boto3.resource("dynamodb")
        return dynamodb.Table(TABLE_NAME)

    def as_ddb_item(self) -> dict:
        """Convert the model to a DynamoDB-compatible item."""
        item = self.model_dump(exclude_none=True)
        item["requestId"] = item["query_id"]
        return item

    def put_item(self) -> None:
        """Insert or update the current record in DynamoDB."""
        item = self.as_ddb_item()
        try:
            logger.info("Putting item in DynamoDB for query_id=%s", self.query_id)
            QueryModel.get_table().put_item(Item=item)
        except ClientError as error:
            logger.error("DynamoDB put_item failed: %s", error.response["Error"]["Message"])
            raise

    @classmethod
    def get_item(cls, query_id: str) -> Optional["QueryModel"]:
        """Fetch a query record from DynamoDB by requestId."""
        try:
            response = cls.get_table().get_item(Key={"requestId": query_id})
            item = response.get("Item")
            if not item:
                logger.info("No item found for query_id=%s", query_id)
                return None

            item["query_id"] = item.pop("requestId", None)
            return cls(**item)
        except ClientError as error:
            logger.error("DynamoDB get_item failed: %s", error.response["Error"]["Message"])
            return None
