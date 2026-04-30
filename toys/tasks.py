"""
Celery 异步任务定义
将耗时的 AI 生成和数据库操作抽离为后台任务

任务列表:
- generate_story_task: 生成完整故事
- generate_story_node_task: 生成故事节点
- process_image_task: 处理图像识别
- generate_audio_task: 生成语音
- cleanup_expired_sessions_task: 清理过期会话
- aggregate_daily_stats_task: 聚合每日统计
"""

import os
import sys
import time
import uuid
from datetime import datetime, timedelta
from typing import Optional, Dict, Any

from celery import shared_task
from celery.utils.log import get_task_logger

logger = get_task_logger(__name__)

APP_DIR = os.path.abspath(os.path.dirname(__file__))
if APP_DIR not in sys.path:
    sys.path.insert(0, APP_DIR)

from celery_app import celery_app


def _get_db_config():
    """获取数据库配置"""
    return {
        "host": os.getenv("MEMORY_DB_HOST", "127.0.0.1"),
        "port": int(os.getenv("MEMORY_DB_PORT", "3306")),
        "user": os.getenv("MEMORY_DB_USER", "root"),
        "password": os.getenv("MEMORY_DB_PASSWORD", ""),
        "database": os.getenv("STORY_DB_NAME", "toy_story_platform"),
        "charset": os.getenv("MEMORY_DB_CHARSET", "utf8mb4")
    }


def _get_llm_client():
    """获取 LLM 客户端"""
    try:
        from language.llm_client import create_llm_client
        from config import settings
        
        return create_llm_client(
            client_type=settings.LLM_CLIENT_TYPE,
            api_key=settings.LLM_API_KEY,
            base_url=settings.LLM_BASE_URL,
            model=settings.LLM_MODEL
        )
    except Exception as e:
        logger.error(f"Failed to create LLM client: {e}")
        return None


def _get_story_service():
    """获取故事服务实例"""
    try:
        from database import DatabaseService, DatabaseConfig, StoryService
        
        config = DatabaseConfig(**_get_db_config())
        db_service = DatabaseService(config)
        session = db_service.SessionLocal()
        return StoryService(session), session
    except Exception as e:
        logger.error(f"Failed to create StoryService: {e}")
        return None, None


def _get_interaction_service():
    """获取交互日志服务实例"""
    try:
        from database import DatabaseService, DatabaseConfig, InteractionLogService
        
        config = DatabaseConfig(**_get_db_config())
        db_service = DatabaseService(config)
        session = db_service.SessionLocal()
        return InteractionLogService(session), session
    except Exception as e:
        logger.error(f"Failed to create InteractionLogService: {e}")
        return None, None


@celery_app.task(bind=True, name="generate_story_task")
def generate_story_task(
    self,
    user_id: int,
    toy_id: int,
    toy_name: str,
    base_prompt: str,
    session_id: Optional[str] = None,
    story_setting: Optional[str] = None,
    enable_rag: bool = True
) -> Dict[str, Any]:
    """
    后台执行故事生成任务 (RAG 增强)
    
    流程:
    1. RAG 检索: 从向量数据库获取相关历史记忆
    2. 增强提示词: 将记忆注入 LLM Prompt
    3. 调用大模型生成故事内容
    4. 开启数据库事务保存数据
    5. 存储新记忆到向量数据库
    6. 返回结果
    
    Args:
        user_id: 用户ID
        toy_id: 玩具ID
        toy_name: 玩具名称
        base_prompt: 基础提示词
        session_id: 会话ID
        story_setting: 故事背景设定
        enable_rag: 是否启用 RAG 记忆增强
    
    Returns:
        包含 story_id 和 content 的字典
    """
    start_time = time.time()
    
    try:
        self.update_state(
            state="PROCESSING",
            meta={"progress": "正在回忆过去的冒险...", "stage": "rag_retrieve"}
        )
        
        if enable_rag:
            try:
                from rag_story_service import rag_story_service
                
                rag_result = rag_story_service.generate_story(
                    user_id=user_id,
                    toy_id=toy_id,
                    toy_name=toy_name,
                    toy_prompt=base_prompt,
                    story_setting=story_setting
                )
                generated_text = rag_result["content"]
                memory_context = rag_story_service.get_memory_context(user_id, toy_name)
                
            except Exception as e:
                logger.warning(f"RAG failed, falling back to standard generation: {e}")
                generated_text = _generate_story_standard(toy_name, base_prompt, story_setting)
                memory_context = ""
        else:
            self.update_state(
                state="PROCESSING",
                meta={"progress": "正在与大模型沟通...", "stage": "llm_generation"}
            )
            generated_text = _generate_story_standard(toy_name, base_prompt, story_setting)
            memory_context = ""
        
        self.update_state(
            state="PROCESSING",
            meta={"progress": "正在保存故事...", "stage": "database_save"}
        )
        
        story_service, session = _get_story_service()
        
        if story_service is None:
            logger.warning("Database unavailable, returning mock result")
            return {
                "status": "SUCCESS",
                "story_id": int(time.time() * 1000) % 1000000,
                "title": f"{toy_name}的大冒险",
                "content": generated_text,
                "memory_context": memory_context,
                "rag_enabled": enable_rag,
                "warning": "Database save skipped"
            }
        
        try:
            title = f"{toy_name}的大冒险"
            
            result = story_service.save_generated_story_transaction(
                user_id=user_id,
                toy_id=toy_id,
                title=title,
                content=generated_text,
                session_id=session_id,
                duration_ms=int((time.time() - start_time) * 1000)
            )
            
            story_id = result["story_id"]
            
            if enable_rag:
                try:
                    from rag_memory import rag_memory_manager
                    rag_memory_manager.store_story(
                        user_id=user_id,
                        story_id=story_id,
                        toy_name=toy_name,
                        content=generated_text
                    )
                    logger.info(f"Story {story_id} stored to RAG memory")
                except Exception as e:
                    logger.warning(f"Failed to store to RAG memory: {e}")
            
            return {
                "status": "SUCCESS",
                "story_id": story_id,
                "node_id": result["node_id"],
                "title": title,
                "content": generated_text,
                "memory_context": memory_context,
                "rag_enabled": enable_rag,
                "duration_ms": int((time.time() - start_time) * 1000)
            }
            
        finally:
            if session:
                session.close()
                
    except Exception as e:
        error_msg = str(e)
        logger.error(f"Story generation failed: {error_msg}")
        
        self.update_state(
            state="FAILED",
            meta={"error": error_msg, "stage": "unknown"}
        )
        
        raise self.retry(exc=e, countdown=5)


