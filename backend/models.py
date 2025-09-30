from pydantic import BaseModel
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    frontend_url: str
    redis_url: str
    openai_api_key: str

    model_config = SettingsConfigDict(env_file=".env")


class Task(BaseModel):
    task_id: str


class TaskStatus(BaseModel):
    task_id: str
    status: str
    data: dict


class DishRequest(BaseModel):
    dish: str


class Recipe(BaseModel):
    title: str
    ingredients: list[str]
    steps: list[str]
