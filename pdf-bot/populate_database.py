# This file will load, split, and vectorize documents, storing them in Chroma.

import argparse  # For parsing command-line arguments.
import logging
import os
import shutil  # For high-level file operations like deleting directories.

from langchain.schema.document import Document  # Schema for representing documents.
from langchain_community.document_loaders import S3DirectoryLoader  # For loading PDFs from a directory.
from langchain_community.vectorstores import Chroma  # Chroma is used as a vector database.
from langchain_text_splitters import RecursiveCharacterTextSplitter  # For splitting text into manageable chunks.

from rag_app.get_embedding_function import get_embedding_function

logger = logging.getLogger()
logger.setLevel(logging.INFO)

# Paths for the Chroma database and the source data directory.
CHROMA_PATH = "/tmp//var/task/data/chroma"

# Fetch RESEARCH_DOC_S3 from environment variables
DATA_SOURCE_PATH = os.environ.get("RESEARCH_DOC_S3")

def populate_data():
    """
    Main entry point for the script.
    Handles resetting the database, loading documents, splitting them, and adding to Chroma.
    """

    # Parse command-line arguments to check if the database should be reset.
    parser = argparse.ArgumentParser()
    parser.add_argument("--reset", action="store_true", help="Reset the database.")
    args = parser.parse_args()

    # If the --reset flag is passed, clear the database.
    if args.reset:
        logging.info("✨ Clearing Database")  # Notify the user.
        clear_database()

    # Load documents from the source path.
    documents = load_documents()

    # Split the loaded documents into smaller chunks.
    chunks = split_documents(documents)

    # Add the chunks to the Chroma database.
    add_to_chroma(chunks)


def load_documents():
    """
    Loads documents from the source directory using S3DirectoryLoader.
    """
    try:
        # Validate DATA_SOURCE_PATH
        if not DATA_SOURCE_PATH:
            raise ValueError("DATA_SOURCE_PATH is not set. Please check your environment variables.")
        logging.info("loading documents.")
        # Initialize the loader with the source path
        document_loader = S3DirectoryLoader(DATA_SOURCE_PATH)
        logging.info("Loading continued.")
        documents = document_loader.load()

        # Log the number of loaded documents
        logging.info(f"Loaded {len(documents)} documents from {DATA_SOURCE_PATH}.")
        return documents

    except ValueError as ve:
        logging.error(f"ValueError occurred: {ve}")
        raise  # Re-raise the error for visibility

    except Exception as e:
        logging.error(f"An error occurred while loading documents: {e}")
        raise  # Re-raise the error for visibility


def split_documents(documents: list[Document]):
    """
    Splits documents into smaller chunks for better processing and storage in the vector database.
    """
    text_splitter = RecursiveCharacterTextSplitter(
        chunk_size=600,  # Maximum size of each chunk in characters.
        chunk_overlap=120,  # Overlap between chunks to maintain context.
        length_function=len,  # Function to determine chunk length.
        is_separator_regex=False,  # Indicates if the separator is a regex.
    )
    chunks = text_splitter.split_documents(documents)
    logging.info(f"Split documents into {len(chunks)} chunks.")  # Log the number of chunks created.
    return chunks


def add_to_chroma(chunks: list[Document]):
    """
    Adds chunks to the Chroma database, avoiding duplicates.
    """
    # Load the existing Chroma database.
    db = Chroma(
        persist_directory=CHROMA_PATH,  # Path to the database.
        embedding_function=get_embedding_function(),  # Embedding function for vector storage.
    )

    # Assign unique IDs to each chunk.
    chunks_with_ids = calculate_chunk_ids(chunks)

    # Log a sample chunk for debugging.
    logging.debug(f"Sample chunk metadata: {chunks_with_ids[0].metadata}")  # Debug level for detailed info.

    # Get the list of existing document IDs in the database.
    existing_items = db.get(include=[])  # Retrieve all existing items.
    existing_ids = set(existing_items["ids"])  # Extract and store the IDs.
    logging.info(f"Number of existing documents in DB: {len(existing_ids)}")  # Log the count of existing documents.

    # Identify and filter new chunks that are not already in the database.
    new_chunks = []
    for chunk in chunks_with_ids:
        if chunk.metadata["id"] not in existing_ids:  # Check if the chunk ID is not in the database.
            new_chunks.append(chunk)

    # Add the new chunks to the database.
    if len(new_chunks) > 0:
        logging.info(f"👉 Adding {len(new_chunks)} new documents.")  # Log the number of new documents.
        new_chunk_ids = [chunk.metadata["id"] for chunk in new_chunks]  # Get the IDs for the new chunks.
        db.add_documents(new_chunks, ids=new_chunk_ids)  # Add the new chunks to the database.
    else:
        logging.info("✅ No new documents to add.")  # Log if there are no new documents.


def calculate_chunk_ids(chunks):
    """
    Calculates unique IDs for each chunk based on its source, page number, and position within the page.
    """
    last_page_id = None  # Store the ID of the last processed page.
    current_chunk_index = 0  # Index of the current chunk within the page.

    for chunk in chunks:
        source = chunk.metadata.get("source")  # Get the source file name.
        page = chunk.metadata.get("page")  # Get the page number.
        current_page_id = f"{source}:{page}"  # Combine source and page into a page ID.

        # If still on the same page, increment the chunk index; otherwise, reset it.
        if current_page_id == last_page_id:
            current_chunk_index += 1
        else:
            current_chunk_index = 0

        # Create a unique ID for the chunk.
        chunk_id = f"{current_page_id}:{current_chunk_index}"
        last_page_id = current_page_id  # Update the last processed page ID.

        # Assign the ID to the chunk's metadata.
        chunk.metadata["id"] = chunk_id

    logging.debug(f"Assigned unique IDs to {len(chunks)} chunks.")  # Debug level for detailed info.
    return chunks  # Return the chunks with updated IDs.


def clear_database():
    """
    Clears the existing Chroma database by deleting the database directory.
    """
    if os.path.exists(CHROMA_PATH):  # Check if the database directory exists.
        shutil.rmtree(CHROMA_PATH)  # Delete the entire directory and its contents.
        logging.info(f"Database at {CHROMA_PATH} cleared.")  # Log that the database was cleared.
    else:
        logging.warning(f"No database found at {CHROMA_PATH} to clear.")  # Log if no database exists.

# if __name__ == "__main__":
#     main()  # Run the script's main function when executed directly.