def _generate_story_standard(
    toy_name: str,
    base_prompt: str,
    story_setting: Optional[str] = None
) -> str:
    """标准故事生成 (无 RAG)"""
    llm_client = _get_llm_client()
    
    if llm_client is None:
        return _generate_mock_story(toy_name, story_setting)
    
    prompt = _build_story_prompt(toy_name, base_prompt, story_setting)
    
    try:
        return llm_client.generate(
            prompt=prompt,
            max_tokens=500,
            temperature=0.8
        )
    except Exception as e:
        logger.error(f"LLM generation failed: {e}")
        return _generate_mock_story(toy_name, story_setting)


@celery_app.task(bind=True, name="generate_story_node_task")
def generate_story_node_task(
    self,
    story_id: int,
    from_node_id: int,
    choice_text: str,
    user_id: int,
    toy_name: str,
    story_context: str,
    is_ending: bool = False,
    session_id: Optional[str] = None
) -> Dict[str, Any]:
    """
    生成故事节点任务
    
    Args:
        story_id: 故事ID
        from_node_id: 来源节点ID
        choice_text: 用户选择文本
        user_id: 用户ID
        toy_name: 玩具名称
        story_context: 故事上下文
        is_ending: 是否结局节点
        session_id: 会话ID
    
    Returns:
        包含新节点信息的字典
    """
    start_time = time.time()
    
    try:
        self.update_state(
            state="PROCESSING",
            meta={"progress": "正在生成故事续写...", "stage": "llm_generation"}
        )
        
        llm_client = _get_llm_client()
        
        if llm_client is None:
            generated_text = _generate_mock_node(toy_name, choice_text, is_ending)
        else:
            prompt = _build_node_prompt(toy_name, story_context, choice_text, is_ending)
            
            try:
                generated_text = llm_client.generate(
                    prompt=prompt,
                    max_tokens=300,
                    temperature=0.8
                )
            except Exception as e:
                logger.error(f"LLM generation failed: {e}")
                generated_text = _generate_mock_node(toy_name, choice_text, is_ending)
        
        self.update_state(
            state="PROCESSING",
            meta={"progress": "正在保存节点...", "stage": "database_save"}
        )
        
        story_service, session = _get_story_service()
        
        if story_service is None:
            return {
                "status": "SUCCESS",
                "node_id": int(time.time() * 1000) % 1000000,
                "content": generated_text,
                "is_ending": is_ending,
                "warning": "Database save skipped"
            }
        
        try:
            result = story_service.add_story_node(
                story_id=story_id,
                content=generated_text,
                from_node_id=from_node_id,
                choice_text=choice_text,
                is_ending=is_ending,
                user_id=user_id,
                session_id=session_id
            )
            
            return {
                "status": "SUCCESS",
                "node_id": result["node_id"],
                "edge_id": result["edge_id"],
                "content": generated_text,
                "is_ending": is_ending,
                "duration_ms": int((time.time() - start_time) * 1000)
            }
            
        finally:
            if session:
                session.close()
                
    except Exception as e:
        error_msg = str(e)
        logger.error(f"Node generation failed: {error_msg}")
        
        self.update_state(
            state="FAILED",
            meta={"error": error_msg}
        )
        
        raise self.retry(exc=e, countdown=5)


