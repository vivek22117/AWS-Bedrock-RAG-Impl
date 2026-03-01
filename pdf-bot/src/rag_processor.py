import logging

from services.worker_service import process_worker_event


logger = logging.getLogger(__name__)
logger.setLevel(logging.INFO)


def handler(event, context):
    logger.info("RAG worker lambda started.")
    logger.info("Event payload type=%s", type(event).__name__)
    process_worker_event(event)

