# Use a standard Python image for running FastAPI and Uvicorn
FROM python:3.11-slim

# Create the root folder and set it as the working directory
WORKDIR /app

# Copy requirements.txt to the root folder
COPY requirements.txt /app/

# Copy the `populate_database.py` file to the root folder
COPY populate_database.py /app/

# Upgrade pip to the latest version
RUN pip install --upgrade pip

# Required to make SQLite3 work for Chroma.
RUN pip install pysqlite3-binary

# Install the specified packages from requirements.txt
RUN pip install -r /app/requirements.txt --upgrade

# Create the src folder inside /app and the subdirectories 'data' and 'rag_app'
RUN mkdir -p /app/src/data /app/src/rag_app

# Copy the content of the src/data and src/rag_app directories
COPY src/data /app/src/data
COPY src/rag_app /app/src/rag_app

# Copy the individual Python files inside src (app_api_handler.py, helper.py, query_model.py, rag_processor.py)
COPY src/app_api_handler.py /app/src/app_api_handler.py
COPY src/helper.py /app/src/helper.py
COPY src/query_model.py /app/src/query_model.py
COPY src/rag_processor.py /app/src/rag_processor.py

# Expose port for FastAPI to run
EXPOSE 8000

# Set IS_USING_IMAGE_RUNTIME Environment Variable
ENV IS_USING_IMAGE_RUNTIME=True

# Define the Lambda function handler for uvicorn (FastAPI)
CMD ["uvicorn", "src.app_api_handler:app", "--host", "0.0.0.0", "--port", "8000"]
