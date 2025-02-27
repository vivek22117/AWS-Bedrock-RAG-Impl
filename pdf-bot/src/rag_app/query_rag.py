import logging
from dataclasses import dataclass
from typing import List

from langchain.prompts import ChatPromptTemplate
from langchain_aws import ChatBedrock

from rag_app.get_chroma_db import get_chroma_db

# Configure logging
logger = logging.getLogger(__name__)
logger.setLevel(logging.DEBUG)
handler = logging.StreamHandler()
formatter = logging.Formatter("%(asctime)s - %(levelname)s - %(message)s")
handler.setFormatter(formatter)
logger.addHandler(handler)

# Template for querying the language model
PROMPT_TEMPLATE = """
Answer the question based only on the following context:

{context}

---

Answer the question based on the above context: {question}
"""

# Bedrock model ID
BEDROCK_MODEL_ID = "anthropic.claude-3-haiku-20240307-v1:0"

@dataclass
class QueryResponse:
    query_text: str
    response_text: str
    sources: List[str]

def query_rag(query_text: str) -> QueryResponse:
    logger.info(f"Received query: {query_text}")
    
    try:
        db = get_chroma_db()
        logger.debug(f"dB: {db}")

        results = db.similarity_search_with_score(query_text, k=3)
        context_text = "\n\n---\n\n".join([doc.page_content for doc, _ in results])
        
        prompt_template = ChatPromptTemplate.from_template(PROMPT_TEMPLATE)
        prompt = prompt_template.format(context=context_text, question=query_text)
        
        logger.debug(f"Generated prompt: {prompt}")
        
        # Initialize the Bedrock model
        model = ChatBedrock(model_id=BEDROCK_MODEL_ID, region_name="ap-south-1")

        response = model.invoke(prompt)
        response_text = response.content
        
        sources = [doc.metadata.get("id", "Unknown") for doc, _ in results]
        
        logger.info(f"Generated response: {response_text}")
        logger.info(f"Sources: {sources}")
        
        return QueryResponse(query_text=query_text, response_text=response_text, sources=sources)
    
    except Exception as e:
        logger.error(f"Error during query execution: {e}", exc_info=True)
        return QueryResponse(query_text=query_text, response_text="Error generating response", sources=[])
