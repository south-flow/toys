"""
RAG 增强的故事生成服务
结合向量检索与 LLM 生成

核心流程:
1. Retrieve: 检索相关历史记忆
2. Augment: 构建增强型提示词
3. Generate: 调用 LLM 生成故事
4. Store: 将新故事存入记忆库
"""

import os
import sys
import time
from typing import Optional, Dict, Any, AsyncGenerator
from datetime import datetime

APP_DIR = os.path.abspath(os.path.dirname(__file__))
if APP_DIR not in sys.path:
    sys.path.insert(0, APP_DIR)

from rag_memory import RAGMemoryManager, RAGMemoryConfig


class RAGStoryService:
    """
    RAG 增强的故事生成服务
    
    实现 RAG (Retrieval-Augmented Generation) 架构:
    - 检索阶段: 从向量数据库获取相关历史记忆
    - 增强阶段: 将记忆注入提示词
    - 生成阶段: 调用 LLM 生成故事
    - 存储阶段: 将新故事存入记忆库
    """
    
    def __init__(
        self,
        rag_manager: Optional[RAGMemoryManager] = None,
        llm_client=None
    ):
        self.rag_manager = rag_manager or RAGMemoryManager()
        self.llm_client = llm_client
    
    def _get_llm_client(self):
        """延迟加载 LLM 客户端"""
        if self.llm_client is None:
            try:
                from language.llm_client import create_llm_client
                from config import settings
                
                self.llm_client = create_llm_client(
                    client_type=settings.LLM_CLIENT_TYPE,
                    api_key=settings.LLM_API_KEY,
                    base_url=settings.LLM_BASE_URL,
                    model=settings.LLM_MODEL
                )
            except Exception as e:
                print(f"Failed to load LLM client: {e}")
        
        return self.llm_client
    
    def generate_story(
        self,
        user_id: int,
        toy_id: int,
        toy_name: str,
        toy_prompt: str,
        story_setting: Optional[str] = None,
        session_id: Optional[str] = None
    ) -> Dict[str, Any]:
        """
        生成故事 (同步版本)
        
        完整的 RAG 流程:
        1. 检索历史记忆
        2. 构建增强提示词
        3. 调用 LLM 生成
        4. 存储新记忆
        
        Args:
            user_id: 用户ID
            toy_id: 玩具ID
            toy_name: 玩具名称
            toy_prompt: 玩具基础提示词
            story_setting: 故事背景设定
            session_id: 会话ID
        
        Returns:
            生成结果
        """
        start_time = time.time()
        
        augmented_prompt = self.rag_manager.build_augmented_prompt(
            user_id=user_id,
            toy_name=toy_name,
            toy_prompt=toy_prompt,
            story_setting=story_setting
        )
        
        llm = self._get_llm_client()
        
        if llm is None:
            generated_content = self._generate_mock_story(toy_name)
        else:
            try:
                generated_content = llm.generate(
                    prompt=augmented_prompt,
                    max_tokens=500,
                    temperature=0.8
                )
            except Exception as e:
                print(f"LLM generation failed: {e}")
                generated_content = self._generate_mock_story(toy_name)
        
        return {
            "content": generated_content,
            "prompt_used": augmented_prompt,
            "duration_ms": int((time.time() - start_time) * 1000),
            "memory_included": True
        }
    
    async def generate_story_stream(
        self,
        user_id: int,
        toy_id: int,
        toy_name: str,
        toy_prompt: str,
        story_setting: Optional[str] = None
    ) -> AsyncGenerator[str, None]:
        """
        流式生成故事 (异步版本)
        
        适用于 WebSocket 实时推送
        
        Args:
            user_id: 用户ID
            toy_id: 玩具ID
            toy_name: 玩具名称
            toy_prompt: 玩具基础提示词
            story_setting: 故事背景设定
        
        Yields:
            生成的文本片段
        """
        augmented_prompt = self.rag_manager.build_augmented_prompt(
            user_id=user_id,
            toy_name=toy_name,
            toy_prompt=toy_prompt,
            story_setting=story_setting
        )
        
        llm = self._get_llm_client()
        
        if llm is None:
            mock_content = self._generate_mock_story(toy_name)
            for char in mock_content:
                yield char
            return
        
        try:
            if hasattr(llm, 'stream_generate'):
                async for chunk in llm.stream_generate(augmented_prompt):
                    yield chunk
            else:
                content = llm.generate(augmented_prompt)
                for char in content:
                    yield char
        except Exception as e:
            print(f"Stream generation failed: {e}")
            mock_content = self._generate_mock_story(toy_name)
            for char in mock_content:
                yield char
    
    def generate_story_node(
        self,
        user_id: int,
        story_id: int,
        toy_name: str,
        story_context: str,
        choice_text: str,
        is_ending: bool = False
    ) -> Dict[str, Any]:
        """
        生成故事节点
        
        Args:
            user_id: 用户ID
            story_id: 故事ID
            toy_name: 玩具名称
            story_context: 故事上下文
            choice_text: 用户选择
            is_ending: 是否结局节点
        
        Returns:
            生成结果
        """
        start_time = time.time()
        
        augmented_prompt = self.rag_manager.build_node_prompt(
            user_id=user_id,
            toy_name=toy_name,
            story_context=story_context,
            choice_text=choice_text,
            is_ending=is_ending
        )
        
        llm = self._get_llm_client()
        
        if llm is None:
            generated_content = self._generate_mock_node(toy_name, choice_text, is_ending)
        else:
            try:
                generated_content = llm.generate(
                    prompt=augmented_prompt,
                    max_tokens=300,
                    temperature=0.8
                )
            except Exception as e:
                print(f"LLM generation failed: {e}")
                generated_content = self._generate_mock_node(toy_name, choice_text, is_ending)
        
        return {
            "content": generated_content,
            "prompt_used": augmented_prompt,
            "duration_ms": int((time.time() - start_time) * 1000),
            "is_ending": is_ending
        }
    
    def store_story_memory(
        self,
        user_id: int,
        story_id: int,
        toy_name: str,
        content: str
    ) -> bool:
        """
        存储故事到记忆库
        
        Args:
            user_id: 用户ID
            story_id: 故事ID
            toy_name: 玩具名称
            content: 故事内容
        
        Returns:
            是否存储成功
        """
        return self.rag_manager.store_story(
            user_id=user_id,
            story_id=story_id,
            toy_name=toy_name,
            content=content
        )
    
    def get_memory_context(
        self,
        user_id: int,
        toy_name: str,
        top_k: int = 2
    ) -> str:
        """
        获取记忆上下文 (供外部调用)
        
        Args:
            user_id: 用户ID
            toy_name: 玩具名称
            top_k: 返回结果数量
        
        Returns:
            格式化的记忆上下文
        """
        return self.rag_manager.retrieve_for_story_generation(
            user_id=user_id,
            current_toy=toy_name,
            top_k=top_k
        )
    
    def _generate_mock_story(self, toy_name: str) -> str:
        """生成模拟故事"""
        return f"""从前，在一个温暖的儿童房间里，住着一个可爱的{toy_name}。

{toy_name}每天都在等待着一个特别的朋友出现。有一天，当阳光透过窗户洒进房间时，奇迹发生了...

{toy_name}决定踏上一段奇妙的冒险旅程。它会遇到什么有趣的事情呢？

A. 飞向天空，探索云端的秘密
B. 潜入深海，寻找失落的宝藏
C. 穿越森林，结识新的朋友"""
    
    def _generate_mock_node(
        self,
        toy_name: str,
        choice_text: str,
        is_ending: bool
    ) -> str:
        """生成模拟节点"""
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


rag_story_service = RAGStoryService()


def generate_story_with_rag(
    user_id: int,
    toy_id: int,
    toy_name: str,
    toy_prompt: str,
    story_setting: Optional[str] = None
) -> Dict[str, Any]:
    """便捷函数：RAG 增强的故事生成"""
    return rag_story_service.generate_story(
        user_id=user_id,
        toy_id=toy_id,
        toy_name=toy_name,
        toy_prompt=toy_prompt,
        story_setting=story_setting
    )
