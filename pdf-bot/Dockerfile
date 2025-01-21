# Use a standard Python image for running FastAPI and Uvicorn
FROM python:3.11-slim

# Create the root folder and set it as the working directory
WORKDIR /app

# Copy requirements.txt to the root folder
COPY requirements.txt .

# Upgrade pip and install dependencies
RUN pip install --upgrade pip \
    && pip install pysqlite3-binary \
    && pip install -r requirements.txt --upgrade

# Copy the entire src folder to /app/src
COPY src /app/src

# Expose port for FastAPI to run
EXPOSE 8000

# Set IS_USING_IMAGE_RUNTIME Environment Variable
ENV IS_USING_IMAGE_RUNTIME=True

# Define the Lambda function handler for uvicorn (FastAPI)
CMD ["uvicorn", "src.app_api_handler:app", "--host", "0.0.0.0", "--port", "8000"]
