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

# Download and install Leptonica from source
RUN wget http://www.leptonica.org/source/leptonica-1.82.0.tar.gz && \
    tar -xzvf leptonica-1.82.0.tar.gz && \
    cd leptonica-1.82.0 && \
    ./configure && \
    make && \
    make install && \
    cd .. && \
    rm -rf leptonica-1.82.0 && \
    rm -f leptonica-1.82.0.tar.gz

# Set environment variables for pkg-config to find Leptonica
ENV PKG_CONFIG_PATH=/usr/local/lib/pkgconfig

# Download and install Tesseract from source
RUN wget https://github.com/tesseract-ocr/tesseract/archive/refs/tags/5.3.0.tar.gz && \
    tar -xzvf 5.3.0.tar.gz && \
    cd tesseract-5.3.0 && \
    ./autogen.sh && \
    ./configure && \
    make && \
    make install && \
    cd .. && \
    rm -rf tesseract-5.3.0 && \
    rm -f 5.3.0.tar.gz

# Download and install Tesseract language data
RUN mkdir -p /usr/local/share/tessdata && \
    wget https://github.com/tesseract-ocr/tessdata/raw/main/eng.traineddata -O /usr/local/share/tessdata/eng.traineddata

# Set TESSDATA_PREFIX environment variable
ENV TESSDATA_PREFIX=/usr/local/share/tessdata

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

# Set the CMD to the Lambda handler function
CMD ["src.rag_processor.handler"]