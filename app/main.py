import random
from fastapi import FastAPI

app = FastAPI(title="Daily Quote Board")

QUOTES	= [
	"Automate everything you have to do more than twice.",
	"Small, frequent deployments beat big, scary releases.",
	"If it isnt't monitored, it isn't in production.",
	"Treat your servers like cattle, not pets."
]

@app.get("/health")
def health_check():
	return {"status": "healthy"}

@app.get("/")
def get_quote():
	return {"quote": random.choice(QUOTES)}
