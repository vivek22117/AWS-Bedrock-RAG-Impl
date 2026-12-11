# AWS-Bedrock-RAG-Impl

A Retrieval-Augmented Generation (RAG) API on AWS. Documents in an S3 bucket are split into chunks, embedded with Amazon Bedrock, and stored in a local [Chroma](https://www.trychroma.com/) vector store. The vector store is built into the Lambda container image. A FastAPI app running on AWS Lambda behind API Gateway takes a question, finds the most relevant chunks, asks a Claude model on Bedrock to answer using only those chunks, and saves the query and answer in DynamoDB.

## Contents

- [Tech stack](#tech-stack)
- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Deploying with Terraform](#deploying-with-terraform)
- [CI/CD pipelines](#cicd-pipelines)

## Tech stack

| Area | What is used |
| --- | --- |
| Language / runtime | Python 3.11 (`public.ecr.aws/lambda/python:3.11` base image) |
| API | FastAPI, served on Lambda through Mangum; Uvicorn for local runs |
| RAG framework | LangChain (`langchain`, `langchain-community`, `langchain-aws`) |
| Vector store | Chroma (`chromadb`), persisted as SQLite files |
| Embeddings | Amazon Bedrock `amazon.titan-embed-text-v2:0` |
| LLM | Amazon Bedrock `anthropic.claude-3-haiku-20240307-v1:0` |
| Document loading | LangChain `S3DirectoryLoader` (uses `unstructured[pdf]`) |
| Persistence | DynamoDB (query/answer records; TTL is configured but does not fire, see [Known limitations](#known-limitations)), S3 (source documents) |
| Infrastructure | Terraform (>= 1.5.7) with an S3 backend and DynamoDB state locking; Docker provider for image build/push to ECR |
| CI/CD | GitHub Actions |
| Default region | `ap-south-1` |

Pinned Python dependencies are in [`pdf-bot/requirements.txt`](pdf-bot/requirements.txt).

## Architecture

```mermaid
flowchart LR
    client["Client"] -->|"POST /submit_query<br/>POST /upload-research-doc"| apigw["API Gateway REST API<br/>(stage = environment)"]
    apigw -->|"AWS_PROXY"| api["API Lambda: ENV-rag-api<br/>FastAPI + Mangum"]

    api -->|"upload-research-doc: put_object"| s3[("S3 research doc bucket")]
    api -->|"RAG_PROCESSOR_LAMBDA_NAME set:<br/>async invoke"| proc["Processor Lambda: ENV-rag-processor"]
    api -->|"RAG_PROCESSOR_LAMBDA_NAME unset:<br/>synchronous call"| rag["query_rag()"]
    proc --> rag

    rag -->|"similarity search, k=3"| chroma[("Chroma vector store<br/>bundled in image, copied to /tmp")]
    rag -->|"embed query"| titan["Bedrock<br/>Titan Text Embeddings v2"]
    rag -->|"answer from context"| claude["Bedrock<br/>Claude 3 Haiku"]

    api -->|"put_item / get_item"| ddb[("DynamoDB<br/>ENV-dd-sol-rag-usr-request-table")]
    proc -->|"put_item"| ddb

    s3 -.->|"populate_database.py<br/>(offline, before image build)"| chroma
```

### Request flow

1. **Submit a query.** `POST /submit_query` with `{"query_text": "..."}` creates a `QueryModel` record. Its `query_id` is a random UUID hex, stored in DynamoDB as `requestId`.
   - If `RAG_PROCESSOR_LAMBDA_NAME` is set (as it is in the deployed API Lambda), the record is saved with `is_complete = false`. The worker Lambda is then invoked asynchronously (`InvocationType="Event"`) with the record as its payload. The worker code in `rag_processor.handler` runs `query_rag` and saves the answer.
   - If it is not set (for example when running locally), `query_rag` runs inline. The completed record (answer, sources, `is_complete = true`) is saved and returned.
2. **RAG.** `query_rag` (`pdf-bot/src/rag_app/query_rag.py`) does three things:
   - It loads the Chroma store, embedding queries with Titan v2.
   - It retrieves the top 3 chunks.
   - It builds the prompt *"Answer the question based only on the following context: … Answer the question based on the above context: {question}"* and calls Claude 3 Haiku through `ChatBedrock`.

   The `sources` returned are the chunk IDs (`<source>:<page>:<chunk index>`). With the S3 loader this is in practice `s3://<bucket>/<key>:None:<index>`.
3. **Poll for the answer.** `GET /get_query?query_id=<id>` returns `answer_text` once the record is complete, and `null` while it is still pending.
4. **Upload a document.** `POST /upload-research-doc` (multipart `file`) writes the file into the S3 bucket named by `RESEARCH_DOC_S3`. Uploading does **not** re-index anything. The vector store only changes when `populate_database.py` is run again and the image is rebuilt.
5. **Expiry.** Each DynamoDB record gets an `expiry` attribute set to 365 days from creation, as a Unix timestamp string. The table's TTL is configured on `expiry`, but because the value is stored as a String rather than a Number, DynamoDB never expires these records (see [Known limitations](#known-limitations)).

### API surface

| Method | Path | In FastAPI | Exposed by API Gateway |
| --- | --- | --- | --- |
| `GET` | `/` | Yes (returns `{"Hello": "World"}`) | No |
| `POST` | `/submit_query` | Yes | Yes |
| `GET` | `/get_query?query_id=...` | Yes | No |
| `POST` | `/upload-research-doc` | Yes | Yes |

API Gateway is deployed with a stage named after the environment. It is also mapped to a custom domain under the base path `api`. A deployed endpoint therefore looks like `https://<custom-domain>/api/submit_query`, or `https://<rest-api-id>.execute-api.<region>.amazonaws.com/<environment>/submit_query`.

## Prerequisites

- Python 3.11.
- AWS credentials with access to:
  - Amazon Bedrock in your region, with model access granted for `amazon.titan-embed-text-v2:0` and `anthropic.claude-3-haiku-20240307-v1:0`.
  - The S3 bucket that holds your source documents.
  - A DynamoDB table with partition key `requestId` (String). `submit_query` always writes to DynamoDB, even locally.
- Docker, only if you want to build the Lambda image.

## Deploying with Terraform

### Stacks and order

Each directory under `infra-deploy/` is a separate Terraform root with its own state. Deploy them in this order, because later stacks read earlier stacks' outputs through `terraform_remote_state`:

| # | Stack | Creates | State key |
| --- | --- | --- | --- |
| 1 | `infra-deploy/app-ecr` | ECR repository (`repo_name`), scan on push, lifecycle policy keeping `max_image_count` images | `state/<env>/dd-sol-rag-ecr/terraform.tfstate` |
| 2 | `infra-deploy/rag-lambda` | Builds `pdf-bot/` with Docker and pushes it to ECR with a timestamp tag. Creates the DynamoDB table `<env>-dd-sol-rag-usr-request-table` (hash key `requestId`, TTL on `expiry` (ineffective, see Known limitations), provisioned 2 RCU/2 WCU), the Lambdas `<env>-rag-processor` and `<env>-rag-api` with IAM roles and log groups, and uploads a source zip to the artifact bucket | `state/<env>/dd-sol-rag/terraform.tfstate` |
| 3 | `infra-deploy/api` | Regional REST API `<env>-rag-api-api` with `POST /submit_query` and `POST /upload-research-doc` (AWS_PROXY to `<env>-rag-api`). Also an `OPTIONS` CORS mock on `/submit_query`, API Gateway CloudWatch logging role, usage plan (burst 500, rate 50), custom domain with base path `api`, and Route 53 `A` alias | `state/<env>/dd-sol-rag-api/terraform.tfstate` |

## CI/CD pipelines

All workflows live in `.github/workflows/`.

| Workflow | Trigger | What it does |
| --- | --- | --- |
| `ecr-infra-pipeline.yml` (ECR Repo Infra Pipeline) | Manual (`workflow_dispatch`) | Runs Terraform in `infra-deploy/app-ecr` for the `env` input: init → validate → plan → apply when the plan has changes (`action=Create`), or destroy (`action=Destroy`) |
| `rag-app-pipeline.yml` (RAG Lambda Resources Pipeline) | Manual | Terraform in `infra-deploy/rag-lambda`: init → validate → plan → apply (`Create`), or destroy (`Destroy`) |
| `rag-api-pipeline.yml` (RAG API Resources Pipeline) | Manual | Terraform in `infra-deploy/api`: init → validate → plan → apply when the plan has changes (`Create`), or destroy (`Destroy`) |
| `release-tag.yml` (New Release with Tag) | PR to `main` closed **and merged** | Bumps the latest semver tag. The bump level comes from a `release:<level>` PR label, defaulting to `minor`, and when no tag exists the bump starts from a baseline of `0.0.1`, so the first release is `0.1.0` by default. Pushes the tag and creates a GitHub release |
| `add-labels.yml` | `pull_request_review` | Adds the `APPROVED` label |
| `remove-labels.yml` | `pull_request` | Removes the `APPROVED` and `DEPLOY` labels |
| `rebase-develop-on-push-to-main.yml` | Push to `main` | Rebases `develop` onto the new `main` head and force-pushes `develop` |

Manual pipeline inputs:

| Input | Default | Notes |
| --- | --- | --- |
| `action` | `Create` | `Create` or `Destroy` |
| `env` | `prod` | Only `ecr-infra-pipeline.yml` uses this input. `rag-app-pipeline.yml` and `rag-api-pipeline.yml` set `environment: 'prod'` at workflow level, so they always target prod |
| `logLevel` | `initiate` | Not used by any step |

All three Terraform pipelines use Terraform `1.5.7` and region `ap-south-1`. They derive the account ID and region with the AWS CLI to build the state bucket name.