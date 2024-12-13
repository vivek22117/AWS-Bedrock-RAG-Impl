import time
from datetime import datetime, timedelta, date


def create_expiry():
    # Prepare db record expiry time
    two_days = datetime.today() + timedelta(days=365)
    expiry_time = int(time.mktime(two_days.timetuple()))

    return str(expiry_time)
