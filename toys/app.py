"""
FastAPI后端服务 - 为移动端App提供RESTful API

功能：
1. 图像上传与处理
2. 语音识别与合成
3. WebSocket实时通信
4. 会话管理
5. 角色管理

运行：
uvicorn app:app --host 0.0.0.0 --port 8000 --reload
"""

from fastapi import FastAPI, File, Form, UploadFile, WebSocket, WebSocketDisconnect, HTTPException
from fastapi.responses import FileResponse, StreamingResponse
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from typing import Optional, List, Dict
import asyncio
import uuid
import os
import sys
import cv2
import numpy as np
from datetime import datetime
import json

# 添加项目路径
APP_DIR = os.path.abspath(os.path.dirname(__file__))
SRC_DIR = os.path.join(APP_DIR, "src")
if APP_DIR not in sys.path:
    sys.path.insert(0, APP_DIR)
if SRC_DIR not in sys.path:
    sys.path.insert(0, SRC_DIR)

from pipeline.async_pipeline import AsyncToyAIPipeline, StreamingConfig
from vision.detector import create_detector
from vision.scene_describer import create_describer
from language.llm_client import create_llm_client
from language.prompt_builder import PromptBuilder
from audio.tts_engine import create_tts_engine, EdgeTTSEngine
from audio.player import BaseAudioPlayer
from audio.asr_engine import create_asr_engine
from memory.memory_manager import MemoryManager
from config import settings

_PromptBuilder = PromptBuilder

# 初始化FastAPI
app = FastAPI(
    title="Toy AI API",
    description="玩具AI后端服务",
    version="1.0.0"
)

# CORS配置（允许移动端跨域访问）
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # 生产环境应限制具体域名
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# 全局会话管理
sessions: Dict[str, dict] = {}
# 简单用户存储（当前为无数据库模式，服务重启后丢失）
users: Dict[str, str] = {}

# 全局记忆管理器（MySQL）
memory_manager = MemoryManager(
    host=settings.MEMORY_DB_HOST,
    port=settings.MEMORY_DB_PORT,
    user=settings.MEMORY_DB_USER,
    password=settings.MEMORY_DB_PASSWORD,
    database=settings.MEMORY_DB_NAME,
    charset=settings.MEMORY_DB_CHARSET,
    connect_timeout=settings.MEMORY_DB_CONNECT_TIMEOUT,
    enabled=settings.MEMORY_ENABLED,
)


# ==================== 数据模型 ====================

class SessionCreateRequest(BaseModel):
    role_name: Optional[str] = "小玩偶"
    personality: Optional[str] = "活泼可爱，喜欢和小朋友聊天"
    story_mode: bool = False


class SessionCreateResponse(BaseModel):
    session_id: str
    role_name: str
    message: str


class AuthRequest(BaseModel):
    username: str
    password: str


class AuthResponse(BaseModel):
    success: bool
    username: str
    message: str


class ChatRequest(BaseModel):
    session_id: str
    text: Optional[str] = None
    image_base64: Optional[str] = None


class ChatResponse(BaseModel):
    session_id: str
    visual_desc: str
    response_text: str
    audio_url: str
    timestamp: str


class CharacterRecognitionResponse(BaseModel):
    is_known: bool
    character_name: str
    personality: str
    confidence: float
    features: Optional[str] = None


class HistoryTurnResponse(BaseModel):
    turn_index: int
    role: str
    content: str
    visual_desc: Optional[str] = None
    created_at: str


class HistoryResponse(BaseModel):
    session_id: str
    total: int
    limit: int
    offset: int
    items: List[HistoryTurnResponse]


# ==================== 辅助函数 ====================

class DummyAudioPlayer(BaseAudioPlayer):
    """服务器端不需要真正播放音频"""
    def play(self, audio_path: str, block: bool = True) -> None:
        pass


def create_pipeline(role_name: str, personality: str, story_mode: bool = False, session_id: Optional[str] = None):
    """创建pipeline实例"""
    detector = create_detector(
        detector_type="yolo",
        model_path=settings.DETECTOR_MODEL_PATH,
        conf_threshold=settings.DETECTOR_CONF_THRESHOLD,
        device=settings.DETECTOR_DEVICE,
    )

    describer = create_describer(describer_type="template")

    llm_client = create_llm_client(
        client_type=settings.LLM_CLIENT_TYPE,
        api_key=settings.LLM_API_KEY,
        base_url=settings.LLM_BASE_URL,
        model=settings.LLM_MODEL,
    )

    tts_engine = create_tts_engine(
        engine_type="edge",
        voice=settings.TTS_VOICE,
        voice_preset=settings.TTS_VOICE_PRESET,
        rate=settings.TTS_RATE,
        volume=settings.TTS_VOLUME,
        output_dir=settings.AUDIO_OUTPUT_DIR,
    )

    prompt_builder = PromptBuilder(template_dir=settings.PROMPTS_DIR, memory_manager=memory_manager)

    pipeline = AsyncToyAIPipeline(
        detector=detector,
        describer=describer,
        llm_client=llm_client,
        tts_engine=tts_engine,
        audio_player=DummyAudioPlayer(),
        prompt_builder=prompt_builder,
        role_name=role_name,
        personality=personality,
        memory_manager=memory_manager,
        session_id=session_id,
        story_mode=story_mode,
        scene_mode=settings.PROMPT_SCENE_MODE,
        story_setting=settings.DEFAULT_STORY_SETTING,
        config=StreamingConfig(
            enable_frame_skip=False,  # API模式不跳帧
            enable_scene_diff=False,
        ),
    )

    return pipeline


