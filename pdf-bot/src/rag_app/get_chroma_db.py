import logging
import shutil
import sys
from pathlib import Path

from langchain_community.vectorstores import Chroma

from core.settings import CHROMA_RUNTIME_PATH, CHROMA_SOURCE_PATH, IS_USING_IMAGE_RUNTIME
from rag_app.get_embedding_function import get_embedding_function


logger = logging.getLogger(__name__)

CHROMA_DB_INSTANCE = None


def get_chroma_db():
    """Return singleton Chroma instance using runtime-compatible path."""
    global CHROMA_DB_INSTANCE

    if CHROMA_DB_INSTANCE is not None:
        return CHROMA_DB_INSTANCE

    if IS_USING_IMAGE_RUNTIME:
        _patch_sqlite()
        _copy_chroma_to_runtime_if_needed()

    runtime_path = str(get_runtime_chroma_path())
    CHROMA_DB_INSTANCE = Chroma(
        persist_directory=runtime_path,
        embedding_function=get_embedding_function(),
    )
    logger.info("Initialized Chroma at %s", runtime_path)
    return CHROMA_DB_INSTANCE


def get_runtime_chroma_path() -> Path:
    return CHROMA_RUNTIME_PATH


def _patch_sqlite() -> None:
    __import__("pysqlite3")
    sys.modules["sqlite3"] = sys.modules.pop("pysqlite3")


def _copy_chroma_to_runtime_if_needed() -> None:
    runtime_path = CHROMA_RUNTIME_PATH
    source_path = CHROMA_SOURCE_PATH

    runtime_path.mkdir(parents=True, exist_ok=True)
    if any(runtime_path.iterdir()):
        return

    if source_path.exists():
        shutil.copytree(source_path, runtime_path, dirs_exist_ok=True)
        logger.info("Copied Chroma DB from %s to %s", source_path, runtime_path)
        return

    logger.warning("No source Chroma DB found at %s; starting empty DB.", source_path)

