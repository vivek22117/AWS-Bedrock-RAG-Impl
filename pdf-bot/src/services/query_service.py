import json
import logging

import boto3

from core.settings import WORKER_LAMBDA_NAME
from core.time_utils import create_expiry
from models.query import QueryModel
from rag_app.query_rag import query_rag


logger = logging.getLogger(__name__)


def submit_query(query_text: str) -> QueryModel:
    query = QueryModel(query_text=query_text)
    if WORKER_LAMBDA_NAME:
        query.put_item()
        invoke_worker(query)
        return query

    return answer_query_sync(query)


def answer_query_sync(query: QueryModel) -> QueryModel:
    query_response = query_rag(query.query_text)
    query.answer_text = query_response.response_text
    query.sources = query_response.sources
    query.is_complete = True
    query.expiry = create_expiry()
    query.put_item()
    return query


def get_query(query_id: str) -> QueryModel | None:
    return QueryModel.get_item(query_id)


def invoke_worker(query: QueryModel) -> None:
    lambda_client = boto3.client("lambda")
    payload = query.model_dump()
    response = lambda_client.invoke(
        FunctionName=WORKER_LAMBDA_NAME,
        InvocationType="Event",
        Payload=json.dumps(payload),
    )
    logger.info("Worker Lambda invoked. status=%s", response.get("StatusCode"))

