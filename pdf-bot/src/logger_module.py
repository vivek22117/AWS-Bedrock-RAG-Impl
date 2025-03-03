import logging
import functools

# Configure logger
logger = logging.getLogger("custom_logger")
logger.setLevel(logging.INFO)

handler = logging.StreamHandler()
formatter = logging.Formatter('%(asctime)s - %(levelname)s - %(message)s')
handler.setFormatter(formatter)
logger.addHandler(handler)

def log_function_call(func):
    """Decorator to log function calls and execution time."""
    @functools.wraps(func)
    def wrapper(*args, **kwargs):
        logger.info(f"Starting {func.__name__} function")
        result = func(*args, **kwargs)
        logger.info(f"Finished {func.__name__} function")
        return result
    return wrapper
