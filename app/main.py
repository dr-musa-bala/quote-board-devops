import random
from fastapi import FastAPI
from prometheus_fastapi_instrumentator import Instrumentator

app = FastAPI(title="Daily Quote Board")
Instrumentator().instrument(app).expose(app)

QUOTES = [
    "Automate everything you have to do more than twice.",
    "Small, frequent deployments beat big, scary releases.",
    "If it isn't monitored, it isn't in production.",
    "Treat your servers like cattle, not pets."
    "Be gentle with the fragile vessels"
]

@app.get("/health")
def health_check():
    return {"status": "healthy"}

@app.get("/")
def get_quote():
    return {"quote": random.choice(QUOTES)}