def decode_image(image_data: bytes) -> np.ndarray:
    """解码上传的图像"""
    nparr = np.frombuffer(image_data, np.uint8)
    img = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
    if img is None:
        raise ValueError("无法解码图像")
    return img


# ==================== API端点 ====================

@app.get("/")
async def root():
    """健康检查"""
    return {
        "status": "ok",
        "service": "Toy AI API",
        "version": "1.0.0",
        "timestamp": datetime.now().isoformat()
    }


@app.post("/api/auth/register", response_model=AuthResponse)
async def register(request: AuthRequest):
    """轻量注册接口：当前仅做内存存储，便于前端联调。"""
    username = request.username.strip()
    password = request.password.strip()
    if not username or not password:
        raise HTTPException(status_code=400, detail="用户名或密码不能为空")
    if username in users:
        raise HTTPException(status_code=409, detail="用户已存在")
    users[username] = password
    return AuthResponse(success=True, username=username, message="注册成功")


@app.post("/api/auth/login", response_model=AuthResponse)
async def login(request: AuthRequest):
    """轻量登录接口：数据库未接入前供 Android 前端使用。"""
    username = request.username.strip()
    password = request.password.strip()
    if not username or not password:
        raise HTTPException(status_code=400, detail="用户名或密码不能为空")
    stored = users.get(username)
    if stored is None:
        raise HTTPException(status_code=404, detail="用户不存在")
    if stored != password:
        raise HTTPException(status_code=401, detail="密码错误")
    return AuthResponse(success=True, username=username, message="登录成功")


@app.post("/api/v1/session/create", response_model=SessionCreateResponse)
async def create_session(request: SessionCreateRequest):
    """
    创建新会话
    
    移动端首次启动时调用，创建一个角色会话
    """
    session_id = str(uuid.uuid4())

    # 创建pipeline
    pipeline = create_pipeline(
        role_name=request.role_name,
        personality=request.personality,
        story_mode=request.story_mode,
        session_id=session_id,
    )

    # 保存会话
    sessions[session_id] = {
        "pipeline": pipeline,
        "role_name": request.role_name,
        "personality": request.personality,
        "created_at": datetime.now().isoformat(),
        "last_active": datetime.now().isoformat(),
    }

    return SessionCreateResponse(
        session_id=session_id,
        role_name=request.role_name,
        message=f"会话创建成功，角色：{request.role_name}"
    )


@app.post("/api/v1/chat/process", response_model=ChatResponse)
async def process_chat(
    session_id: str = Form(...),
    image: UploadFile = File(...),
    text: Optional[str] = Form(None),
):
    """
    处理对话请求
    
    移动端上传图像和可选的文本，返回AI回复和音频
    """
    # 验证会话
    if session_id not in sessions:
        raise HTTPException(status_code=404, detail="会话不存在")

    session = sessions[session_id]
    pipeline: AsyncToyAIPipeline = session["pipeline"]

    # 读取并解码图像
    image_data = await image.read()
    frame = decode_image(image_data)

    # 处理
    result = await pipeline.process_frame_async(
        frame=frame,
        user_utterance=text,
        force_process=True,
    )

    if not result:
        raise HTTPException(status_code=500, detail="处理失败")

    # 更新会话活跃时间
    session["last_active"] = datetime.now().isoformat()

    # 生成音频URL
    audio_path = result.get("audio_path")
    audio_url = ""
    if audio_path:
        audio_filename = os.path.basename(audio_path)
        audio_url = f"/api/v1/audio/{audio_filename}"

    return ChatResponse(
        session_id=session_id,
        visual_desc=result["visual_desc"],
        response_text=result["response"],
        audio_url=audio_url,
        timestamp=datetime.now().isoformat(),
    )


@app.get("/api/v1/audio/{filename}")
async def get_audio(filename: str):
    """
    获取音频文件
    
    移动端通过此接口下载TTS生成的音频
    """
    audio_path = os.path.join(settings.AUDIO_OUTPUT_DIR, filename)

    if not os.path.exists(audio_path):
        raise HTTPException(status_code=404, detail="音频文件不存在")

    return FileResponse(
        audio_path,
        media_type="audio/mpeg",
        filename=filename,
    )


