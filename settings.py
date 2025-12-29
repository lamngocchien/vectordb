DATABASES = {
    "default": {
        "ENGINE": "django.db.backends.postgresql",
        "NAME": "app",
        "USER": "postgres",
        "PASSWORD": "",
        "HOST": "localhost",
        "PORT": 5432,
    }
}

QDRANT_URL = "http://localhost:6333"
QDRANT_COLLECTION = "documents"
EMBEDDING_DIM = 768
EMBEDDING_MODEL_PATH = "/opt/models/bge-base-en-v1.5"
