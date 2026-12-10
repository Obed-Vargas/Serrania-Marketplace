from pymongo import MongoClient
from app.config import MONGO_URL, MONGO_DB

client = MongoClient(MONGO_URL, serverSelectionTimeoutMS=3000)
db = client[MONGO_DB]
