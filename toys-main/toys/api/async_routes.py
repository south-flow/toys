"""
异步故事生成 API 路由
提供非阻塞的故事生成接口

核心流程:
1. 前端 POST /story/generate -> 返回 task_id
2. 前端轮询 GET /story/status/{task_id} -> 获取任务状态
3. 任务完成后获取结果
"""

from typing import Optional
from fastapi import APIRouter, HTTPException, BackgroundTasks
from pydantic import BaseModel, Field
from celery.result import AsyncResult

from celery_app import celery_app
from tasks import (
    generate_story_task,
    generate_story_node_task,
    process_image_task,
    generate_audio_task
)


router = APIRouter(prefix="/api/v1", tags=["异步任务"])


class StoryGenerateRequest(BaseModel):
    """故事生成请求"""
    user_id: int = Field(..., description="用户ID")
    toy_id: int = Field(..., description="玩具ID")
    toy_name: str = Field(..., description="玩具名称")
    base_prompt: str = Field(default="", description="基础提示词")
    session_id: Optional[str] = Field(default=None, description="会话ID")
    story_setting: Optional[str] = Field(default=None, description="故事背景设定")
    enable_rag: bool = Field(default=True, description="是否启用RAG记忆增强")


class StoryGenerateResponse(BaseModel):
    """故事生成响应"""
    message: str
    task_id: str


class TaskStatusResponse(BaseModel):
    """任务状态响应"""
    task_id: str
    status: str
    message: Optional[str] = None
    progress: Optional[str] = None
    stage: Optional[str] = None
    result: Optional[dict] = None
    error: Optional[str] = None


class NodeGenerateRequest(BaseModel):
    """节点生成请求"""
    story_id: int
    from_node_id: int
    choice_text: str
    user_id: int
    toy_name: str
    story_context: str
    is_ending: bool = False
    session_id: Optional[str] = None


class ImageProcessRequest(BaseModel):
    """图像处理请求"""
    image_base64: str
    user_id: int
    session_id: Optional[str] = None


class AudioGenerateRequest(BaseModel):
    """语音生成请求"""
    text: str
    voice: Optional[str] = None
    output_format: str = "mp3"


@router.post("/story/generate", response_model=StoryGenerateResponse)
async def trigger_story_generation(request: StoryGenerateRequest):
    """
    触发故事生成任务 (RAG 增强)
    
    前端调用此接口后立即返回 task_id，
    然后通过轮询 /story/status/{task_id} 获取结果
    
    RAG 流程:
    1. 检索用户历史记忆
    2. 构建增强型提示词
    3. 生成故事
    4. 存储新记忆
    """
    task = generate_story_task.delay(
        user_id=request.user_id,
        toy_id=request.toy_id,
        toy_name=request.toy_name,
        base_prompt=request.base_prompt,
        session_id=request.session_id,
        story_setting=request.story_setting,
        enable_rag=request.enable_rag
    )
    
    return StoryGenerateResponse(
        message="故事生成任务已提交" + (" (RAG增强)" if request.enable_rag else ""),
        task_id=task.id
    )


@router.get("/story/status/{task_id}", response_model=TaskStatusResponse)
async def get_task_status(task_id: str):
    """
    查询任务状态
    
    状态说明:
    - PENDING: 等待处理
    - PROCESSING: 正在处理
    - SUCCESS: 成功完成
    - FAILED: 失败
    - RETRY: 重试中
    """
    task_result = AsyncResult(task_id, app=celery_app)
    
    response = TaskStatusResponse(
        task_id=task_id,
        status=task_result.state
    )
    
    if task_result.state == "PENDING":
        response.message = "任务正在排队中..."
        
    elif task_result.state == "PROCESSING":
        info = task_result.info or {}
        response.progress = info.get("progress", "处理中...")
        response.stage = info.get("stage")
        response.message = response.progress
        
    elif task_result.state == "SUCCESS":
        result = task_result.result or {}
        response.result = result
        response.message = "任务完成"
        
    elif task_result.state == "FAILED":
        info = task_result.info or {}
        response.error = str(info.get("error", "未知错误"))
        response.message = f"任务失败: {response.error}"
        
    elif task_result.state == "RETRY":
        info = task_result.info or {}
        response.error = str(info.get("error", "重试中"))
        response.message = "任务正在重试..."
        
    else:
        response.message = f"未知状态: {task_result.state}"
        if task_result.info:
            response.error = str(task_result.info)
    
    return response


@router.post("/story/node", response_model=StoryGenerateResponse)
async def trigger_node_generation(request: NodeGenerateRequest):
    """
    触发故事节点生成任务
    """
    task = generate_story_node_task.delay(
        story_id=request.story_id,
        from_node_id=request.from_node_id,
        choice_text=request.choice_text,
        user_id=request.user_id,
        toy_name=request.toy_name,
        story_context=request.story_context,
        is_ending=request.is_ending,
        session_id=request.session_id
    )
    
    return StoryGenerateResponse(
        message="节点生成任务已提交",
        task_id=task.id
    )


@router.post("/vision/process", response_model=StoryGenerateResponse)
async def trigger_image_processing(request: ImageProcessRequest):
    """
    触发图像处理任务
    """
    task = process_image_task.delay(
        image_base64=request.image_base64,
        user_id=request.user_id,
        session_id=request.session_id
    )
    
    return StoryGenerateResponse(
        message="图像处理任务已提交",
        task_id=task.id
    )


@router.post("/audio/generate", response_model=StoryGenerateResponse)
async def trigger_audio_generation(request: AudioGenerateRequest):
    """
    触发语音生成任务
    """
    task = generate_audio_task.delay(
        text=request.text,
        voice=request.voice,
        output_format=request.output_format
    )
    
    return StoryGenerateResponse(
        message="语音生成任务已提交",
        task_id=task.id
    )


@router.delete("/story/task/{task_id}")
async def cancel_task(task_id: str):
    """
    取消任务
    """
    task_result = AsyncResult(task_id, app=celery_app)
    
    if task_result.state in ["PENDING", "PROCESSING", "RETRY"]:
        task_result.revoke(terminate=True)
        return {"message": "任务已取消", "task_id": task_id}
    else:
        return {"message": f"任务状态为 {task_result.state}，无法取消", "task_id": task_id}


@router.get("/story/result/{task_id}")
async def get_task_result(task_id: str):
    """
    获取任务结果 (仅在 SUCCESS 状态下有效)
    """
    task_result = AsyncResult(task_id, app=celery_app)
    
    if task_result.state != "SUCCESS":
        raise HTTPException(
            status_code=400,
            detail=f"任务未完成，当前状态: {task_result.state}"
        )
    
    return task_result.result
