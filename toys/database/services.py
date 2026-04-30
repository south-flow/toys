"""
数据库服务层
提供事务处理和业务逻辑封装

核心功能:
1. 故事生成事务处理 (原子性保证)
2. 用户行为日志记录
3. 家长中心数据查询
"""

from datetime import datetime
from typing import Optional, Dict, Any, List
from contextlib import contextmanager

from sqlalchemy import create_engine, select, func, text
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.exc import SQLAlchemyError

from database.models import (
    Base, User, Role, UserRole, Story, StoryNode, StoryEdge,
    ToysDictionary, InteractionLog, UserDailyStats, ParentStatsDaily
)


class DatabaseConfig:
    """数据库配置"""
    
    def __init__(
        self,
        host: str = "localhost",
        port: int = 3306,
        user: str = "root",
        password: str = "",
        database: str = "toy_story_platform",
        charset: str = "utf8mb4",
        pool_size: int = 10,
        max_overflow: int = 20,
        pool_recycle: int = 3600,
        echo: bool = False
    ):
        self.host = host
        self.port = port
        self.user = user
        self.password = password
        self.database = database
        self.charset = charset
        self.pool_size = pool_size
        self.max_overflow = max_overflow
        self.pool_recycle = pool_recycle
        self.echo = echo
    
    @property
    def url(self) -> str:
        return f"mysql+pymysql://{self.user}:{self.password}@{self.host}:{self.port}/{self.database}?charset={self.charset}"


class DatabaseService:
    """数据库服务类"""
    
    def __init__(self, config: DatabaseConfig):
        self.config = config
        self.engine = create_engine(
            config.url,
            pool_size=config.pool_size,
            max_overflow=config.max_overflow,
            pool_recycle=config.pool_recycle,
            echo=config.echo
        )
        self.SessionLocal = sessionmaker(bind=self.engine, autoflush=False, autocommit=False)
    
    def create_tables(self):
        """创建所有表"""
        Base.metadata.create_all(self.engine)
    
    @contextmanager
    def get_session(self) -> Session:
        """获取数据库会话 (上下文管理器)"""
        session = self.SessionLocal()
        try:
            yield session
            session.commit()
        except Exception:
            session.rollback()
            raise
        finally:
            session.close()
    
    def get_db(self) -> Session:
        """获取数据库会话 (FastAPI依赖注入)"""
        db = self.SessionLocal()
        try:
            yield db
        finally:
            db.close()


