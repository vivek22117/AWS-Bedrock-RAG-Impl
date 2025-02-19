FROM public.ecr.aws/lambda/python:3.11

RUN yum update -y && \
    yum install -y git wget gcc rustc rustup cargo libxml2-devel libxslt-devel libmagic-dev poppler-utils tesseract-ocr libreoffice pandoc && \
    yum clean all && \
    rm -rf /var/cache/yum

# Required to make SQLlite3 work for Chroma.
RUN pip install pysqlite3-binary

# Copy requirements.txt
COPY requirements.txt ${LAMBDA_TASK_ROOT}

RUN pip install --upgrade pip && \
    pip install --no-cache-dir unstructured[pdf] && \
    pip install --no-cache-dir -r requirements.txt --upgrade

# For local testing
EXPOSE 8000

# Set IS_USING_IMAGE_RUNTIME Environment Variable
ENV IS_USING_IMAGE_RUNTIME=True

# Copy only specific files instead of everything
COPY Dockerfile ${LAMBDA_TASK_ROOT}/
COPY requirements.txt ${LAMBDA_TASK_ROOT}/
COPY populate_database.py ${LAMBDA_TASK_ROOT}/

# Copy only the required Python modules
COPY src/app_api_handler.py ${LAMBDA_TASK_ROOT}/
COPY src/helper.py ${LAMBDA_TASK_ROOT}/
COPY src/query_model.py ${LAMBDA_TASK_ROOT}/
COPY src/rag_processor.py ${LAMBDA_TASK_ROOT}/

# Copy the rag_app directory
COPY src/rag_app ${LAMBDA_TASK_ROOT}/rag_app

# Copy the data directory
COPY src/data/chroma ${LAMBDA_TASK_ROOT}/data/chroma


CMD ["app_api_handler.handler"]


