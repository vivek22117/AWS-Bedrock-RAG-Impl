# This file defines the QueryModel class, which manages queries in DynamoDB.
# query_model.py

import logging
import os
import time
import uuid
from typing import List, Optional
from helper import create_expiry
import boto3
from botocore.exceptions import ClientError
from pydantic import BaseModel, Field

# TABLE_NAME = os.environ.get("TABLE_NAME")  # add table name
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
    def get_table(cls: "QueryModel") -> boto3.resource:
        dynamodb = boto3.resource("dynamodb")
        return dynamodb.Table(TABLE_NAME)

    def put_item(self):
        item = self.as_ddb_item()
        try:
<<<<<<< HEAD

=======
            logging.info(f"Item : {item}")
>>>>>>> updated loggers
            response = QueryModel.get_table().put_item(Item=item)
            logging.info(f"Response : {response}")
        except ClientError as e:
            logging.info("ClientError", e.response["Error"]["Message"])
            raise e

    def as_ddb_item(self):
        item = {k: v for k, v in self.dict().items() if v is not None}
        return item

    @classmethod
    def get_item(cls: "QueryModel", query_id: str) -> "QueryModel":
        try:
            response = cls.get_table().get_item(Key={"query_id": query_id})
        except ClientError as e:
            logging.info("ClientError", e.response["Error"]["Message"])
            return None

        if "Item" in response:
            item = response["Item"]
            return cls(**item)
        else:
            return None
