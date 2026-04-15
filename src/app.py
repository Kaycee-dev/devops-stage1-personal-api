import os

from fastapi import FastAPI
from fastapi.responses import JSONResponse

app = FastAPI(title="devops-stage1-personal-api", docs_url=None, redoc_url=None, openapi_url=None)

ME = {
    "name": os.environ.get("ME_NAME", "Your Full Name"),
    "email": os.environ.get("ME_EMAIL", "you@example.com"),
    "github": os.environ.get("ME_GITHUB", "https://github.com/yourusername"),
}


@app.get("/")
def root():
    return JSONResponse({"message": "API is running"})


@app.get("/health")
def health():
    return JSONResponse({"message": "healthy"})


@app.get("/me")
def me():
    return JSONResponse(ME)