@app.post("/api/v1/character/recognize", response_model=CharacterRecognitionResponse)
async def recognize_character(image: UploadFile = File(...)):
    """
    识别玩具角色
    
    移动端上传玩具图片，识别是否为已知角色或创建新角色
    """
    # 读取图像
    image_data = await image.read()
    frame = decode_image(image_data)

    # 使用VLM识别（如果可用）
    try:
        from vision.vlm_describer import create_vlm_describer
        vlm = create_vlm_describer(describer_type="qwen-vl")
        result = vlm.recognize_character(frame)
        return CharacterRecognitionResponse(**result)
    except Exception as e:
        # 降级到简单检测
        detector = create_detector()
        detections = detector.detect(frame)

        if detections:
            main_obj = detections[0]
            return CharacterRecognitionResponse(
                is_known=False,
                character_name=main_obj.class_name,
                personality="可爱、友好",
                confidence=main_obj.confidence,
                features=f"检测到：{main_obj.class_name}",
            )
        else:
            return CharacterRecognitionResponse(
                is_known=False,
                character_name="神秘玩偶",
                personality="神秘、有趣",
                confidence=0.5,
                features="未检测到明显特征",
            )


@app.delete("/api/v1/session/{session_id}")
async def delete_session(session_id: str):
    """
    删除会话
    
    移动端退出时调用，清理资源
    """
    if session_id not in sessions:
        raise HTTPException(status_code=404, detail="会话不存在")

    # 清理pipeline资源
    pipeline = sessions[session_id]["pipeline"]
    pipeline.cleanup()

    del sessions[session_id]

    return {"message": "会话已删除", "session_id": session_id}


@app.websocket("/ws/chat/{session_id}")
async def websocket_chat(websocket: WebSocket, session_id: str):
    """
    WebSocket实时通信
    
    用于持续对话场景，移动端保持连接，实时发送图像和接收回复
    """
    await websocket.accept()

    # 验证会话
    if session_id not in sessions:
        await websocket.send_json({"error": "会话不存在"})
        await websocket.close()
        return

    session = sessions[session_id]
    pipeline: AsyncToyAIPipeline = session["pipeline"]

    try:
        while True:
            # 接收消息
            data = await websocket.receive_json()

            message_type = data.get("type")

            if message_type == "frame":
                # 接收图像帧（base64编码）
                import base64
                image_b64 = data.get("image")
                text = data.get("text")

                # 解码图像
                image_bytes = base64.b64decode(image_b64)
                frame = decode_image(image_bytes)

                # 处理
                result = await pipeline.process_frame_async(
                    frame=frame,
                    user_utterance=text,
                    force_process=True,
                )

                if result:
                    # 发送回复
                    audio_path = result.get("audio_path")
                    audio_url = ""
                    if audio_path:
                        audio_filename = os.path.basename(audio_path)
                        audio_url = f"/api/v1/audio/{audio_filename}"
                    await websocket.send_json({
                        "type": "response",
                        "visual_desc": result["visual_desc"],
                        "text": result["response"],
                        "audio_url": audio_url,
                        "timestamp": datetime.now().isoformat(),
                    })

            elif message_type == "ping":
                # 心跳
                await websocket.send_json({"type": "pong"})

            else:
                await websocket.send_json({"error": "未知消息类型"})

    except WebSocketDisconnect:
        print(f"WebSocket断开: {session_id}")
    except Exception as e:
        print(f"WebSocket错误: {e}")
        await websocket.send_json({"error": str(e)})


@app.get("/api/v1/sessions")
async def list_sessions():
    """
    列出所有活跃会话（调试用）
    """
    return {
        "count": len(sessions),
        "sessions": [
            {
                "session_id": sid,
                "role_name": info["role_name"],
                "created_at": info["created_at"],
                "last_active": info["last_active"],
            }
            for sid, info in sessions.items()
        ]
    }


@app.get("/api/v1/session/{session_id}/history", response_model=HistoryResponse)
async def get_session_history(session_id: str, limit: int = 50, offset: int = 0):
    """获取会话历史对话（从MySQL读取）"""
    if not memory_manager.available:
        raise HTTPException(status_code=503, detail="记忆系统未启用或数据库未连接")

    if limit < 1:
        limit = 1
    if limit > 200:
        limit = 200
    if offset < 0:
        offset = 0

    total = memory_manager.count_turns(session_id)
    rows = memory_manager.get_turns(session_id=session_id, limit=limit, offset=offset)

    if total == 0 and session_id not in sessions:
        raise HTTPException(status_code=404, detail="会话不存在或暂无历史")

    items: List[HistoryTurnResponse] = []
    for row in rows:
        created = row.get("created_at")
        created_at = created.isoformat() if hasattr(created, "isoformat") else str(created)
        items.append(
            HistoryTurnResponse(
                turn_index=int(row.get("turn_index", 0)),
                role=str(row.get("turn_role", "user")),
                content=str(row.get("content_text", "")),
                visual_desc=row.get("visual_desc"),
                created_at=created_at,
            )
        )

    return HistoryResponse(
        session_id=session_id,
        total=total,
        limit=limit,
        offset=offset,
        items=items,
    )


