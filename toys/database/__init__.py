"""
数据库模块
提供 SQLAlchemy ORM 模型和业务服务

使用示例:
    from database import DatabaseService, DatabaseConfig, StoryService
    
    config = DatabaseConfig(host="localhost", user="root", password="xxx")
    db_service = DatabaseService(config)
    
    with db_service.get_session() as session:
        story_service = StoryService(session)
        result = story_service.save_generated_story_transaction(
            user_id=1, toy_id=1, title="奥特曼历险记", content="..."
        )
"""

from database.models import (
    Base,
    User,
    Role,
    UserRole,
    Story,
    StoryNode,
    StoryEdge,
    ToysDictionary,
    InteractionLog,
    UserDailyStats,
    ParentStatsDaily,
)

from database.services import (
    DatabaseConfig,
    DatabaseService,
    StoryService,
    ParentCenterService,
    InteractionLogService,
)

__all__ = [
    "Base",
    "User",
    "Role", 
    "UserRole",
    "Story",
    "StoryNode",
    "StoryEdge",
    "ToysDictionary",
    "InteractionLog",
    "UserDailyStats",
    "ParentStatsDaily",
    "DatabaseConfig",
    "DatabaseService",
    "StoryService",
    "ParentCenterService",
    "InteractionLogService",
]
