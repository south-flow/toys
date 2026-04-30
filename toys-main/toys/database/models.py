"""
SQLAlchemy ORM 模型定义
企业级故事平台数据库模型

使用方式:
    from database.models import Base, User, Story, StoryNode, InteractionLog
"""

from datetime import datetime
from typing import Optional, List
from sqlalchemy import (
    Column, BigInteger, Integer, String, Text, Boolean, 
    DateTime, Date, Enum, ForeignKey, JSON, DECIMAL, TIMESTAMP,
    func, text
)
from sqlalchemy.orm import relationship, DeclarativeBase, Mapped, mapped_column
from sqlalchemy.ext.declarative import declared_attr


class Base(DeclarativeBase):
    """SQLAlchemy 2.0 声明式基类"""
    pass


class TimestampMixin:
    """时间戳混入类"""
    
    @declared_attr
    def created_at(cls):
        return Column(TIMESTAMP, server_default=func.current_timestamp(), nullable=False)
    
    @declared_attr
    def updated_at(cls):
        return Column(
            TIMESTAMP, 
            server_default=text('CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP'),
            nullable=False
        )


class SoftDeleteMixin:
    """软删除混入类"""
    
    @declared_attr
    def is_deleted(cls):
        return Column(Boolean, default=False, nullable=False)


class Role(Base, TimestampMixin):
    """角色表"""
    __tablename__ = 'roles'
    
    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    role_name: Mapped[str] = mapped_column(String(50), unique=True, nullable=False)
    description: Mapped[Optional[str]] = mapped_column(String(255))
    is_deleted: Mapped[bool] = mapped_column(Boolean, default=False)
    
    users: Mapped[List["UserRole"]] = relationship("UserRole", back_populates="role")


class User(Base, TimestampMixin, SoftDeleteMixin):
    """用户表"""
    __tablename__ = 'users'
    
    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    username: Mapped[str] = mapped_column(String(50), unique=True, nullable=False)
    password_hash: Mapped[str] = mapped_column(String(255), nullable=False)
    email: Mapped[Optional[str]] = mapped_column(String(100))
    phone: Mapped[Optional[str]] = mapped_column(String(20))
    nickname: Mapped[Optional[str]] = mapped_column(String(50))
    avatar_url: Mapped[Optional[str]] = mapped_column(String(512))
    parent_id: Mapped[Optional[int]] = mapped_column(BigInteger, ForeignKey('users.id', ondelete='CASCADE'))
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)
    last_login_at: Mapped[Optional[datetime]] = mapped_column(TIMESTAMP, nullable=True)
    
    parent: Mapped[Optional["User"]] = relationship("User", remote_side=[id], backref="children")
    roles: Mapped[List["UserRole"]] = relationship("UserRole", back_populates="user")
    stories: Mapped[List["Story"]] = relationship("Story", back_populates="author")
    interaction_logs: Mapped[List["InteractionLog"]] = relationship("InteractionLog", back_populates="user")


class UserRole(Base):
    """用户-角色关联表"""
    __tablename__ = 'user_roles'
    
    user_id: Mapped[int] = mapped_column(BigInteger, ForeignKey('users.id', ondelete='CASCADE'), primary_key=True)
    role_id: Mapped[int] = mapped_column(Integer, ForeignKey('roles.id', ondelete='CASCADE'), primary_key=True)
    assigned_at: Mapped[datetime] = mapped_column(TIMESTAMP, server_default=func.current_timestamp())
    assigned_by: Mapped[Optional[int]] = mapped_column(BigInteger, ForeignKey('users.id', ondelete='SET NULL'))
    
    user: Mapped["User"] = relationship("User", back_populates="roles")
    role: Mapped["Role"] = relationship("Role", back_populates="users")


