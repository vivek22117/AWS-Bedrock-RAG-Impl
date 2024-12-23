# Use a standard Python image for running FastAPI and Uvicorn
FROM python:3.11-slim

# Copy requirements.txt
COPY requirements.txt ${LAMBDA_TASK_ROOT}

# Copy the `populate_database.py` file to the container root
COPY populate_database.py ${LAMBDA_TASK_ROOT}

# Upgrade pip to the latest version
RUN pip install --upgrade pip

# Required to make SQLlite3 work for Chroma.
RUN pip install pysqlite3-binary

# Install the specified packages
RUN pip install -r requirements.txt --upgrade

# For local testing.
EXPOSE 8000

# Set IS_USING_IMAGE_RUNTIME Environment Variable
ENV IS_USING_IMAGE_RUNTIME=True

# Copy all files in ./src
COPY src/* ${LAMBDA_TASK_ROOT}/src
COPY src/rag_app ${LAMBDA_TASK_ROOT}/rag_app
COPY src/data/chroma ${LAMBDA_TASK_ROOT}/data/chroma

# Define the Lambda function handler
CMD ["uvicorn", "src/rag_app/app_api_handler:app", "--host", "0.0.0.0", "--port", "8000"]
