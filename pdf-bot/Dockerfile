FROM public.ecr.aws/lambda/python:3.11

# Copy requirements.txt
COPY requirements.txt ${LAMBDA_TASK_ROOT}

# Required to make SQLlite3 work for Chroma.
RUN pip install pysqlite3-binary

# Install dependencies and build tools
RUN yum update -y && \
    yum install -y \
    mesa-libGL \
    wget \
    gcc-c++ \
    make \
    automake \
    poppler-utils \
    epel-release \
    pkgconfig \
    libjpeg-devel \
    libpng-devel \
    libtiff-devel \
    zlib-devel \
    libcurl-devel && \
    yum groupinstall -y "Development Tools" && \
    yum clean all

# Set environment variables for pkg-config to find Leptonica
ENV PKG_CONFIG_PATH=/usr/local/lib/pkgconfig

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