class StoryService:
    """故事服务 - 核心事务处理"""
    
    def __init__(self, db: Session):
        self.db = db
    
    def save_generated_story_transaction(
        self,
        user_id: int,
        toy_id: int,
        title: str,
        content: str,
        image_prompt: Optional[str] = None,
        session_id: Optional[str] = None,
        duration_ms: Optional[int] = None
    ) -> Dict[str, Any]:
        """
        保存生成的故事并记录日志，保证事务的原子性 (Atomicity)
        
        事务包含:
        1. 插入故事主表
        2. 插入故事初始节点
        3. 记录埋点日志 (触发数据库Trigger更新统计)
        
        Args:
            user_id: 用户ID
            toy_id: 玩具ID
            title: 故事标题
            content: 故事内容
            image_prompt: 图片生成提示词
            session_id: 会话ID
            duration_ms: 生成耗时(毫秒)
        
        Returns:
            包含story_id和node_id的字典
        
        Raises:
            Exception: 事务失败时抛出异常，已回滚所有操作
        """
        try:
            new_story = Story(
                author_id=user_id,
                primary_toy_id=toy_id,
                title=title,
                status='ongoing'
            )
            self.db.add(new_story)
            self.db.flush()
            
            first_node = StoryNode(
                story_id=new_story.id,
                node_content=content,
                image_prompt=image_prompt,
                is_start=True,
                is_ending=False
            )
            self.db.add(first_node)
            
            log = InteractionLog(
                user_id=user_id,
                session_id=session_id,
                action_type="STORY_GENERATE",
                action_category="STORY",
                resource_type="story",
                resource_id=new_story.id,
                metadata={
                    "toy_id": toy_id,
                    "node_length": len(content),
                    "title": title
                },
                duration_ms=duration_ms,
                is_success=True
            )
            self.db.add(log)
            
            self.db.commit()
            
            return {
                "story_id": new_story.id,
                "node_id": first_node.id,
                "title": title,
                "created_at": new_story.created_at
            }
            
        except SQLAlchemyError as e:
            self.db.rollback()
            error_msg = f"Database Transaction Failed: {str(e)}"
            print(error_msg)
            raise Exception("故事保存失败，已回滚数据。")
    
    def add_story_node(
        self,
        story_id: int,
        content: str,
        from_node_id: int,
        choice_text: str,
        image_prompt: Optional[str] = None,
        is_ending: bool = False,
        user_id: Optional[int] = None,
        session_id: Optional[str] = None
    ) -> Dict[str, Any]:
        """
        添加故事节点并创建连线 (事务处理)
        
        Args:
            story_id: 故事ID
            content: 节点内容
            from_node_id: 来源节点ID
            choice_text: 选择文本
            image_prompt: 图片提示词
            is_ending: 是否结局节点
            user_id: 用户ID (用于日志记录)
            session_id: 会话ID
        
        Returns:
            包含新节点和连线信息的字典
        """
        try:
            new_node = StoryNode(
                story_id=story_id,
                parent_node_id=from_node_id,
                node_content=content,
                image_prompt=image_prompt,
                is_ending=is_ending
            )
            self.db.add(new_node)
            self.db.flush()
            
            edge = StoryEdge(
                story_id=story_id,
                from_node_id=from_node_id,
                to_node_id=new_node.id,
                choice_text=choice_text,
                is_selected=True
            )
            self.db.add(edge)
            
            if user_id:
                log = InteractionLog(
                    user_id=user_id,
                    session_id=session_id,
                    action_type="NODE_CREATE",
                    action_category="STORY",
                    resource_type="story_node",
                    resource_id=new_node.id,
                    metadata={
                        "story_id": story_id,
                        "choice_text": choice_text,
                        "is_ending": is_ending
                    }
                )
                self.db.add(log)
            
            if is_ending:
                story = self.db.get(Story, story_id)
                if story:
                    story.status = 'completed'
            
            self.db.commit()
            
            return {
                "node_id": new_node.id,
                "edge_id": edge.id,
                "is_ending": is_ending
            }
            
        except SQLAlchemyError as e:
            self.db.rollback()
            print(f"Add Story Node Failed: {str(e)}")
            raise Exception("添加故事节点失败，已回滚数据。")
    
    def get_story_with_nodes(self, story_id: int) -> Optional[Dict[str, Any]]:
        """获取故事及其所有节点"""
        story = self.db.get(Story, story_id)
        if not story or story.is_deleted:
            return None
        
        nodes = self.db.execute(
            select(StoryNode)
            .where(StoryNode.story_id == story_id, StoryNode.is_deleted == False)
            .order_by(StoryNode.node_order, StoryNode.id)
        ).scalars().all()
        
        edges = self.db.execute(
            select(StoryEdge).where(StoryEdge.story_id == story_id)
        ).scalars().all()
        
        return {
            "story": {
                "id": story.id,
                "title": story.title,
                "description": story.description,
                "cover_image_url": story.cover_image_url,
                "status": story.status,
                "view_count": story.view_count,
                "created_at": story.created_at.isoformat() if story.created_at else None
            },
            "nodes": [
                {
                    "id": n.id,
                    "parent_node_id": n.parent_node_id,
                    "content": n.node_content,
                    "image_url": n.image_url,
                    "audio_url": n.audio_url,
                    "is_start": n.is_start,
                    "is_ending": n.is_ending
                } for n in nodes
            ],
            "edges": [
                {
                    "id": e.id,
                    "from_node_id": e.from_node_id,
                    "to_node_id": e.to_node_id,
                    "choice_text": e.choice_text,
                    "is_selected": e.is_selected
                } for e in edges
            ]
        }
    
    def get_user_stories(
        self, 
        user_id: int, 
        limit: int = 20, 
        offset: int = 0
    ) -> List[Dict[str, Any]]:
        """获取用户的故事列表"""
        result = self.db.execute(
            select(Story, ToysDictionary)
            .join(ToysDictionary, Story.primary_toy_id == ToysDictionary.id)
            .where(Story.author_id == user_id, Story.is_deleted == False)
            .order_by(Story.updated_at.desc())
            .limit(limit)
            .offset(offset)
        ).all()
        
        stories = []
        for story, toy in result:
            node_count = self.db.execute(
                select(func.count())
                .select_from(StoryNode)
                .where(StoryNode.story_id == story.id, StoryNode.is_deleted == False)
            ).scalar()
            
            stories.append({
                "id": story.id,
                "title": story.title,
                "cover_image_url": story.cover_image_url,
                "status": story.status,
                "view_count": story.view_count,
                "primary_toy_name": toy.toy_name,
                "node_count": node_count,
                "created_at": story.created_at.isoformat() if story.created_at else None,
                "updated_at": story.updated_at.isoformat() if story.updated_at else None
            })
        
        return stories


