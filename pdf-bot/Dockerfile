# Base image (use the appropriate runtime for your application)
FROM public.ecr.aws/lambda/python:3.9

# Set the working directory inside the container
ENV LAMBDA_TASK_ROOT=/var/task

# Copy the entire `src` directory to the container
COPY src/ ${LAMBDA_TASK_ROOT}/src/

# Ensure individual files in `src` are accessible in the `src/` directory
COPY src/populate_database.py ${LAMBDA_TASK_ROOT}/src/
COPY src/app_api_handler.py ${LAMBDA_TASK_ROOT}/src/
COPY src/helper.py ${LAMBDA_TASK_ROOT}/src/
COPY src/query_model.py ${LAMBDA_TASK_ROOT}/src/
COPY src/rag_processor.py ${LAMBDA_TASK_ROOT}/src/

# Ensure `rag_app` and its contents are in `src/`
COPY src/rag_app/ ${LAMBDA_TASK_ROOT}/src/rag_app/

# Ensure `data` directory and its contents are in `src/`
COPY src/data/ ${LAMBDA_TASK_ROOT}/src/data/

# Default command for the container (adjust as per your Lambda entry point)
CMD ["app_api_handler.lambda_handler"]
