"""
RAG 长期记忆系统
基于 ChromaDB 的向量检索与提示词增强

核心功能:
1. store_story_to_memory: 将故事存入向量数据库
2. retrieve_past_memories: 检索相关历史记忆
3. build_augmented_prompt: 构建增强型提示词

使用方式:
    from rag_memory import RAGMemoryManager
    
    manager = RAGMemoryManager()
    
    # 存储记忆
    manager.store_story(user_id=1, story_id=100, toy_name="奥特曼", content="...")
    
    # 检索记忆
    memories = manager.retrieve(user_id=1, query="奥特曼的冒险")
"""

import os
import hashlib
from datetime import datetime
from typing import Optional, List, Dict, Any

import chromadb
from chromadb.config import Settings
from chromadb.utils import embedding_functions


class RAGMemoryConfig:
    """RAG 记忆系统配置"""
    
    def __init__(
        self,
        persist_directory: str = "./chroma_data",
        collection_name: str = "child_story_memories",
        embedding_model: str = "paraphrase-multilingual-MiniLM-L12-v2",
        enable_persistence: bool = True
    ):
        self.persist_directory = persist_directory
        self.collection_name = collection_name
        self.embedding_model = embedding_model
        self.enable_persistence = enable_persistence


class RAGMemoryManager:
    """
    RAG 记忆管理器
    
    作为 AI 的"海马体"，负责:
    - 将孩子过去的故事存入向量数据库
    - 根据当前情境检索相关历史记忆
    - 构建增强型提示词
    """
    
    def __init__(self, config: Optional[RAGMemoryConfig] = None):
        self.config = config or RAGMemoryConfig()
        self._init_chroma()
    
    def _init_chroma(self):
        """初始化 ChromaDB 客户端和集合"""
        if self.config.enable_persistence:
            os.makedirs(self.config.persist_directory, exist_ok=True)
            self.chroma_client = chromadb.PersistentClient(
                path=self.config.persist_directory,
                settings=Settings(anonymized_telemetry=False)
            )
        else:
            self.chroma_client = chromadb.Client()
        
        self.embedding_function = embedding_functions.SentenceTransformerEmbeddingFunction(
            model_name=self.config.embedding_model
        )
        
        self.collection = self.chroma_client.get_or_create_collection(
            name=self.config.collection_name,
            embedding_function=self.embedding_function,
            metadata={"description": "儿童故事长期记忆库"}
        )
    
    def store_story(
        self,
        user_id: int,
        story_id: int,
        toy_name: str,
        content: str,
        summary: Optional[str] = None,
        metadata: Optional[Dict[str, Any]] = None
    ) -> bool:
        """
        存入记忆：将故事存入向量数据库
        
        Args:
            user_id: 用户ID
            story_id: 故事ID
            toy_name: 玩具名称
            content: 故事内容
            summary: 故事摘要 (可选，不提供则自动截取)
            metadata: 额外元数据
        
        Returns:
            是否存储成功
        """
        try:
            if summary is None:
                summary = self._extract_summary(content)
            
            document_text = f"孩子用玩具【{toy_name}】经历了这样的故事：{summary}"
            
            doc_id = f"story_{user_id}_{story_id}"
            
            doc_metadata = {
                "user_id": user_id,
                "story_id": story_id,
                "toy_name": toy_name,
                "created_at": datetime.now().isoformat(),
                "content_length": len(content)
            }
            
            if metadata:
                doc_metadata.update(metadata)
            
            self.collection.upsert(
                documents=[document_text],
                metadatas=[doc_metadata],
                ids=[doc_id]
            )
            
            print(f"成功将故事 {story_id} 写入向量记忆库 (用户: {user_id})")
            return True
            
        except Exception as e:
            print(f"写入记忆库失败: {e}")
            return False
    
    def store_interaction(
        self,
        user_id: int,
        session_id: str,
        toy_name: str,
        interaction_type: str,
        content: str,
        metadata: Optional[Dict[str, Any]] = None
    ) -> bool:
        """
        存入交互记忆：记录用户与玩具的互动
        
        Args:
            user_id: 用户ID
            session_id: 会话ID
            toy_name: 玩具名称
            interaction_type: 交互类型
            content: 交互内容
            metadata: 额外元数据
        
        Returns:
            是否存储成功
        """
        try:
            document_text = f"在{interaction_type}中，孩子与【{toy_name}】互动：{content}"
            
            doc_id = f"interaction_{user_id}_{session_id}_{hashlib.md5(content.encode()).hexdigest()[:8]}"
            
            doc_metadata = {
                "user_id": user_id,
                "session_id": session_id,
                "toy_name": toy_name,
                "interaction_type": interaction_type,
                "created_at": datetime.now().isoformat()
            }
            
            if metadata:
                doc_metadata.update(metadata)
            
            self.collection.upsert(
                documents=[document_text],
                metadatas=[doc_metadata],
                ids=[doc_id]
            )
            
            return True
            
        except Exception as e:
            print(f"写入交互记忆失败: {e}")
            return False
    
    def retrieve(
        self,
        user_id: int,
        query: str,
        top_k: int = 3,
        toy_filter: Optional[str] = None,
        include_scores: bool = False
    ) -> List[Dict[str, Any]]:
        """
        唤醒记忆：检索相关历史记忆
        
        Args:
            user_id: 用户ID
            query: 查询文本
            top_k: 返回结果数量
            toy_filter: 玩具名称过滤 (可选)
            include_scores: 是否包含相似度分数
        
        Returns:
            检索结果列表
        """
        try:
            where_filter = {"user_id": user_id}
            
            if toy_filter:
                where_filter["toy_name"] = toy_filter
            
            results = self.collection.query(
                query_texts=[query],
                n_results=top_k,
                where=where_filter,
                include=["documents", "metadatas", "distances"]
            )
            
            documents = results.get('documents', [[]])[0]
            metadatas = results.get('metadatas', [[]])[0]
            distances = results.get('distances', [[]])[0]
            
            memories = []
            for i, doc in enumerate(documents):
                memory = {
                    "content": doc,
                    "metadata": metadatas[i] if i < len(metadatas) else {}
                }
                if include_scores and i < len(distances):
                    memory["distance"] = distances[i]
                memories.append(memory)
            
            return memories
            
        except Exception as e:
            print(f"检索记忆库失败: {e}")
            return []
    
    def retrieve_for_story_generation(
        self,
        user_id: int,
        current_toy: str,
        top_k: int = 2
    ) -> str:
        """
        为故事生成检索相关记忆
        
        Args:
            user_id: 用户ID
            current_toy: 当前玩具名称
            top_k: 返回结果数量
        
        Returns:
            格式化的记忆上下文字符串
        """
        query_text = f"关于【{current_toy}】或者奇妙冒险的故事"
        
        memories = self.retrieve(
            user_id=user_id,
            query=query_text,
            top_k=top_k
        )
        
        if not memories:
            return "这是孩子第一次在这个世界冒险，一切都是新鲜的开始。"
        
        memory_lines = []
        for i, mem in enumerate(memories, 1):
            memory_lines.append(f"{i}. {mem['content']}")
        
        return "\n".join(memory_lines)
    
    def build_augmented_prompt(
        self,
        user_id: int,
        toy_name: str,
        toy_prompt: str,
        story_setting: Optional[str] = None,
        include_memories: bool = True
    ) -> str:
        """
        构建增强型提示词 (RAG 核心)
        
        Args:
            user_id: 用户ID
            toy_name: 玩具名称
            toy_prompt: 玩具基础提示词
            story_setting: 故事背景设定
            include_memories: 是否包含历史记忆
        
        Returns:
            增强后的提示词
        """
        memory_context = ""
        if include_memories:
            memory_context = self.retrieve_for_story_generation(
                user_id=user_id,
                current_toy=toy_name
            )
        
        setting = story_setting or "一个温暖的儿童房间"
        
        prompt = f"""你是一个温柔的儿童故事大王，专门为3-8岁的孩子创作有趣的故事。

【关于孩子的记忆】：
{memory_context}

【当前情境】：
孩子现在手里拿起了玩具【{toy_name}】。
{toy_prompt}

【故事背景】：
{setting}

【你的任务】：
请结合孩子过去的回忆（如果回忆相关的话，可以安排老朋友返场！），为他创作一个新的冒险故事。

【要求】：
1. 语言要生动有趣，适合3-8岁儿童
2. 故事长度约200-300字
3. 内容积极向上，温馨有趣
4. 在结尾给出2-3个互动选择，让孩子决定故事走向
5. 选择格式为：
   A. 第一个选择
   B. 第二个选择
   C. 第三个选择

请直接开始讲述故事："""
        
        return prompt
    
    def build_node_prompt(
        self,
        user_id: int,
        toy_name: str,
        story_context: str,
        choice_text: str,
        is_ending: bool = False
    ) -> str:
        """
        构建节点生成提示词
        
        Args:
            user_id: 用户ID
            toy_name: 玩具名称
            story_context: 故事上下文
            choice_text: 用户选择
            is_ending: 是否结局节点
        
        Returns:
            节点生成提示词
        """
        memory_context = self.retrieve_for_story_generation(
            user_id=user_id,
            current_toy=toy_name,
            top_k=1
        )
        
        ending_hint = "这是故事的结局，请给出一个温馨、圆满的结尾，让孩子感受到快乐和满足。" if is_ending else "请继续发展故事，并在结尾给出2-3个新的选择选项。"
        
        prompt = f"""你是一个专业的儿童故事作家，正在为孩子续写一个互动故事。

【孩子的历史记忆】：
{memory_context}

【之前的故事】：
{story_context}

【孩子的选择】：
{choice_text}

【要求】：
1. 续写内容约100-150字
2. {ending_hint}
3. 内容积极向上，适合3-8岁儿童
4. 如果不是结局，选择格式为：
   A. 第一个选择
   B. 第二个选择
   C. 第三个选择

请直接输出续写内容："""
        
        return prompt
    
    def _extract_summary(self, content: str, max_length: int = 200) -> str:
        """提取故事摘要"""
        if len(content) <= max_length:
            return content
        
        sentences = content.replace('。', '。\n').replace('！', '！\n').replace('？', '？\n').split('\n')
        
        summary = ""
        for sentence in sentences:
            if len(summary) + len(sentence) <= max_length:
                summary += sentence
            else:
                break
        
        return summary.strip() or content[:max_length]
    
    def get_user_memory_count(self, user_id: int) -> int:
        """获取用户记忆数量"""
        try:
            results = self.collection.get(
                where={"user_id": user_id}
            )
            return len(results.get('ids', []))
        except Exception:
            return 0
    
    def clear_user_memories(self, user_id: int) -> bool:
        """清除用户所有记忆"""
        try:
            results = self.collection.get(
                where={"user_id": user_id}
            )
            
            ids = results.get('ids', [])
            if ids:
                self.collection.delete(ids=ids)
            
            return True
        except Exception as e:
            print(f"清除记忆失败: {e}")
            return False


rag_memory_manager = RAGMemoryManager()


def store_story_to_memory(
    user_id: int,
    story_id: int,
    toy_name: str,
    story_summary: str
) -> bool:
    """便捷函数：存入记忆"""
    return rag_memory_manager.store_story(
        user_id=user_id,
        story_id=story_id,
        toy_name=toy_name,
        content=story_summary,
        summary=story_summary
    )


def retrieve_past_memories(
    user_id: int,
    current_toy: str,
    top_k: int = 2
) -> str:
    """便捷函数：唤醒记忆"""
    return rag_memory_manager.retrieve_for_story_generation(
        user_id=user_id,
        current_toy=current_toy,
        top_k=top_k
    )


def build_rag_prompt(
    user_id: int,
    toy_name: str,
    toy_prompt: str,
    story_setting: Optional[str] = None
) -> str:
    """便捷函数：构建增强提示词"""
    return rag_memory_manager.build_augmented_prompt(
        user_id=user_id,
        toy_name=toy_name,
        toy_prompt=toy_prompt,
        story_setting=story_setting
    )
