from fastapi import HTTPException
from starlette.concurrency import run_in_threadpool

from ..schemas.translation import TranslationRequest, TranslationResult
from ..services.groq_service import (
    GroqAuthenticationError,
    GroqFreeLimitError,
    GroqRequestError,
    GroqUnavailableError,
    GroqService,
    TRANSLATION_MODEL,
)


SUPPORTED_LANGUAGES = {"pt", "en"}


async def create_translation(request: TranslationRequest) -> TranslationResult:
    source = request.source_language.strip().lower()
    target = request.target_language.strip().lower()
    if source not in SUPPORTED_LANGUAGES or target not in SUPPORTED_LANGUAGES:
        raise HTTPException(
            status_code=400,
            detail={
                "code": "unsupported_language",
                "message": "Idioma não suportado. Utilize pt ou en.",
            },
        )
    if source == target:
        raise HTTPException(
            status_code=400,
            detail={
                "code": "same_language",
                "message": "Escolha idiomas diferentes para traduzir.",
            },
        )
    if not request.text.strip():
        raise HTTPException(
            status_code=400,
            detail={"code": "empty_text", "message": "Introduza texto para traduzir."},
        )

    try:
        translated = await run_in_threadpool(
            GroqService().translate,
            request.text,
            source,
            target,
        )
    except GroqFreeLimitError as exc:
        raise HTTPException(
            status_code=429,
            detail={"code": "free_limit_reached", "message": str(exc)},
        ) from exc
    except GroqAuthenticationError as exc:
        raise HTTPException(
            status_code=502,
            detail={
                "code": "provider_authentication_error",
                "message": "Falha de autenticação com o serviço de tradução.",
            },
        ) from exc
    except GroqUnavailableError as exc:
        raise HTTPException(
            status_code=503,
            detail={"code": "provider_unavailable", "message": str(exc)},
        ) from exc
    except GroqRequestError as exc:
        raise HTTPException(
            status_code=502,
            detail={
                "code": "provider_request_failed",
                "message": "Não foi possível concluir a tradução neste momento.",
            },
        ) from exc

    return TranslationResult(
        translation=translated,
        source_language=source,
        target_language=target,
        model=TRANSLATION_MODEL,
    )
