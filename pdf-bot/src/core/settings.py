import os
from pathlib import Path


def _parse_bool(value: str | None) -> bool:
    return str(value).strip().lower() in {"1", "true", "yes", "y", "on"}


BASE_DIR = Path(__file__).resolve().parent.parent
DEFAULT_REGION = os.environ.get("REGION", "ap-south-1")
RESEARCH_DOC_S3 = os.environ.get("RESEARCH_DOC_S3")
TABLE_NAME = os.environ.get("TABLE_NAME")
WORKER_LAMBDA_NAME = os.environ.get("RAG_PROCESSOR_LAMBDA_NAME")
IS_USING_IMAGE_RUNTIME = _parse_bool(os.environ.get("IS_USING_IMAGE_RUNTIME"))

CHROMA_RELATIVE_PATH = Path("data") / "chroma"
CHROMA_SOURCE_PATH = BASE_DIR / CHROMA_RELATIVE_PATH
CHROMA_RUNTIME_PATH = (
    Path("/tmp") / CHROMA_RELATIVE_PATH if IS_USING_IMAGE_RUNTIME else CHROMA_SOURCE_PATH
)