class ToysDictionary(Base, TimestampMixin, SoftDeleteMixin):
    """玩具图鉴表"""
    __tablename__ = 'toys_dictionary'
    
    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    toy_code: Mapped[str] = mapped_column(String(50), unique=True, nullable=False)
    toy_name: Mapped[str] = mapped_column(String(100), nullable=False)
    toy_category: Mapped[Optional[str]] = mapped_column(String(50))
    base_prompt: Mapped[Optional[str]] = mapped_column(Text)
    image_url: Mapped[Optional[str]] = mapped_column(String(512))
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)
    
    stories: Mapped[List["Story"]] = relationship("Story", back_populates="primary_toy")


class Story(Base, TimestampMixin, SoftDeleteMixin):
    """故事主表"""
    __tablename__ = 'stories'
    
    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    author_id: Mapped[int] = mapped_column(BigInteger, ForeignKey('users.id'), nullable=False)
    primary_toy_id: Mapped[int] = mapped_column(Integer, ForeignKey('toys_dictionary.id'), nullable=False)
    title: Mapped[str] = mapped_column(String(255), nullable=False)
    description: Mapped[Optional[str]] = mapped_column(Text)
    cover_image_url: Mapped[Optional[str]] = mapped_column(String(512))
    status: Mapped[str] = mapped_column(
        Enum('draft', 'ongoing', 'completed', 'archived'), 
        default='ongoing'
    )
    view_count: Mapped[int] = mapped_column(Integer, default=0)
    is_public: Mapped[bool] = mapped_column(Boolean, default=True)
    
    author: Mapped["User"] = relationship("User", back_populates="stories")
    primary_toy: Mapped["ToysDictionary"] = relationship("ToysDictionary", back_populates="stories")
    nodes: Mapped[List["StoryNode"]] = relationship("StoryNode", back_populates="story", cascade="all, delete-orphan")
    edges: Mapped[List["StoryEdge"]] = relationship("StoryEdge", back_populates="story", cascade="all, delete-orphan")


class StoryNode(Base, TimestampMixin, SoftDeleteMixin):
    """故事节点表"""
    __tablename__ = 'story_nodes'
    
    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    story_id: Mapped[int] = mapped_column(BigInteger, ForeignKey('stories.id', ondelete='CASCADE'), nullable=False)
    parent_node_id: Mapped[Optional[int]] = mapped_column(BigInteger, ForeignKey('story_nodes.id', ondelete='SET NULL'))
    node_order: Mapped[int] = mapped_column(Integer, default=0)
    node_content: Mapped[str] = mapped_column(Text, nullable=False)
    image_prompt: Mapped[Optional[str]] = mapped_column(Text)
    image_url: Mapped[Optional[str]] = mapped_column(String(512))
    audio_url: Mapped[Optional[str]] = mapped_column(String(512))
    is_ending: Mapped[bool] = mapped_column(Boolean, default=False)
    is_start: Mapped[bool] = mapped_column(Boolean, default=False)
    
    story: Mapped["Story"] = relationship("Story", back_populates="nodes")
    parent_node: Mapped[Optional["StoryNode"]] = relationship("StoryNode", remote_side=[id], backref="child_nodes")
    outgoing_edges: Mapped[List["StoryEdge"]] = relationship(
        "StoryEdge", 
        foreign_keys="StoryEdge.from_node_id",
        back_populates="from_node"
    )
    incoming_edges: Mapped[List["StoryEdge"]] = relationship(
        "StoryEdge", 
        foreign_keys="StoryEdge.to_node_id",
        back_populates="to_node"
    )


class StoryEdge(Base):
    """故事连线表"""
    __tablename__ = 'story_edges'
    
    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    story_id: Mapped[int] = mapped_column(BigInteger, ForeignKey('stories.id', ondelete='CASCADE'), nullable=False)
    from_node_id: Mapped[int] = mapped_column(BigInteger, ForeignKey('story_nodes.id', ondelete='CASCADE'), nullable=False)
    to_node_id: Mapped[int] = mapped_column(BigInteger, ForeignKey('story_nodes.id', ondelete='CASCADE'), nullable=False)
    choice_text: Mapped[str] = mapped_column(String(255), nullable=False)
    choice_order: Mapped[int] = mapped_column(Integer, default=0)
    is_selected: Mapped[bool] = mapped_column(Boolean, default=False)
    created_at: Mapped[datetime] = mapped_column(TIMESTAMP, server_default=func.current_timestamp())
    
    story: Mapped["Story"] = relationship("Story", back_populates="edges")
    from_node: Mapped["StoryNode"] = relationship("StoryNode", foreign_keys=[from_node_id], back_populates="outgoing_edges")
    to_node: Mapped["StoryNode"] = relationship("StoryNode", foreign_keys=[to_node_id], back_populates="incoming_edges")