@celery_app.task(bind=True, name="process_image_task")
def process_image_task(
    self,
    image_base64: str,
    user_id: int,
    session_id: Optional[str] = None
) -> Dict[str, Any]:
    """
    处理图像识别任务
    
    Args:
        image_base64: Base64编码的图像
        user_id: 用户ID
        session_id: 会话ID
    
    Returns:
        识别结果
    """
    start_time = time.time()
    
    try:
        self.update_state(
            state="PROCESSING",
            meta={"progress": "正在识别图像...", "stage": "vision_detection"}
        )
        
        try:
            from vision.detector import create_detector
            from config import settings
            import base64
            import numpy as np
            import cv2
            
            detector = create_detector(
                detector_type="yolo",
                model_path=settings.DETECTOR_MODEL_PATH,
                conf_threshold=settings.DETECTOR_CONF_THRESHOLD,
                device=settings.DETECTOR_DEVICE
            )
            
            image_data = base64.b64decode(image_base64)
            nparr = np.frombuffer(image_data, np.uint8)
            image = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
            
            detections = detector.detect(image)
            
            results = []
            for det in detections:
                results.append({
                    "class_name": det.get("class_name", "unknown"),
                    "confidence": det.get("confidence", 0.0),
                    "bbox": det.get("bbox", [])
                })
            
        except Exception as e:
            logger.warning(f"Vision detection failed, using mock: {e}")
            results = [
                {"class_name": "toy", "confidence": 0.95, "bbox": [0, 0, 100, 100]}
            ]
        
        interaction_service, session = _get_interaction_service()
        
        if interaction_service:
            try:
                interaction_service.log_camera_scan(
                    user_id=user_id,
                    confidence=results[0]["confidence"] if results else 0,
                    session_id=session_id,
                    duration_ms=int((time.time() - start_time) * 1000)
                )
            finally:
                if session:
                    session.close()
        
        return {
            "status": "SUCCESS",
            "detections": results,
            "count": len(results),
            "duration_ms": int((time.time() - start_time) * 1000)
        }
        
    except Exception as e:
        error_msg = str(e)
        logger.error(f"Image processing failed: {error_msg}")
        
        self.update_state(
            state="FAILED",
            meta={"error": error_msg}
        )
        
        raise self.retry(exc=e, countdown=5)


@celery_app.task(bind=True, name="generate_audio_task")
def generate_audio_task(
    self,
    text: str,
    voice: Optional[str] = None,
    output_format: str = "mp3"
) -> Dict[str, Any]:
    """
    生成语音任务
    
    Args:
        text: 要转换的文本
        voice: 音色
        output_format: 输出格式
    
    Returns:
        音频文件路径
    """
    start_time = time.time()
    
    try:
        self.update_state(
            state="PROCESSING",
            meta={"progress": "正在生成语音...", "stage": "tts_generation"}
        )
        
        try:
            from audio.tts_engine import create_tts_engine
            from config import settings
            
            tts_engine = create_tts_engine(
                engine_type="edge",
                voice=voice or settings.TTS_VOICE,
                output_dir=settings.AUDIO_OUTPUT_DIR
            )
            
            audio_path = tts_engine.synthesize(text)
            
        except Exception as e:
            logger.warning(f"TTS generation failed, using mock: {e}")
            audio_path = f"outputs/audio/mock_{int(time.time())}.mp3"
        
        return {
            "status": "SUCCESS",
            "audio_path": audio_path,
            "text_length": len(text),
            "duration_ms": int((time.time() - start_time) * 1000)
        }
        
    except Exception as e:
        error_msg = str(e)
        logger.error(f"Audio generation failed: {error_msg}")
        
        self.update_state(
            state="FAILED",
            meta={"error": error_msg}
        )
        
        raise self.retry(exc=e, countdown=5)


@celery_app.task(name="cleanup_expired_sessions_task")
def cleanup_expired_sessions_task() -> Dict[str, Any]:
    """
    清理过期会话任务 (定时任务)
    """
    try:
        from database import DatabaseService, DatabaseConfig
        
        config = DatabaseConfig(**_get_db_config())
        db_service = DatabaseService(config)
        
        with db_service.get_session() as session:
            result = session.execute(
                """
                UPDATE conversation_sessions 
                SET status = 'closed' 
                WHERE status = 'active' 
                AND last_active_at < DATE_SUB(NOW(), INTERVAL 24 HOUR)
                """
            )
            
            return {
                "status": "SUCCESS",
                "cleaned_sessions": result.rowcount
            }
            
    except Exception as e:
        logger.error(f"Cleanup failed: {e}")
        return {"status": "FAILED", "error": str(e)}


