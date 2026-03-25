# Configurações da Aplicação Backend
DEBUG = False
HOST = '0.0.0.0'
PORT = 5001
INSTANCE_ID = 1

# Rate limiting
RATELIMIT_STORAGE_URL = "memory://"
RATELIMIT_DEFAULT = "100/hour"

# CORS
CORS_ORIGINS = ["*"]

# Logging
LOG_LEVEL = "INFO"