class InteractionLog(Base):
    """用户行为日志表"""
    __tablename__ = 'interaction_logs'
    
    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(BigInteger, ForeignKey('users.id', ondelete='CASCADE'), nullable=False)
    session_id: Mapped[Optional[str]] = mapped_column(String(36))
    action_type: Mapped[str] = mapped_column(String(50), nullable=False)
    action_category: Mapped[Optional[str]] = mapped_column(String(50))
    resource_type: Mapped[Optional[str]] = mapped_column(String(50))
    resource_id: Mapped[Optional[int]] = mapped_column(BigInteger)
    metadata: Mapped[Optional[dict]] = mapped_column(JSON)
    ip_address: Mapped[Optional[str]] = mapped_column(String(45))
    user_agent: Mapped[Optional[str]] = mapped_column(String(512))
    duration_ms: Mapped[Optional[int]] = mapped_column(Integer)
    is_success: Mapped[bool] = mapped_column(Boolean, default=True)
    error_message: Mapped[Optional[str]] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(TIMESTAMP, server_default=func.current_timestamp())
    
    user: Mapped["User"] = relationship("User", back_populates="interaction_logs")


class UserDailyStats(Base):
    """用户每日统计表"""
    __tablename__ = 'user_daily_stats'
    
    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(BigInteger, ForeignKey('users.id', ondelete='CASCADE'), nullable=False)
    stat_date: Mapped[datetime] = mapped_column(Date, nullable=False)
    story_generated_count: Mapped[int] = mapped_column(Integer, default=0)
    camera_used_count: Mapped[int] = mapped_column(Integer, default=0)
    node_created_count: Mapped[int] = mapped_column(Integer, default=0)
    total_duration_seconds: Mapped[int] = mapped_column(Integer, default=0)
    updated_at: Mapped[datetime] = mapped_column(
        TIMESTAMP, 
        server_default=text('CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP')
    )
    
    __table_args__ = (
        {'unique_constraint': ('user_id', 'stat_date')},
    )


class ParentStatsDaily(Base):
    """家长监控每日统计表"""
    __tablename__ = 'parent_stats_daily'
    
    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(BigInteger, ForeignKey('users.id', ondelete='CASCADE'), nullable=False)
    parent_id: Mapped[int] = mapped_column(BigInteger, ForeignKey('users.id', ondelete='CASCADE'), nullable=False)
    stat_date: Mapped[datetime] = mapped_column(Date, nullable=False)
    total_story_count: Mapped[int] = mapped_column(Integer, default=0)
    total_node_count: Mapped[int] = mapped_column(Integer, default=0)
    total_scan_count: Mapped[int] = mapped_column(Integer, default=0)
    total_duration_seconds: Mapped[int] = mapped_column(Integer, default=0)
    avg_session_duration: Mapped[Optional[float]] = mapped_column(DECIMAL(10, 2))
    most_used_toy_id: Mapped[Optional[int]] = mapped_column(Integer, ForeignKey('toys_dictionary.id', ondelete='SET NULL'))
    created_at: Mapped[datetime] = mapped_column(TIMESTAMP, server_default=func.current_timestamp())
    updated_at: Mapped[datetime] = mapped_column(
        TIMESTAMP, 
        server_default=text('CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP')
    )
    
    __table_args__ = (
        {'unique_constraint': ('user_id', 'stat_date')},
    )