# ==================== 配置管理 API ====================

@app.get("/api/voices")
async def get_voices():
    """获取可用音色列表"""
    return {
        "voices": EdgeTTSEngine.get_voice_presets(),
        "current_preset": settings.TTS_VOICE_PRESET,
        "current_voice": settings.TTS_VOICE,
    }


@app.get("/api/prompt-scenes")
async def get_prompt_scenes():
    """获取可用提示词场景列表"""
    return {
        "scenes": _PromptBuilder.ROLE_SCENES,
        "current": settings.PROMPT_SCENE_MODE,
    }


@app.get("/api/config")
async def get_config():
    """获取当前运行时配置"""
    return {
        "ttsVoicePreset": settings.TTS_VOICE_PRESET,
        "ttsVoice": settings.TTS_VOICE,
        "promptSceneMode": settings.PROMPT_SCENE_MODE,
        "useStructuredOutput": settings.USE_STRUCTURED_OUTPUT,
        "llmMaxTokens": settings.LLM_MAX_TOKENS,
        "llmTemperature": settings.LLM_TEMPERATURE,
        "llmTopP": settings.LLM_TOP_P,
        "llmModel": settings.LLM_MODEL,
    }


class ConfigUpdateRequest(BaseModel):
    ttsVoicePreset: Optional[str] = None
    ttsVoice: Optional[str] = None
    promptSceneMode: Optional[str] = None
    useStructuredOutput: Optional[bool] = None
    llmMaxTokens: Optional[int] = None
    llmTemperature: Optional[float] = None
    llmTopP: Optional[float] = None


@app.post("/api/config")
async def update_config(req: ConfigUpdateRequest):
    """运行时更新配置（立即生效，重启后重置）"""
    if req.ttsVoicePreset is not None:
        presets = EdgeTTSEngine.get_voice_presets()
        if req.ttsVoicePreset not in presets:
            raise HTTPException(status_code=400, detail=f"不支持的音色预设: {req.ttsVoicePreset}")
        settings.TTS_VOICE_PRESET = req.ttsVoicePreset
        settings.TTS_VOICE = presets[req.ttsVoicePreset]
    if req.ttsVoice is not None:
        settings.TTS_VOICE = req.ttsVoice
    if req.promptSceneMode is not None:
        if req.promptSceneMode not in _PromptBuilder.ROLE_SCENES:
            raise HTTPException(status_code=400, detail=f"不支持的场景模式: {req.promptSceneMode}")
        settings.PROMPT_SCENE_MODE = req.promptSceneMode
    if req.useStructuredOutput is not None:
        settings.USE_STRUCTURED_OUTPUT = req.useStructuredOutput
    if req.llmMaxTokens is not None:
        settings.LLM_MAX_TOKENS = req.llmMaxTokens
    if req.llmTemperature is not None:
        settings.LLM_TEMPERATURE = req.llmTemperature
    if req.llmTopP is not None:
        settings.LLM_TOP_P = req.llmTopP
    return {"status": "ok", "config": await get_config()}


# ==================== 启动事件 ====================

@app.on_event("startup")
async def startup_event():
    """服务启动时的初始化"""
    print("=" * 50)
    print("Toy AI API 服务启动")
    print(f"配置：")
    print(f"  - LLM模型: {settings.LLM_MODEL}")
    print(f"  - 检测器: {settings.DETECTOR_MODEL_PATH}")
    print(f"  - TTS音色: {settings.TTS_VOICE}")
    print(f"  - 音频输出: {settings.AUDIO_OUTPUT_DIR}")
    print(f"  - 记忆系统: {'启用' if memory_manager.available else '禁用'}")
    if memory_manager.connect_error:
        print(f"  - 记忆连接错误: {memory_manager.connect_error}")
    print("=" * 50)

    # 确保输出目录存在
    os.makedirs(settings.AUDIO_OUTPUT_DIR, exist_ok=True)


@app.on_event("shutdown")
async def shutdown_event():
    """服务关闭时的清理"""
    print("清理所有会话...")
    for session_id, session in sessions.items():
        pipeline = session["pipeline"]
        pipeline.cleanup()
    sessions.clear()
    memory_manager.close()
    print("Toy AI API 服务已关闭")


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(
        "app:app",
        host="0.0.0.0",
        port=8000,
        reload=True,
        log_level="info",
    )
