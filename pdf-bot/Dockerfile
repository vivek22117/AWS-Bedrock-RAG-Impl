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

# Copy application files
COPY . ${LAMBDA_TASK_ROOT}/
COPY src/ ${LAMBDA_TASK_ROOT}/src/
COPY src/rag_app ${LAMBDA_TASK_ROOT}/src/rag_app
COPY src/data/chroma ${LAMBDA_TASK_ROOT}/src/data/chroma

CMD ["python", -m ,"src.app_api_handler.py"]

