import argparse
import logging
import sys
from pathlib import Path


logger = logging.getLogger(__name__)
logger.setLevel(logging.INFO)

# Allow local execution from repo root by importing modules from ./src.
SRC_DIR = Path(__file__).resolve().parent / "src"
if str(SRC_DIR) not in sys.path:
    sys.path.insert(0, str(SRC_DIR))

from services.document_index_service import populate_data  # noqa: E402


def main() -> None:
    parser = argparse.ArgumentParser(description="Populate Chroma database from S3 docs.")
    parser.add_argument("--reset", action="store_true", help="Clear existing Chroma DB first.")
    args = parser.parse_args()
    populate_data(reset=args.reset)


if __name__ == "__main__":
    main()

