import json
import logging
from typing import Any

from core.time_utils import create_expiry
from models.query import QueryModel
from rag_app.query_rag import query_rag


logger = logging.getLogger(__name__)


def process_worker_event(event: dict[str, Any] | str) -> QueryModel:
    payload = _normalize_event(event)

    if "query_text" not in payload:
        raise ValueError("Missing 'query_text' in event payload.")

    query_item = QueryModel(**payload)
    rag_response = query_rag(query_item.query_text)

    query_item.answer_text = rag_response.response_text
    query_item.sources = rag_response.sources
    query_item.is_complete = True
    query_item.expiry = create_expiry()
    query_item.put_item()

    logger.info("Worker processed query_id=%s", query_item.query_id)
    return query_item


def _normalize_event(event: dict[str, Any] | str) -> dict[str, Any]:
    if isinstance(event, str):
        return json.loads(event)
    if isinstance(event, dict) and isinstance(event.get("body"), str):
        return json.loads(event["body"])
    return event