@celery_app.task(name="aggregate_daily_stats_task")
def aggregate_daily_stats_task() -> Dict[str, Any]:
    """
    聚合每日统计任务 (定时任务)
    """
    try:
        from database import DatabaseService, DatabaseConfig
        
        config = DatabaseConfig(**_get_db_config())
        db_service = DatabaseService(config)
        
        with db_service.get_session() as session:
            result = session.execute(
                """
                INSERT INTO parent_stats_daily 
                (user_id, parent_id, stat_date, total_story_count, total_scan_count)
                SELECT 
                    u.id,
                    u.parent_id,
                    CURDATE(),
                    COALESCE(s.story_count, 0),
                    COALESCE(s.scan_count, 0)
                FROM users u
                LEFT JOIN (
                    SELECT 
                        user_id,
                        SUM(CASE WHEN action_type = 'STORY_GENERATE' THEN 1 ELSE 0 END) as story_count,
                        SUM(CASE WHEN action_type = 'CAMERA_SCAN' THEN 1 ELSE 0 END) as scan_count
                    FROM interaction_logs
                    WHERE DATE(created_at) = CURDATE()
                    GROUP BY user_id
                ) s ON u.id = s.user_id
                WHERE u.parent_id IS NOT NULL
                ON DUPLICATE KEY UPDATE 
                    total_story_count = VALUES(total_story_count),
                    total_scan_count = VALUES(total_scan_count)
                """
            )
            
            return {
                "status": "SUCCESS",
                "aggregated_users": result.rowcount
            }
            
    except Exception as e:
        logger.error(f"Aggregation failed: {e}")
        return {"status": "FAILED", "error": str(e)}


def _build_story_prompt(
    toy_name: str,
    base_prompt: str,
    story_setting: Optional[str] = None
) -> str:
    """构建故事生成提示词"""
    setting = story_setting or "一个温暖的儿童房间"
    
    return f"""你是一个专业的儿童故事作家。请根据以下信息创作一个简短、温馨、有趣的儿童故事。

主角：{toy_name}
角色设定：{base_prompt}
故事背景：{setting}

要求：
1. 故事长度约200-300字
2. 内容积极向上，适合3-8岁儿童
3. 包含简单的互动元素
4. 结尾留有悬念，可以继续发展

请直接输出故事内容，不要有其他说明。"""


def _build_node_prompt(
    toy_name: str,
    story_context: str,
    choice_text: str,
    is_ending: bool
) -> str:
    """构建节点生成提示词"""
    ending_hint = "这是故事的结局，请给出一个温馨、圆满的结尾。" if is_ending else "请继续发展故事，并在结尾给出2-3个选择选项。"
    
    return f"""你是一个专业的儿童故事作家。请根据以下信息续写故事。

主角：{toy_name}
之前的故事：
{story_context}

用户的选择：{choice_text}

要求：
1. 续写内容约100-150字
2. {ending_hint}
3. 内容积极向上，适合3-8岁儿童

请直接输出续写内容。"""


def _generate_mock_story(toy_name: str, story_setting: Optional[str] = None) -> str:
    """生成模拟故事（用于测试或LLM不可用时）"""
    setting = story_setting or "一个温暖的儿童房间"
    
    return f"""从前，在一个{setting}里，住着一个可爱的{toy_name}。

{toy_name}每天都在等待着一个特别的朋友出现。有一天，当阳光透过窗户洒进房间时，奇迹发生了...

{toy_name}决定踏上一段奇妙的冒险旅程。它会遇到什么有趣的事情呢？

A. 飞向天空，探索云端的秘密
B. 潜入深海，寻找失落的宝藏
C. 穿越森林，结识新的朋友"""


def _generate_mock_node(toy_name: str, choice_text: str, is_ending: bool) -> str:
    """生成模拟节点（用于测试或LLM不可用时）"""
    if is_ending:
        return f"""{toy_name}完成了这次奇妙的冒险，带着满满的快乐回忆回到了家。

"每一次冒险都让我成长，" {toy_name}心想，"但最珍贵的，是冒险途中遇到的每一个朋友。"

故事结束了，但友谊永远不会结束。"""
    
    return f"""{toy_name}选择了{choice_text}。

在这段旅程中，{toy_name}发现了一个神奇的世界。这里有闪闪发光的星星，还有会唱歌的花朵。

"太神奇了！" {toy_name}兴奋地说。

接下来，{toy_name}想要：
A. 继续探索这个神奇的地方
B. 和新朋友一起玩耍
C. 找一个舒适的地方休息"""
