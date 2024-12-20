FROM public.ecr.aws/lambda/python:3.11

# Copy requirements.txt
COPY requirements.txt ${LAMBDA_TASK_ROOT}

# Required to make SQLite3 work for Chroma
RUN pip install pysqlite3-binary

# Install the specified packages
RUN pip install -r requirements.txt --upgrade

# For local testing
EXPOSE 8000

# Set IS_USING_IMAGE_RUNTIME environment variable
ENV IS_USING_IMAGE_RUNTIME=True

# Copy all files from ./src to the Lambda task root
COPY src/ ${LAMBDA_TASK_ROOT}

# Set the Lambda handler (from rag_processor.py)
CMD ["rag_processor.handler"]
