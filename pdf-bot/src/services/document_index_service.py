import logging
import shutil
from pathlib import Path

from langchain.schema.document import Document
from langchain_community.document_loaders import S3DirectoryLoader
from langchain_community.vectorstores import Chroma
from langchain_text_splitters import RecursiveCharacterTextSplitter

from core.settings import CHROMA_RUNTIME_PATH, RESEARCH_DOC_S3
from rag_app.get_embedding_function import get_embedding_function


logger = logging.getLogger(__name__)


def populate_data(reset: bool = False) -> None:
    """Load documents from S3, split, and persist chunks in Chroma."""
    if reset:
        logger.info("Clearing Chroma database before population.")
        clear_database()

    documents = load_documents()
    chunks = split_documents(documents)
    add_to_chroma(chunks)


def load_documents() -> list[Document]:
    if not RESEARCH_DOC_S3:
        raise ValueError("RESEARCH_DOC_S3 is not set.")

    bucket, prefix = _parse_s3_source(RESEARCH_DOC_S3)
    logger.info("Loading documents from S3 bucket=%s prefix=%s", bucket, prefix or "<root>")
    document_loader = S3DirectoryLoader(bucket, prefix=prefix)
    documents = document_loader.load()
    logger.info("Loaded %s documents from S3.", len(documents))
    return documents


def split_documents(documents: list[Document]) -> list[Document]:
    text_splitter = RecursiveCharacterTextSplitter(
        chunk_size=600,
        chunk_overlap=120,
        length_function=len,
        is_separator_regex=False,
    )
    chunks = text_splitter.split_documents(documents)
    logger.info("Split documents into %s chunks.", len(chunks))
    return chunks


def add_to_chroma(chunks: list[Document]) -> None:
    if not chunks:
        logger.info("No chunks to add to Chroma.")
        return

    chroma_path = str(CHROMA_RUNTIME_PATH)
    Path(chroma_path).mkdir(parents=True, exist_ok=True)

    db = Chroma(
        persist_directory=chroma_path,
        embedding_function=get_embedding_function(),
    )

    chunks_with_ids = calculate_chunk_ids(chunks)
    existing_items = db.get(include=[])
    existing_ids = set(existing_items.get("ids", []))

    new_chunks = [chunk for chunk in chunks_with_ids if chunk.metadata["id"] not in existing_ids]
    if not new_chunks:
        logger.info("No new documents to add.")
        return

    new_chunk_ids = [chunk.metadata["id"] for chunk in new_chunks]
    logger.info("Adding %s new chunks to Chroma.", len(new_chunks))
    db.add_documents(new_chunks, ids=new_chunk_ids)
    db.persist()


def calculate_chunk_ids(chunks: list[Document]) -> list[Document]:
    last_page_id = None
    current_chunk_index = 0

    for chunk in chunks:
        source = chunk.metadata.get("source")
        page = chunk.metadata.get("page")
        current_page_id = f"{source}:{page}"

        if current_page_id == last_page_id:
            current_chunk_index += 1
        else:
            current_chunk_index = 0

        chunk.metadata["id"] = f"{current_page_id}:{current_chunk_index}"
        last_page_id = current_page_id

    return chunks


def clear_database() -> None:
    chroma_path = CHROMA_RUNTIME_PATH
    if chroma_path.exists():
        shutil.rmtree(chroma_path)
        logger.info("Cleared Chroma DB at %s", chroma_path)
    else:
        logger.info("No Chroma DB found at %s", chroma_path)


def _parse_s3_source(value: str) -> tuple[str, str]:
    clean_value = value.replace("s3://", "").strip("/")
    if "/" not in clean_value:
        return clean_value, ""
    return clean_value.split("/", 1)
