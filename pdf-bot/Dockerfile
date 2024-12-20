# Use AWS Lambda Python 3.11 base image
FROM public.ecr.aws/lambda/python:3.11

# Set the working directory
WORKDIR ${LAMBDA_TASK_ROOT}

# Copy requirements.txt
COPY requirements.txt ./

# Required to make SQLite3 work for Chroma
RUN pip install pysqlite3-binary

# Install the specified packages
RUN pip install --no-cache-dir -r requirements.txt --upgrade

# Expose port 8000 for local testing
EXPOSE 8000

# Set environment variable for runtime identification
ENV IS_USING_IMAGE_RUNTIME=True

# Copy source files to the Lambda task root
COPY src/ ./
COPY src/rag_app ./rag_app
COPY src/data/chroma ./data/chroma

# Set the Lambda entry point
CMD ["rag_processor.handler"]
