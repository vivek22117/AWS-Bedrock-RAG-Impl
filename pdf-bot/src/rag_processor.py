import sys
import os

# Ensure 'src/' (parent directory) is in sys.path
sys.path.append(os.path.abspath(os.path.join(os.path.dirname(__file__), 'rag_app')))

# Now import modules
from query_model import QueryModel
from rag_app.query_rag import query_rag
from helper import create_expiry
from logger_module import logger, log_function_call



@log_function_call
def handler(event, context):
    """
    AWS Lambda handler function.
    Parses the incoming event, processes the query using the RAG model, 
    and updates the corresponding item in the database.
    """
    logger.info("Lambda function started.")
    try:
        # Validate event data.
        if 'query_text' not in event:
            raise ValueError("Missing 'query_text' in event.")

        # Deserialize the event into a QueryModel object.
        query_item = QueryModel(**event)
        logger.info(f"Processing query ID {query_item.id}: {query_item.query_text}")

        # Invoke the RAG model to process the query.
        invoke_rag(query_item)
    except Exception as e:
        logger.error(f"Error processing query: {e}")
        raise

@log_function_call
def invoke_rag(query_item: QueryModel):
    """
    Invokes the RAG model with the provided query text, processes the response,
    and updates the query item in the database.

    Args:
        query_item (QueryModel): QueryModel object containing query details.

    Returns:
        QueryModel: Updated QueryModel object with RAG response.
    """
    try:
        # Query the RAG model with the input text.
        rag_response = query_rag(query_item.query_text)

        # Update the query item with the RAG response.
        query_item.answer_text = rag_response.response_text
        query_item.sources = rag_response.sources
        query_item.is_complete = True
        query_item.expiry = create_expiry()
        query_item.put_item()  # Save the updated item back to the database.

        # Log the success of the update.
        logger.info(f"✅ Item updated successfully: {query_item}")
        return query_item
    except Exception as e:
        logger.error(f"Error invoking RAG model: {e}")
        raise

@log_function_call
def main():
    """
    Main function for local testing.
    Demonstrates invoking the RAG model with a sample query.
    """
    logger.info("Running example RAG call.")

    # Create a test query item.
    query_item = QueryModel(
        query_text="How long does an e-commerce system take to build?"
    )

    # Invoke the RAG model and log the response.
    response = invoke_rag(query_item)
    logger.info(f"Received response: {response}")


# # Uncomment the following lines for local testing:
# if __name__ == "__main__":
#     main()
