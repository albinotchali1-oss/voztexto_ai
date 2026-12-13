from pydantic import BaseModel, Field


class TranslationRequest(BaseModel):
    text: str = Field(min_length=1, max_length=20_000)
    source_language: str
    target_language: str


class TranslationResult(BaseModel):
    success: bool = True
    translation: str
    source_language: str
    target_language: str
    model: str
