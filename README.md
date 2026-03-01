# AWS Bedrock RAG Implementation

Production-style Retrieval Augmented Generation (RAG) service on AWS using:

- FastAPI + Mangum (Lambda-compatible API)
- Amazon Bedrock (Titan embeddings + Claude generation)
- ChromaDB (vector store)
- DynamoDB (query tracking and async status)
- API Gateway + Terraform + GitHub Actions

## Repository Layout

- `pdf-bot/`: Application image (API lambda + worker lambda code)
- `infra-deploy/app-ecr`: Terraform stack for ECR repository
- `infra-deploy/rag-lambda`: Terraform stack for lambda resources and DynamoDB
- `infra-deploy/api`: Terraform stack for API Gateway + custom domain
- `aws-infra/`: Reusable Terraform modules

## Python Module Layout (`pdf-bot/src`)

- `app_api_handler.py`: Lambda API entrypoint
- `rag_processor.py`: Worker Lambda entrypoint
- `core/`: shared config and utility functions
- `models/`: domain/data models (`QueryModel`)
- `services/`: business logic (query, worker, doc indexing)
- `rag_app/`: Bedrock + Chroma retrieval/generation internals
- `api/`: request/response schemas

Backward-compatible wrappers are kept in:

- `query_model.py`
- `helper.py`
- `populate_database.py`

## API Endpoints

- `POST /upload-research-doc`: upload a document to S3 and re-index vectors
- `POST /submit_query`: submit a query (sync or async worker mode)
- `GET /get_query?query_id=<id>`: fetch completed answer or pending state

## Environment Variables

- `REGION` (default: `ap-south-1`)
- `RESEARCH_DOC_S3` (S3 bucket or `s3://bucket/prefix`)
- `TABLE_NAME` (DynamoDB table for query records)
- `RAG_PROCESSOR_LAMBDA_NAME` (optional async worker lambda name)
- `IS_USING_IMAGE_RUNTIME` (`true` in Lambda container runtime)

## Notes

- Chroma path is runtime-aware: `/tmp/data/chroma` in Lambda image runtime, `src/data/chroma` otherwise.
- GitHub workflows now honor manual `env` input instead of hardcoding `prod`.
- Terraform package path in `infra-deploy/rag-lambda/package.tf` is corrected.

