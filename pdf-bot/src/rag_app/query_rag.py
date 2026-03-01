import logging
from dataclasses import dataclass

from langchain.prompts import ChatPromptTemplate
from langchain_aws import ChatBedrock

from rag_app.get_chroma_db import get_chroma_db


logger = logging.getLogger(__name__)

PROMPT_TEMPLATE = """
Answer the question based only on the following context:

{context}

---

Answer the question based on the above context: {question}
"""

BEDROCK_MODEL_ID = "anthropic.claude-3-haiku-20240307-v1:0"


@dataclass
class QueryResponse:
    query_text: str
    response_text: str
    sources: list[str]


def query_rag(query_text: str) -> QueryResponse:
    logger.info("Running RAG query for text length=%s", len(query_text))

    db = get_chroma_db()
    results = db.similarity_search_with_score(query_text, k=3)
    context_text = "\n\n---\n\n".join([doc.page_content for doc, _ in results])

    if not context_text.strip():
        return QueryResponse(
            query_text=query_text,
            response_text="I could not find relevant context in the knowledge base.",
            sources=[],
        )

    prompt = ChatPromptTemplate.from_template(PROMPT_TEMPLATE).format(
        context=context_text, question=query_text
    )

    try:
        model = ChatBedrock(model_id=BEDROCK_MODEL_ID)
        response = model.invoke(prompt)
        response_text = getattr(response, "content", str(response))
    except Exception as error:
        logger.exception("Bedrock invocation failed: %s", error)
        response_text = "Error: unable to generate response right now."

    sources = [doc.metadata.get("id", "Unknown") for doc, _ in results]
    return QueryResponse(
        query_text=query_text,
        response_text=response_text,
        sources=sources,
    )

