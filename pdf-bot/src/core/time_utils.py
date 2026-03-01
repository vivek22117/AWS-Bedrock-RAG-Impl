from datetime import datetime, timedelta, timezone


def create_expiry(ttl_days: int = 365) -> int:
    """Return a DynamoDB TTL-compatible epoch timestamp."""
    expiry_time = datetime.now(timezone.utc) + timedelta(days=ttl_days)
    return int(expiry_time.timestamp())
