# This file initializes and handles the Chroma vector store.


import logging
from langchain_community.vectorstores import Chroma  # Chroma is a vector database.
import shutil  # Provides functions to copy files and directories.
import sys  # Access system-specific parameters and functions.
import os  # Interact with the operating system environment.
from get_embedding_function import get_embedding_function  # Function to generate embeddings for Chroma.

# Configure logging
logger = logging.getLogger()
logger.setLevel(logging.INFO)

# Path to the Chroma database. Can be overridden by the CHROMA_PATH environment variable.
CHROMA_PATH = os.environ.get("CHROMA_PATH", "data/chroma")

# Flag to check if the script is running in an AWS Lambda runtime using a container image.
IS_USING_IMAGE_RUNTIME = bool(os.environ.get("IS_USING_IMAGE_RUNTIME", False))

# Singleton instance of the Chroma database to avoid reinitialization.
CHROMA_DB_INSTANCE = None  


def get_chroma_db():
    """
    Initializes and returns a singleton instance of the Chroma database.
    Ensures the database is only initialized once and handles special runtime environments.
    """
    global CHROMA_DB_INSTANCE  # Access the global ChromaDB instance.

    if not CHROMA_DB_INSTANCE:
        # Special handling for AWS Lambda Python runtime.
        # AWS Lambda may require modifications to use a newer SQLite version.
        if IS_USING_IMAGE_RUNTIME:
            __import__("pysqlite3")  # Dynamically import `pysqlite3` if required.
            sys.modules["sqlite3"] = sys.modules.pop("pysqlite3")  # Replace `sqlite3` with `pysqlite3`.
            copy_chroma_to_tmp()  # Copy Chroma database to a writable temporary path.

        # Initialize the Chroma database instance with persistence and embedding function.
        CHROMA_DB_INSTANCE = Chroma(
            persist_directory=get_runtime_chroma_path(),  # Path to the Chroma database.
            embedding_function=get_embedding_function(),  # Embedding function for vector storage.
        )
        logging.info(f"✅ Init ChromaDB {CHROMA_DB_INSTANCE} from {get_runtime_chroma_path()}")  # Log initialization.

    return CHROMA_DB_INSTANCE  # Return the singleton ChromaDB instance.


def copy_chroma_to_tmp():
    """
    Copies the Chroma database from the persistent directory to a writable temporary directory.
    This is necessary for environments like AWS Lambda with restricted write access.
    """
    dst_chroma_path = get_runtime_chroma_path()  # Get the writable runtime path.

    # Ensure the destination directory exists.
    if not os.path.exists(dst_chroma_path):
        os.makedirs(dst_chroma_path)

    # Check if the temporary path is already populated.
    tmp_contents = os.listdir(dst_chroma_path)
    if len(tmp_contents) == 0:  # If empty, copy the database.
        logging.info(f"Copying ChromaDB from {CHROMA_PATH} to {dst_chroma_path}")  # Log the copy process.
        os.makedirs(dst_chroma_path, exist_ok=True)
        shutil.copytree(CHROMA_PATH, dst_chroma_path, dirs_exist_ok=True)  # Copy database content.
    else:  # If already populated, no need to copy.
        logging.info(f"✅ ChromaDB already exists in {dst_chroma_path}")  # Log that no action is needed.


def get_runtime_chroma_path():
    """
    Returns the runtime path for the Chroma database.
    Adjusts the path based on whether the script is running in an image runtime.
    """
    if IS_USING_IMAGE_RUNTIME:
        return f"/tmp/{CHROMA_PATH}"  # Use a temporary writable path for image runtimes.
    else:
        return CHROMA_PATH  # Use the standard persistent path otherwise.
