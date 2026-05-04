# Toy AI - 玩具智能对话系统

<div align="center">

**将普通玩具变成由AI驱动的智能对话伙伴**

[![Python](https://img.shields.io/badge/Python-3.8+-blue.svg)](https://www.python.org/)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.104+-green.svg)](https://fastapi.tiangolo.com/)
[![License](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

</div>

## 📖 项目简介

Toy AI 是一个创新的AI玩具系统，通过计算机视觉、大语言模型和语音合成技术，让普通玩具"活"起来：

- 🎥 **视觉感知**：实时识别玩具和场景
- 🧠 **智能对话**：基于LLM的自然交互
- 🗣️ **语音交互**：TTS语音合成 + ASR语音识别
- 📱 **移动端支持**：提供完整的RESTful API和WebSocket接口
- 🗄️ **企业级架构**：MySQL数据库 + Celery异步任务 + RAG记忆系统

## ✨ 核心功能

### 1. 角色识别与创建
- 自动识别知名角色（皮卡丘、哆啦A梦等）
- 为未知玩具创建独特的角色设定（名字、性格、背景故事）
- 支持VLM视觉语言模型进行精准识别

### 2. 智能对话
- 基于场景的上下文对话
- 记忆历史对话内容
- 两种模式：角色扮演 / 故事讲述

### 3. 实时交互
- 低延迟异步处理
- 流式TTS边生成边播放
- 持续对话支持

### 4. 移动端集成
- RESTful API接口
- WebSocket实时通信
- 会话管理

### 5. 企业级数据库架构 🆕
- MySQL 关系型数据库
- RBAC 角色权限系统
- 多分支故事树存储
- 触发器自动统计
- 家长监控视图

### 6. 异步任务系统 🆕
- Celery + Redis 异步任务队列
- 非阻塞故事生成
- 任务状态轮询
- 定时任务调度

### 7. RAG 长期记忆 🆕
- ChromaDB 向量数据库
- 语义相似度检索
- 历史记忆增强生成
- 个性化故事体验

## 🏗️ 项目架构

```
toys/
├── config/                     # 配置文件
│   ├── prompts/               # 提示词模板
│   │   ├── role_base.yaml
│   │   ├── story_teller.yaml
│   │   ├── character_recognition.yaml
│   │   └── custom_vlm_prompts.yaml
│   ├── enterprise_schema.sql  # 企业级数据库架构 🆕
│   ├── mysql_init.sql         # MySQL初始化脚本
│   └── settings.py            # 全局配置
│
├── database/                   # 数据库模块 🆕
│   ├── __init__.py
│   ├── models.py              # SQLAlchemy ORM模型
│   └── services.py            # 数据库服务层（事务处理）
│
├── api/                        # API路由 🆕
│   ├── __init__.py
│   └── async_routes.py        # 异步任务API接口
│
├── src/                        # 核心源码
│   ├── vision/                # 视觉模块
│   │   ├── detector.py        # YOLO物体检测
│   │   ├── scene_describer.py # 场景描述
│   │   ├── vlm_describer.py   # VLM视觉语言模型
│   │   └── adaptive_describer.py
│   ├── language/              # 语言模块
│   │   ├── llm_client.py      # LLM客户端
│   │   ├── prompt_builder.py  # 提示词构建
│   │   └── response_parser.py # 响应解析
│   ├── audio/                 # 音频模块
│   │   ├── tts_engine.py      # 文本转语音
│   │   ├── asr_engine.py      # 语音识别
│   │   └── player.py          # 音频播放
│   ├── pipeline/              # 流水线
│   │   ├── async_pipeline.py  # 异步处理管道
│   │   ├── smart_pipeline.py  # 智能管道
│   │   └── orchestrator.py    # 编排器
│   ├── memory/                # 记忆管理
│   │   └── memory_manager.py  # MySQL记忆管理
│   ├── training/              # 模型训练
│   │   ├── base_trainer.py
│   │   └── trainers.py
│   └── utils/                 # 工具函数
│       ├── helpers.py
│       └── logger.py
│
├── scripts/                    # 工具脚本
│   ├── download_models.py     # 模型下载
│   ├── run_demo.py            # 演示运行
│   └── smart_vision_demo.py   # 智能视觉演示
│
├── test/                       # 测试文件
│   ├── test_vision.py
│   ├── test_language.py
│   ├── test_audio.py
│   └── test_pipeline.py
│
├── outputs/                    # 输出文件
│   └── audio/                 # 生成的音频文件
│
├── data/                       # 数据文件
│   └── models/                # 模型权重
│
├── app.py                      # FastAPI主服务
├── celery_app.py               # Celery配置 🆕
├── tasks.py                    # 异步任务定义 🆕
├── rag_memory.py               # RAG记忆系统 🆕
├── rag_story_service.py        # RAG故事服务 🆕
└── requirements.txt            # Python依赖
```

## 🚀 快速开始

### 1. 环境准备

```bash
# 克隆项目
git clone https://github.com/south-flow/toys.git
cd toys-main

# 创建虚拟环境
python -m venv venv
source venv/bin/activate  # Windows: venv\Scripts\activate

# 安装依赖
pip install -r requirements.txt
```

### 2. 配置API密钥

```bash
# Windows
set DASHSCOPE_API_KEY=your_api_key_here

# Linux/macOS
export DASHSCOPE_API_KEY=your_api_key_here
```

### 3. 启动服务

#### 启动 Redis（异步任务需要）
```bash
redis-server
```

#### 启动 MySQL（数据库需要）
```bash
# 创建数据库
mysql -u root -p < toys/config/enterprise_schema.sql
```

#### 启动 Celery Worker
```bash
cd toys
celery -A celery_app worker --loglevel=info
```

#### 启动 FastAPI
```bash
cd toys
uvicorn app:app --host 0.0.0.0 --port 8000 --reload
```

访问 http://localhost:8000/docs 查看API文档

## 📱 API 接口

### 异步故事生成 API 🆕

#### 1. 触发故事生成
```http
POST /api/v1/story/generate
Content-Type: application/json

{
  "user_id": 1,
  "toy_id": 1,
  "toy_name": "奥特曼",
  "base_prompt": "你是一个勇敢的奥特曼...",
  "enable_rag": true
}
```

响应：
```json
{
  "message": "故事生成任务已提交 (RAG增强)",
  "task_id": "abc123..."
}
```

#### 2. 查询任务状态
```http
GET /api/v1/story/status/{task_id}
```

响应：
```json
{
  "task_id": "abc123...",
  "status": "SUCCESS",
  "result": {
    "story_id": 100,
    "content": "从前有一个勇敢的奥特曼...",
    "memory_context": "孩子用玩具【奥特曼】经历了..."
  }
}
```

### WebSocket 实时通信
```javascript
const ws = new WebSocket('ws://localhost:8000/ws/chat/<session_id>');

ws.onopen = () => {
  ws.send(JSON.stringify({
    type: 'frame',
    image: base64Image,
    text: '你好'
  }));
};

ws.onmessage = (event) => {
  const data = JSON.parse(event.data);
  console.log('AI回复:', data.text);
};
```

## 🗄️ 数据库架构

### 核心表结构

| 模块 | 表名 | 说明 |
|------|------|------|
| 用户系统 | `users` | 用户表（家长/儿童账户） |
| 用户系统 | `roles` | 角色表（RBAC权限） |
| 故事系统 | `stories` | 故事主表 |
| 故事系统 | `story_nodes` | 故事节点（树状结构） |
| 故事系统 | `story_edges` | 故事连线（用户选择） |
| 玩具系统 | `toys_dictionary` | 玩具图鉴 |
| 统计系统 | `interaction_logs` | 用户行为日志 |
| 统计系统 | `user_daily_stats` | 每日统计聚合 |

### 触发器
- `trg_after_log_insert`: 自动更新每日统计

### 视图
- `v_parent_dashboard`: 家长中心仪表盘
- `v_story_detail`: 故事详情
- `v_child_weekly_report`: 儿童周报

## 🧠 RAG 记忆系统

### 工作流程

```
1. Retrieve  → 从向量数据库检索相关历史记忆
2. Augment   → 将记忆注入 LLM 提示词
3. Generate  → 调用 LLM 生成故事
4. Store     → 将新故事存入记忆库
```

### 使用示例

```python
from rag_memory import RAGMemoryManager

manager = RAGMemoryManager()

# 存储故事
manager.store_story(
    user_id=1,
    story_id=100,
    toy_name="奥特曼",
    content="从前有一个勇敢的奥特曼..."
)

# 检索记忆
memories = manager.retrieve(
    user_id=1,
    query="奥特曼的冒险"
)

# 构建增强提示词
prompt = manager.build_augmented_prompt(
    user_id=1,
    toy_name="奥特曼",
    toy_prompt="你是一个勇敢的奥特曼..."
)
```

## 🔧 高级配置

### 环境变量

| 变量名 | 说明 | 默认值 |
|--------|------|--------|
| `DASHSCOPE_API_KEY` | 通义千问API密钥 | 必填 |
| `LLM_MODEL` | 模型名称 | `qwen-plus` |
| `REDIS_HOST` | Redis地址 | `localhost` |
| `REDIS_PORT` | Redis端口 | `6379` |
| `MEMORY_DB_HOST` | MySQL地址 | `127.0.0.1` |
| `MEMORY_DB_USER` | MySQL用户 | `root` |
| `MEMORY_DB_PASSWORD` | MySQL密码 | `` |

### Celery 配置

```python
# celery_app.py
celery_app = Celery(
    "story_tasks",
    broker="redis://localhost:6379/0",
    backend="redis://localhost:6379/0"
)

# 启动 Worker
celery -A celery_app worker --loglevel=info

# 启动 Beat（定时任务）
celery -A celery_app beat --loglevel=info

# 启动 Flower（监控面板）
celery -A celery_app flower --port=5555
```

## 📊 性能指标

| 指标 | 同步模式 | 异步模式 |
|------|---------|---------|
| 端到端延迟 | ~3-5秒 | ~1-2秒 |
| 首字延迟 | ~3秒 | ~0.5秒（流式TTS） |
| 并发处理 | 1 | 3+ |
| 故事生成 | 阻塞 | 非阻塞（后台任务） |

## 🎯 功能进度

### ✅ 已完成
- [x] 视觉识别（YOLO）
- [x] 大语言模型集成
- [x] 语音合成（Edge TTS）
- [x] 异步 Pipeline
- [x] FastAPI 服务
- [x] WebSocket 实时通信
- [x] 企业级数据库架构
- [x] Celery 异步任务系统
- [x] RAG 长期记忆系统
- [x] 家长监控中心

### 🚧 进行中
- [ ] Flutter 移动端 SDK
- [ ] VLM 模型微调
- [ ] 情感识别

### 📋 计划中
- [ ] 多玩具协同对话
- [ ] AR 增强现实
- [ ] 个性化学习

## 🧪 测试

```bash
# 运行所有测试
pytest toys/test/

# 测试特定模块
pytest toys/test/test_pipeline.py -v

# 测试覆盖率
pytest --cov=toys/src toys/test/
```

## 📝 开发建议

### 代码规范
```bash
# 格式化代码
black toys/src toys/test

# 代码检查
flake8 toys/src --max-line-length=120
```

### 提交规范
- `feat`: 新功能
- `fix`: 修复bug
- `opt`: 性能优化
- `docs`: 文档更新
- `test`: 测试相关

## 🤝 贡献指南

欢迎提交Issue和Pull Request！

1. Fork本项目
2. 创建特性分支 (`git checkout -b feature/AmazingFeature`)
3. 提交更改 (`git commit -m 'feat: Add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 开启Pull Request

## 📄 许可证

本项目采用 MIT 许可证 - 详见 [LICENSE](LICENSE) 文件

## 🙏 致谢

- [Ultralytics YOLOv8](https://github.com/ultralytics/ultralytics) - 物体检测
- [Qwen](https://github.com/QwenLM/Qwen) - 大语言模型
- [Edge TTS](https://github.com/rany2/edge-tts) - 语音合成
- [FastAPI](https://fastapi.tiangolo.com/) - Web框架
- [Celery](https://docs.celeryq.dev/) - 异步任务队列
- [ChromaDB](https://www.trychroma.com/) - 向量数据库
- [SQLAlchemy](https://www.sqlalchemy.org/) - ORM框架

## 📧 联系方式

如有问题或建议，欢迎通过Issue联系我们。

---

<div align="center">
Made with ❤️ for making toys smarter
</div>
