# Base image (adjust for your runtime)
FROM public.ecr.aws/lambda/python:3.9

# Set the LAMBDA_TASK_ROOT as the working directory
ENV LAMBDA_TASK_ROOT=/var/task

# Copy the `src` directory to the container root
COPY src/ ${LAMBDA_TASK_ROOT}/src/

# Copy the `populate_database.py` file to the container root
COPY src/populate_database.py ${LAMBDA_TASK_ROOT}/populate_database.py

# Default command for the Lambda function
CMD ["src/app_api_handler.lambda_handler"]