class ParentCenterService:
    """家长中心服务"""
    
    def __init__(self, db: Session):
        self.db = db
    
    def get_children_dashboard(self, parent_id: int) -> List[Dict[str, Any]]:
        """
        获取家长中心仪表盘数据
        直接查询视图 v_parent_dashboard
        """
        result = self.db.execute(
            text("""
                SELECT 
                    child_id, child_username, child_name, child_avatar,
                    parent_id, today_stories, today_camera_scans,
                    today_nodes, today_duration_seconds, child_created_at
                FROM v_parent_dashboard
                WHERE parent_id = :parent_id
            """),
            {"parent_id": parent_id}
        ).mappings().all()
        
        return [dict(row) for row in result]
    
    def get_child_weekly_report(
        self, 
        parent_id: int, 
        year_week: Optional[str] = None
    ) -> List[Dict[str, Any]]:
        """获取儿童周报数据"""
        if year_week:
            result = self.db.execute(
                text("""
                    SELECT * FROM v_child_weekly_report
                    WHERE parent_id = :parent_id AND year_week = :year_week
                """),
                {"parent_id": parent_id, "year_week": year_week}
            ).mappings().all()
        else:
            result = self.db.execute(
                text("""
                    SELECT * FROM v_child_weekly_report
                    WHERE parent_id = :parent_id
                    ORDER BY year_week DESC
                """),
                {"parent_id": parent_id}
            ).mappings().all()
        
        return [dict(row) for row in result]
    
    def get_child_history(
        self,
        child_id: int,
        start_date: Optional[datetime] = None,
        end_date: Optional[datetime] = None,
        limit: int = 30
    ) -> List[Dict[str, Any]]:
        """获取儿童历史统计数据"""
        query = select(UserDailyStats).where(UserDailyStats.user_id == child_id)
        
        if start_date:
            query = query.where(UserDailyStats.stat_date >= start_date)
        if end_date:
            query = query.where(UserDailyStats.stat_date <= end_date)
        
        query = query.order_by(UserDailyStats.stat_date.desc()).limit(limit)
        
        result = self.db.execute(query).scalars().all()
        
        return [
            {
                "date": row.stat_date.isoformat() if row.stat_date else None,
                "stories": row.story_generated_count,
                "camera_scans": row.camera_used_count,
                "nodes": row.node_created_count,
                "duration_seconds": row.total_duration_seconds
            }
            for row in result
        ]


class InteractionLogService:
    """用户行为日志服务"""
    
    def __init__(self, db: Session):
        self.db = db
    
    def log_action(
        self,
        user_id: int,
        action_type: str,
        action_category: Optional[str] = None,
        resource_type: Optional[str] = None,
        resource_id: Optional[int] = None,
        metadata: Optional[Dict] = None,
        session_id: Optional[str] = None,
        duration_ms: Optional[int] = None,
        is_success: bool = True,
        error_message: Optional[str] = None
    ) -> int:
        """
        记录用户行为日志
        插入后会触发数据库触发器自动更新统计表
        """
        log = InteractionLog(
            user_id=user_id,
            session_id=session_id,
            action_type=action_type,
            action_category=action_category,
            resource_type=resource_type,
            resource_id=resource_id,
            metadata=metadata,
            duration_ms=duration_ms,
            is_success=is_success,
            error_message=error_message
        )
        self.db.add(log)
        self.db.commit()
        
        return log.id
    
    def log_camera_scan(
        self,
        user_id: int,
        toy_id: Optional[int] = None,
        confidence: Optional[float] = None,
        session_id: Optional[str] = None,
        duration_ms: Optional[int] = None
    ) -> int:
        """记录相机扫描行为"""
        return self.log_action(
            user_id=user_id,
            action_type="CAMERA_SCAN",
            action_category="TOY",
            resource_type="toy",
            resource_id=toy_id,
            session_id=session_id,
            duration_ms=duration_ms,
            metadata={"toy_id": toy_id, "confidence": confidence}
        )
