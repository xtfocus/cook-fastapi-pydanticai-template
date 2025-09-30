import json
import redis
from uuid import uuid4

from fastapi import FastAPI, Response, BackgroundTasks
from fastapi.middleware.cors import CORSMiddleware
from models import Settings, DishRequest, Recipe, TaskStatus, Task
from dotenv import load_dotenv
import time
from pydantic_ai import Agent

load_dotenv()

settings = Settings()
app = FastAPI()

r = redis.Redis.from_url(settings.redis_url, decode_responses=True)

# pydantic-ai agent to generate recipes
recipe_agent = Agent(
    "openai:o3-mini",
    instructions=(
        "You are a helpful cooking assistant. Given a dish name, output a concise recipe with a title,"
        " 5 simple ingredients, and 5 clear steps. Keep it generic and suitable for a quick demo."
    ),
    output_type=Recipe,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=[settings.frontend_url],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/status/{task_id}")
def get_status_status(task_id: str) -> TaskStatus:
    value = r.get(task_id)
    if not value:
        return TaskStatus(task_id=task_id, status="not_found", data={})
    try:
        payload = json.loads(value)
    except Exception:
        payload = {"status": "unknown", "data": {}}
    return TaskStatus(task_id=task_id, status=payload.get("status", "unknown"), data=payload.get("data", {}))


@app.post("/slow_cook", response_model=Task)
def slow_cook(dish_request: DishRequest, background_tasks: BackgroundTasks, response: Response) -> Task:
    dish_name = dish_request.dish.strip() or "Dish"
    task_id = str(uuid4())
    # mark as processing
    r.set(task_id, json.dumps({"status": "processing", "data": {"dish": dish_name}}))
    # enqueue background work
    background_tasks.add_task(_slow_cook_task, task_id, dish_name)
    response.headers["X-Task-ID"] = task_id
    return Task(task_id=task_id)


def _slow_cook_task(task_id: str, dish_name: str) -> None:
    time.sleep(5)
    recipe = Recipe(
        title=f"Slow-cooked {dish_name}",
        ingredients=[f"Main ingredient for {dish_name}", "Salt", "Pepper", "Olive oil", "Water"],
        steps=[
            f"Prepare ingredients for {dish_name}.",
            "Start slow cooking at low heat.",
            f"Simmer {dish_name} for a few hours.",
            "Season and finish.",
            "Serve warm."
        ],
    )
    r.set(task_id, json.dumps({"status": "completed", "data": recipe.model_dump()}))


@app.post("/slow_cook_agent", response_model=Task)
def slow_cook_agent(dish_request: DishRequest, background_tasks: BackgroundTasks, response: Response) -> Task:
    dish_name = dish_request.dish.strip() or "Dish"
    task_id = str(uuid4())
    r.set(task_id, json.dumps({"status": "processing", "data": {"dish": dish_name}}))
    background_tasks.add_task(_slow_cook_agent_task, task_id, dish_name)
    response.headers["X-Task-ID"] = task_id
    return Task(task_id=task_id)


def _slow_cook_agent_task(task_id: str, dish_name: str) -> None:
    try:
        # Simulate some initial delay
        time.sleep(1)
        prompt = f"Create a simple home recipe for {dish_name}."
        result = recipe_agent.run_sync(prompt)
        recipe: Recipe = result.output
        r.set(task_id, json.dumps({"status": "completed", "data": recipe.model_dump()}))
    except Exception as exc:
        r.set(task_id, json.dumps({"status": "failed", "data": {"error": str(exc)}}))
