from sqlalchemy import create_engine
from app.config import SQL_URL

engine = create_engine(SQL_URL, pool_pre_ping=True)
