FROM public.ecr.aws/lambda/python:3.11

# Copy requirements.txt
COPY requirements.txt ${LAMBDA_TASK_ROOT}

# Required to make SQLlite3 work for Chroma.
RUN pip install pysqlite3-binary

# Install Tesseract, Poppler, and dependencies
RUN yum update -y && \
    yum install -y \
    yum-utils wget && \
    wget https://dl.fedoraproject.org/pub/epel/epel-release-latest-8.noarch.rpm && \
    yum install -y ./epel-release-latest-8.noarch.rpm && \
    yum install -y \
    mesa-libGL \
    tesseract \
    tesseract-langpack-eng \
    leptonica \
    poppler-utils && \
    yum clean all

# Install the specified Python packages
RUN pip install -r requirements.txt --upgrade

# For local testing
EXPOSE 8000

# Set IS_USING_IMAGE_RUNTIME Environment Variable
ENV IS_USING_IMAGE_RUNTIME=True

# Copy application files
COPY . ${LAMBDA_TASK_ROOT}/
COPY src/ ${LAMBDA_TASK_ROOT}/src/
COPY src/rag_app ${LAMBDA_TASK_ROOT}/src/rag_app
COPY src/data/chroma ${LAMBDA_TASK_ROOT}/src/data/chroma

# Verify installations
RUN tesseract --version && pdftotext -v
