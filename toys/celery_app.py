"""
Celery 应用配置
高可用异步任务队列

启动 Worker:
    celery -A celery_app worker --loglevel=info

启动 Beat (定时任务调度器):
    celery -A celery_app beat --loglevel=info

监控 (Flower):
    celery -A celery_app flower --port=5555
"""

import os
from celery import Celery

REDIS_HOST = os.getenv("REDIS_HOST", "localhost")
REDIS_PORT = int(os.getenv("REDIS_PORT", "6379"))
REDIS_DB = int(os.getenv("REDIS_DB", "0"))
REDIS_PASSWORD = os.getenv("REDIS_PASSWORD", "")

if REDIS_PASSWORD:
    REDIS_URL = f"redis://:{REDIS_PASSWORD}@{REDIS_HOST}:{REDIS_PORT}/{REDIS_DB}"
else:
    REDIS_URL = f"redis://{REDIS_HOST}:{REDIS_PORT}/{REDIS_DB}"

celery_app = Celery(
    "story_tasks",
    broker=REDIS_URL,
    backend=REDIS_URL,
    include=["tasks"]
)

celery_app.conf.update(
    task_serializer="json",
    accept_content=["json"],
    result_serializer="json",
    timezone="Asia/Shanghai",
    enable_utc=True,
    
    task_annotations={
        "*": {
            "max_retries": 3,
            "default_retry_delay": 5
        }
    },
    
    task_default_queue="default",
    task_queues={
        "default": {
            "exchange": "default",
            "routing_key": "default"
        },
        "story": {
            "exchange": "story",
            "routing_key": "story"
        },
        "vision": {
            "exchange": "vision",
            "routing_key": "vision"
        },
        "audio": {
            "exchange": "audio",
            "routing_key": "audio"
        }
    },
    
    task_routes={
        "tasks.generate_story_task": {"queue": "story"},
        "tasks.generate_story_node_task": {"queue": "story"},
        "tasks.process_image_task": {"queue": "vision"},
        "tasks.generate_audio_task": {"queue": "audio"}
    },
    
    result_expires=3600,
    task_track_started=True,
    task_time_limit=300,
    task_soft_time_limit=240,
    
    worker_prefetch_multiplier=1,
    worker_max_tasks_per_child=100
)

celery_app.conf.beat_schedule = {
    "cleanup-expired-sessions": {
        "task": "tasks.cleanup_expired_sessions_task",
        "schedule": 3600.0
    },
    "aggregate-daily-stats": {
        "task": "tasks.aggregate_daily_stats_task",
        "schedule": 300.0
    }
}
