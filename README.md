# AWS-Bedrock-RAG-Impl

A Retrieval-Augmented Generation (RAG) API on AWS. Documents in an S3 bucket are split into chunks, embedded with Amazon Bedrock, and stored in a local [Chroma](https://www.trychroma.com/) vector store. The vector store is built into the Lambda container image. A FastAPI app running on AWS Lambda behind API Gateway takes a question, finds the most relevant chunks, asks a Claude model on Bedrock to answer using only those chunks, and saves the query and answer in DynamoDB.

## Contents

- [Tech stack](#tech-stack)
- [Architecture](#architecture)
- [Repository layout](#repository-layout)
- [Running locally](#running-locally)
- [Deploying with Terraform](#deploying-with-terraform)
- [CI/CD pipelines](#cicd-pipelines)
- [Configuration and environment variables](#configuration-and-environment-variables)
- [Known limitations](#known-limitations)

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

## Repository layout

```text
.
├── pdf-bot/                     # Application (built into the Lambda container image)
│   ├── Dockerfile               # Lambda image, CMD ["app_api_handler.handler"]
│   ├── requirements.txt
│   ├── populate_database.py     # Load docs from S3 -> split -> embed -> write to Chroma
│   └── src/
│       ├── app_api_handler.py   # FastAPI app + Mangum `handler`; runs Uvicorn on :8000 when executed directly
│       ├── rag_processor.py     # Worker Lambda `handler(event, context)` for async queries
│       ├── query_model.py       # Pydantic QueryModel + DynamoDB get/put
│       ├── helper.py            # create_expiry() for the DynamoDB TTL attribute
│       ├── rag_app/
│       │   ├── query_rag.py              # Retrieval + Bedrock Claude call
│       │   ├── get_chroma_db.py          # Chroma singleton; copies DB to /tmp in Lambda
│       │   └── get_embedding_function.py # Bedrock Titan embeddings
│       └── data/
│           ├── chroma/          # Persisted Chroma DB (bundled into the image)
│           └── source/          # Sample source PDF
├── aws-infra/                   # Reusable Terraform modules
│   ├── api-gateway/             # REST API, routes, CORS, logging role, usage plan, custom domain + Route 53 alias
│   ├── dynamo-db/               # Generic DynamoDB table with optional TTL
│   ├── ecr-infra/               # ECR repository, lifecycle policy, repository policy
│   └── lambda/                  # Container-image Lambda, IAM role/policy, log group
├── infra-deploy/                # Terraform root modules (one state per stack per environment)
│   ├── app-ecr/                 # ECR repo for the app image
│   ├── rag-lambda/              # Docker build/push, DynamoDB table, API + processor Lambdas
│   └── api/                     # API Gateway wired to the API Lambda
│       # each has config/{test,qa,prod}-backend-config.config and prod.tfvars
├── data/chroma/chroma.sqlite3   # A Chroma DB at the repo root (not used by the steps below)
├── filter_route53_records.sh    # Lists Route 53 records pointing at *.cloudfront.net / *.amazonses.com
└── .github/workflows/           # CI/CD (see below)
```

## Running locally

### Prerequisites

- Python 3.11.
- AWS credentials with access to:
  - Amazon Bedrock in your region, with model access granted for `amazon.titan-embed-text-v2:0` and `anthropic.claude-3-haiku-20240307-v1:0`.
  - The S3 bucket that holds your source documents.
  - A DynamoDB table with partition key `requestId` (String). `submit_query` always writes to DynamoDB, even locally.
- Docker, only if you want to build the Lambda image.

### Setup

```bash
cd pdf-bot
python3.11 -m venv .venv
source .venv/bin/activate
pip install --upgrade pip
pip install "unstructured[pdf]"   # the Dockerfile installs this too; S3DirectoryLoader needs it
pip install -r requirements.txt
```

The Dockerfile also installs OS packages for `unstructured`: `poppler-utils`, `tesseract-ocr`, `libreoffice`, `pandoc`, `libmagic`, `libxml2`/`libxslt`. Depending on the documents you load, you may need some of them locally too.

Set the environment variables that the code reads:

```bash
export RESEARCH_DOC_S3=<your-research-doc-bucket>   # bucket name, no s3:// prefix
export TABLE_NAME=<your-dynamodb-table>             # partition key: requestId (S)
export REGION=ap-south-1                            # region used for Bedrock embeddings
export AWS_DEFAULT_REGION=ap-south-1                # region used by boto3 defaults (DynamoDB, ChatBedrock)
```

### Populate the vector store from PDFs

`populate_database.py` loads **every object in the `RESEARCH_DOC_S3` bucket** with `S3DirectoryLoader`; it does not read local files. It then does the following:

1. Splits the documents into 600-character chunks with a 120-character overlap.
2. Gives each chunk the ID `<source>:<page>:<index>`. `S3DirectoryLoader` emits one document per object with no `page` metadata, so in practice the ID is `s3://<bucket>/<key>:None:<index>`, with the index counting across the whole file.
3. Embeds the chunks with Titan v2.
4. Adds any chunks not already present to the Chroma DB at `src/data/chroma`. This path is relative to the working directory, so run the script from `pdf-bot/`.

First upload your PDFs to the bucket. You can use `aws s3 cp`, or the `/upload-research-doc` endpoint shown below.

```bash
aws s3 cp ./my-docs/ "s3://${RESEARCH_DOC_S3}/" --recursive
```

The `if __name__ == "__main__": main()` guard at the bottom of `populate_database.py` is commented out. Running `python populate_database.py` therefore does nothing. Call `main()` explicitly instead. `rag_app` lives under `src/`, so put `src` on the path:

```bash
# from pdf-bot/
PYTHONPATH=src python -c "import populate_database; populate_database.main()"

# wipe src/data/chroma first and rebuild from scratch
PYTHONPATH=src python -c "import populate_database; populate_database.main()" --reset
```

The resulting `pdf-bot/src/data/chroma/` is what gets copied into the Lambda image (`COPY src/ ${LAMBDA_TASK_ROOT}/`). Re-run this step and redeploy the image whenever the documents change.

### Run the API and query it

`get_chroma_db.py` reads the store from `./data/chroma` relative to the working directory, so start the server from `pdf-bot/src`. Leave `RAG_PROCESSOR_LAMBDA_NAME` unset so that queries are answered synchronously. Leave `IS_USING_IMAGE_RUNTIME` unset too: any non-empty value switches on the Lambda `/tmp` copy and `pysqlite3` behaviour.

```bash
cd pdf-bot/src
python app_api_handler.py          # Uvicorn on http://0.0.0.0:8000
```

```bash
# Ask a question (synchronous locally; returns the full QueryModel including answer_text and sources)
curl -s -X POST http://localhost:8000/submit_query \
  -H "Content-Type: application/json" \
  -d '{"query_text": "What does the client guide say about project timelines?"}'

# Fetch a stored answer by id
curl -s "http://localhost:8000/get_query?query_id=<query_id>"

# Upload a document to the RESEARCH_DOC_S3 bucket (does not re-index)
curl -s -X POST http://localhost:8000/upload-research-doc \
  -F "file=@./my-doc.pdf"
```

FastAPI's interactive docs are available at `http://localhost:8000/docs`.

### Build the container image

```bash
cd pdf-bot
docker build --platform linux/amd64 -t dd-sol-rag:local .
```

The image sets `IS_USING_IMAGE_RUNTIME=True` and starts with `app_api_handler.handler`, the Mangum adapter. It therefore expects API Gateway proxy events, not plain HTTP.

## Deploying with Terraform

### Stacks and order

Each directory under `infra-deploy/` is a separate Terraform root with its own state. Deploy them in this order, because later stacks read earlier stacks' outputs through `terraform_remote_state`:

| # | Stack | Creates | State key |
| --- | --- | --- | --- |
| 1 | `infra-deploy/app-ecr` | ECR repository (`repo_name`), scan on push, lifecycle policy keeping `max_image_count` images | `state/<env>/dd-sol-rag-ecr/terraform.tfstate` |
| 2 | `infra-deploy/rag-lambda` | Builds `pdf-bot/` with Docker and pushes it to ECR with a timestamp tag. Creates the DynamoDB table `<env>-dd-sol-rag-usr-request-table` (hash key `requestId`, TTL on `expiry` (ineffective, see Known limitations), provisioned 2 RCU/2 WCU), the Lambdas `<env>-rag-processor` and `<env>-rag-api` with IAM roles and log groups, and uploads a source zip to the artifact bucket | `state/<env>/dd-sol-rag/terraform.tfstate` |
| 3 | `infra-deploy/api` | Regional REST API `<env>-rag-api-api` with `POST /submit_query` and `POST /upload-research-doc` (AWS_PROXY to `<env>-rag-api`). Also an `OPTIONS` CORS mock on `/submit_query`, API Gateway CloudWatch logging role, usage plan (burst 500, rate 50), custom domain with base path `api`, and Route 53 `A` alias | `state/<env>/dd-sol-rag-api/terraform.tfstate` |

### Prerequisites that live outside this repo

These stacks read state and resources that this repository does not create. They must already exist in the target account and region:

| Prerequisite | Expected name / shape | Used by |
| --- | --- | --- |
| Terraform state bucket | `<env>-tfstate-<account-id>-<region>` | all stacks (backend + remote state) |
| State lock table | `<env>-tfstate-lock-db-ap-south-1` | all stacks (from `config/<env>-backend-config.config`) |
| S3 buckets stack state | `state/<env>/s3-buckets/terraform.tfstate` with outputs `dd_sol_rag_data_s3_name` (research doc bucket) and `artifactory_s3_name` (artifact bucket) | `rag-lambda`, `api` |
| ACM certificate stack state | `state/<env>/dd-acm-cert/terraform.tfstate` with output `dd_sol_rag_api_acm_cert_arn` | `api` |
| Public Route 53 hosted zone | matches the `domain` variable in `infra-deploy/api/<env>.tfvars` | `api` |
| Bedrock model access | Titan Text Embeddings v2 and Claude 3 Haiku enabled in the region | runtime |
| Docker daemon | reachable at `unix:///var/run/docker.sock` | `rag-lambda` (Docker provider) |

### Environments

Each stack ships backend configs for three environments. Only `prod.tfvars` is committed.

| Environment | Backend config | Variables file |
| --- | --- | --- |
| `test` | `config/test-backend-config.config` | `test.tfvars`, not in the repo: create it from `prod.tfvars` |
| `qa` | `config/qa-backend-config.config` | `qa.tfvars`, not in the repo: create it from `prod.tfvars` |
| `prod` | `config/prod-backend-config.config` | `prod.tfvars` |

When you create `test.tfvars` or `qa.tfvars`, update at least the `Env` tag in `common_tags`. For the `api` stack, also set `domain` and `alternate_domains` (the custom API hostname) for that environment. `common_tags` must contain the keys `Owner`, `Team`, `Env`, `Monitoring`, `Project`, `Terraform` and `Org`; the modules validate this.

### Commands

The backend configs do not contain the bucket name, so pass it at `init` time. These are the same arguments the GitHub workflows use. Note that `rag-lambda` will fail to plan until the source zip path issue under [Known limitations](#known-limitations) is addressed:

```bash
ENV=prod                      # test | qa | prod
REGION=ap-south-1
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

for STACK in app-ecr rag-lambda api; do
  (
    cd "infra-deploy/${STACK}" &&
    terraform init \
      -backend-config="config/${ENV}-backend-config.config" \
      -backend-config="bucket=${ENV}-tfstate-${ACCOUNT_ID}-${REGION}" &&
    terraform plan  -var="environment=${ENV}" -var-file="${ENV}.tfvars" -out=tfplan &&
    terraform apply tfplan
  )
done
```

To tear down, go in reverse order (`api`, `rag-lambda`, `app-ecr`) and run `terraform destroy -var="environment=${ENV}" -var-file="${ENV}.tfvars"` in each stack.

Useful outputs:

- `infra-deploy/api`: `invoke_url`, `custom_domain_api`, `rest_api_id`, `execution_arn`
- `infra-deploy/rag-lambda`: `lambda_fun_name`, `lambda_arn`, `lambda_invoke_arn`, `user_details_dynamo_db_name`, `user_details_dynamo_db_arn`
- `infra-deploy/app-ecr`: `ecr_registry_url`, `ecr_registry_id`, `ecr_repository_name`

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

### Required repository secrets

| Secret | Used by |
| --- | --- |
| `AWS_ACCESS_KEY` | Terraform pipelines (`aws-actions/configure-aws-credentials`) |
| `AWS_SECRET_ACCESS_KEY` | Terraform pipelines |
| `AWS_SESSION_TOKEN` | Terraform pipelines |
| `USER_TOKEN_GITHUB_ACTIONS` | `rebase-develop-on-push-to-main.yml`. Needs push access to `develop` |

`GITHUB_TOKEN` is provided automatically.

## Configuration and environment variables

### Application environment variables

| Variable | Read by | Purpose | Default | Set in Lambda by Terraform |
| --- | --- | --- | --- | --- |
| `RESEARCH_DOC_S3` | `app_api_handler.py`, `populate_database.py` | S3 bucket for uploads, and the bucket `populate_database.py` loads documents from | none; uploads and population fail without it | Both Lambdas (`dd_sol_rag_data_s3_name` from the s3-buckets state) |
| `TABLE_NAME` | `query_model.py` | DynamoDB table for query records | none | API Lambda only |
| `RAG_PROCESSOR_LAMBDA_NAME` | `app_api_handler.py` | If set, `submit_query` invokes this Lambda asynchronously; if unset, it answers synchronously | unset | API Lambda (`<env>-rag-processor`) |
| `REGION` | `get_embedding_function.py` | Region for the Bedrock embeddings client | `ap-south-1` | Both Lambdas |
| `IS_USING_IMAGE_RUNTIME` | `get_chroma_db.py` | Any non-empty value swaps `sqlite3` for `pysqlite3` and copies the Chroma DB to `/tmp` | unset | Set to `True` in the Dockerfile |
| `ENVIRONMENT` | not read by the Python code | Informational | n/a | Both Lambdas |
| `LOG_LEVEL` | not read by the Python code (loggers are set to `INFO` in code) | Informational | n/a | API Lambda (`DEBUG`) |
| `TZ` | runtime | Time zone | n/a | Both Lambdas (`Asia/Kolkata`) |

The following settings are hard-coded in the code, not read from the environment:

| Setting | Value | Location |
| --- | --- | --- |
| Embedding model | `amazon.titan-embed-text-v2:0` | `rag_app/get_embedding_function.py` |
| Chat model | `anthropic.claude-3-haiku-20240307-v1:0` | `rag_app/query_rag.py` (`BEDROCK_MODEL_ID`) |
| Retrieval depth | `k=3` | `rag_app/query_rag.py` |
| Chunking | `chunk_size=600`, `chunk_overlap=120` | `populate_database.py` |
| S3 client region | `ap-south-1` | `app_api_handler.py` |
| Chroma path (populate) | `src/data/chroma` (relative to CWD) | `populate_database.py` |
| Chroma path (query) | `<CWD>/data/chroma`, or `/tmp/<that path>` in the image runtime | `rag_app/get_chroma_db.py` |
| Record expiry | 365 days | `helper.py` |
| Local server port | `8000` | `app_api_handler.py` |

`ChatBedrock` and the DynamoDB/Lambda clients use boto3's default region resolution (`AWS_DEFAULT_REGION` or the profile's `region`; boto3 does not read `AWS_REGION`). Inside Lambda, `AWS_DEFAULT_REGION` is set automatically.

### Terraform variables (from the committed `prod.tfvars`)

| Stack | Variable | Value in `prod.tfvars` |
| --- | --- | --- |
| `app-ecr` | `repo_name` / `max_image_count` / `enabled` | `dd-sol-rag` / `5` / `true` |
| `rag-lambda` | `processor_lambda_memory` / `processor_lambda_timeout` | `384` MB / `90` s (applied to both Lambdas) |
| `rag-lambda` | `log_group_retention_in_days` | `30` |
| `rag-lambda` | `lambda_policy_template_doc` | `policy-doc/lambda-access-policy.json` |
| `rag-lambda` | `publish`, `reserved_concurrent_executions`, `lambda_layers`, `dead_letter_config`, `tracing_config`, `vpc_config` | `false`, `null`, `null`, `null`, `null`, `null` |
| `api` | `component_name` | `rag-api` |
| `api` | `domain` / `alternate_domains` | `<your-route53-zone>` / `<api-hostname-in-that-zone>` |
| all | `default_region` (variable default) | `ap-south-1` |

### Utility script

`filter_route53_records.sh` looks up a public hosted zone by name. The zone name is hard-coded in the `HOSTED_ZONE_NAME` variable at the top of the script; edit it before use. The script then prints the zone's record sets that point at `*.cloudfront.net` or `*.amazonses.com`. It needs the AWS CLI with `route53:ListHostedZones` and `route53:ListResourceRecordSets`.

```bash
bash filter_route53_records.sh
```

## Known limitations

The following points describe what the code does today. Check them before relying on the deployed stack.

- **Processor Lambda entry point.** Both Lambdas use the same image, and the image's `CMD` is `app_api_handler.handler`. The Lambda module does not override the image command. As a result, `<env>-rag-processor` runs the FastAPI/Mangum handler, not `rag_processor.handler`. In addition, `rag_processor.handler` logs `query_item.id`, but `QueryModel` has no `id` field; its ID field is `query_id`. Finally, the processor Lambda is not given `TABLE_NAME`.
- **`GET /get_query`** is not routed through API Gateway. Locally, an unknown `query_id` raises an error, because `get_item` returns `None` and the handler then reads `.is_complete` on it.
- **IAM.** The Lambda policy (`aws-infra/lambda/policy-doc/lambda-access-policy.json`) has no `bedrock:InvokeModel` permission. On the research doc bucket it grants `s3:Get*` only under the `reg-broucher/*` prefix.
- **Lambda source zip path.** `infra-deploy/rag-lambda/package.tf` archives `${path.module}/../pdf-bot`. From that root this resolves to `infra-deploy/pdf-bot`, not the repo's `pdf-bot/`. That directory does not exist, and `archive_file` is read during plan, so `terraform plan` for `rag-lambda` (and the deploy loop and `rag-app-pipeline.yml`) fails with "could not archive missing directory" unless the path is created or `package.tf` is fixed. The Lambdas are image-based, so the zip itself is only uploaded to the artifact bucket.
- **Record TTL never fires.** `helper.create_expiry()` returns `str(...)` and `QueryModel.expiry` is typed `str`, so `expiry` is written as a DynamoDB String attribute. DynamoDB TTL only acts on Number attributes, so no record is ever deleted.
- **CORS.** The `OPTIONS` mock exists only on `/submit_query`, and it advertises `GET,OPTIONS` as the allowed methods.
- **Environments.** The `test` and `qa` backend configs exist, but no `test.tfvars` or `qa.tfvars` is committed. The Lambda and API pipelines always target `prod`.
