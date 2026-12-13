import hmac
import os

from dotenv import load_dotenv
from fastapi import Depends, FastAPI, File, Form, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from .routes.transcription import create_transcription
from .routes.translation import create_translation
from .schemas.translation import TranslationRequest

load_dotenv()

app = FastAPI(title="VozTexto AI Backend", version="1.0.0")
_bearer = HTTPBearer(auto_error=False)


async def require_api_access(
    credentials: HTTPAuthorizationCredentials | None = Depends(_bearer),
) -> None:
    expected = os.getenv("VOZTEXTO_API_TOKEN", "").strip()
    production = os.getenv("APP_ENV", "development").strip().lower() == "production"
    if not expected:
        if production:
            raise HTTPException(
                status_code=503,
                detail={
                    "code": "api_auth_not_configured",
                    "message": "A autenticação da API não está configurada.",
                },
            )
        return
    supplied = credentials.credentials if credentials is not None else ""
    if not hmac.compare_digest(supplied, expected):
        raise HTTPException(
            status_code=401,
            detail={
                "code": "unauthorized",
                "message": "Token de acesso inválido ou em falta.",
            },
            headers={"WWW-Authenticate": "Bearer"},
        )

cors_origins = [
    origin.strip()
    for origin in os.getenv("CORS_ORIGINS", "http://localhost:3000").split(",")
    if origin.strip()
]

app.add_middleware(
    CORSMiddleware,
    allow_origins=cors_origins,
    allow_credentials=False,
    allow_methods=["GET", "POST"],
    allow_headers=["*"],
)


@app.get("/health")
def health():
    return {"status": "ok"}


@app.post("/api/transcriptions", dependencies=[Depends(require_api_access)])
async def transcriptions(
    file: UploadFile = File(...),
    language: str = Form("pt"),
):
    return await create_transcription(file=file, language=language)


@app.post("/api/translations", dependencies=[Depends(require_api_access)])
async def translations(request: TranslationRequest):
    return await create_translation(request)
