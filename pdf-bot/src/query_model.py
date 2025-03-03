import logging
import os
import time
import uuid
from typing import List, Optional
import boto3
from botocore.exceptions import ClientError
from pydantic import BaseModel, Field
from helper import create_expiry

# Set the DynamoDB table name
TABLE_NAME = "prod-dd-sol-rag-usr-request-table"  

# Configure logging
logger = logging.getLogger()
logger.setLevel(logging.INFO)

class QueryModel(BaseModel):
    query_id: str = Field(default_factory=lambda: uuid.uuid4().hex)
    create_time: int = Field(default_factory=lambda: int(time.time()))
    query_text: str
    answer_text: Optional[str] = None
    sources: List[str] = Field(default_factory=list)
    is_complete: bool = False
    expiry: str = create_expiry()

    @classmethod
    def get_table(cls):
        """Returns the DynamoDB table resource."""
    def get_table(cls):
        """Returns the DynamoDB table resource."""
        dynamodb = boto3.resource("dynamodb")
        return dynamodb.Table(TABLE_NAME)

    def as_ddb_item(self):
        """Converts the object to a DynamoDB-compatible item."""
        item = {k: v for k, v in self.dict().items() if v is not None}
        
        # Ensure requestId is present in DynamoDB, mapped from query_id
        item["requestId"] = item["query_id"]  

        return item

    def as_ddb_item(self):
        """Converts the object to a DynamoDB-compatible item."""
        item = {k: v for k, v in self.dict().items() if v is not None}
        
        # Ensure requestId is present in DynamoDB, mapped from query_id
        item["requestId"] = item["query_id"]  

        return item

    def put_item(self):
        """Inserts the item into DynamoDB."""
        """Inserts the item into DynamoDB."""
        item = self.as_ddb_item()
        try:

            logger.info(f"Putting item in DynamoDB: {item}")
            response = QueryModel.get_table().put_item(Item=item)
            logger.info(f"DynamoDB Response: {response}")
        except ClientError as e:
            logger.error("DynamoDB ClientError: %s", e.response["Error"]["Message"])
            raise e

    @classmethod
    def get_item(cls, query_id: str) -> Optional["QueryModel"]:
        """Fetches an item from DynamoDB by query_id (which is stored as requestId)."""
        try:
            response = cls.get_table().get_item(Key={"requestId": query_id})  

            if "Item" in response:
                item = response["Item"]

                # Map requestId back to query_id for consistency in the app
                item["query_id"] = item.pop("requestId", None)  

                return cls(**item)
            else:
                logger.info(f"No item found for query_id: {query_id}")
                return None

        except ClientError as e:
            logger.error("DynamoDB ClientError: %s", e.response["Error"]["Message"])
            return None
