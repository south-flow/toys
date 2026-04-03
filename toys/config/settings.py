"""
项目统一配置

- 敏感信息（如 API Key）请通过环境变量设置，不要写进本文件或提交到仓库。
- 各模块（pipeline / llm_client / detector / tts_engine）可从本模块读取默认值，
  或在创建实例时直接传入参数覆盖。
"""

import os

# ---------------------------------------------------------------------------
# 路径
# ---------------------------------------------------------------------------
# 项目根目录（config 的上一级）
PROJECT_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))

# 提示词 YAML 模板目录（PromptBuilder 的 template_dir）
PROMPTS_DIR = os.path.join(PROJECT_ROOT, "config", "prompts")

# TTS 生成的音频文件默认存放目录
AUDIO_OUTPUT_DIR = os.path.join(PROJECT_ROOT, "outputs", "audio")

# 模型与数据目录：下载的 YOLO 等权重默认放在 data/models 下
DATA_DIR = os.path.join(PROJECT_ROOT, "data")
MODELS_DIR = os.path.join(DATA_DIR, "models")

# ---------------------------------------------------------------------------
# LLM（大模型）
# ---------------------------------------------------------------------------
# API Key：必须通过环境变量 DASHSCOPE_API_KEY 配置（阿里云 DashScope / 通义千问）
LLM_API_KEY = os.getenv("DASHSCOPE_API_KEY", "")

# API 端点（兼容 OpenAI 格式的 DashScope 地址，一般无需修改）
LLM_BASE_URL = os.getenv("LLM_BASE_URL", "https://dashscope.aliyuncs.com/compatible-mode/v1")

# 模型名称：qwen-plus / qwen-max / qwen-turbo 等
LLM_MODEL = os.getenv("LLM_MODEL", "qwen-plus")

# 低延迟推理参数
LLM_MAX_TOKENS = int(os.getenv("LLM_MAX_TOKENS", "96"))
LLM_TEMPERATURE = float(os.getenv("LLM_TEMPERATURE", "0.6"))
LLM_TOP_P = float(os.getenv("LLM_TOP_P", "0.9"))

# 使用方式："api" 走上述 API；"local" 使用本地 Transformers 模型
LLM_CLIENT_TYPE = os.getenv("LLM_CLIENT_TYPE", "api")

# 本地模型路径（仅当 LLM_CLIENT_TYPE=local 时生效）
LLM_LOCAL_MODEL_PATH = os.getenv("LLM_LOCAL_MODEL_PATH", "Qwen/Qwen2.5-7B-Instruct")

# ---------------------------------------------------------------------------
# 视觉（目标检测）
# ---------------------------------------------------------------------------
# YOLO 权重路径：默认使用项目 data/models/yolov8n.pt
_DEFAULT_DETECTOR_PATH = os.path.join(MODELS_DIR, "yolov8n.pt")
DETECTOR_MODEL_PATH = os.getenv("DETECTOR_MODEL_PATH", _DEFAULT_DETECTOR_PATH)

# 检测置信度阈值，低于此值的框会被过滤
DETECTOR_CONF_THRESHOLD = float(os.getenv("DETECTOR_CONF_THRESHOLD", "0.5"))

# 运行设备：cpu / cuda
DETECTOR_DEVICE = os.getenv("DETECTOR_DEVICE", "cpu")

# ---------------------------------------------------------------------------
# 语音（TTS）
# ---------------------------------------------------------------------------
# Edge TTS 音色，例如：zh-CN-XiaoyiNeural（晓伊）、zh-CN-YunxiNeural（云希）
TTS_VOICE = os.getenv("TTS_VOICE", "zh-CN-XiaoyiNeural")

# 预设音色名（当 TTS_VOICE 为空时生效）
# 可选：xiaoyi_girl / xiaoxiao_girl / yunxi_boy / yunyang_boy / en_jenny_female / en_guy_male
TTS_VOICE_PRESET = os.getenv("TTS_VOICE_PRESET", "xiaoyi_girl")

# 语速 / 音量（+10% 表示加快 10%）
TTS_RATE = os.getenv("TTS_RATE", "+0%")
TTS_VOLUME = os.getenv("TTS_VOLUME", "+0%")

# ---------------------------------------------------------------------------
# Pipeline 默认角色与行为
# ---------------------------------------------------------------------------
# 默认角色名（玩偶"自称"的名字）
DEFAULT_ROLE_NAME = os.getenv("DEFAULT_ROLE_NAME", "小玩偶")

# 默认性格描述（会写入 LLM 提示词）
DEFAULT_PERSONALITY = os.getenv(
    "DEFAULT_PERSONALITY",
    "温柔、耐心、喜欢和小朋友聊天",
)

# 故事模式下的默认背景设定
DEFAULT_STORY_SETTING = os.getenv(
    "DEFAULT_STORY_SETTING",
    "一个温暖的儿童房间",
)

# 是否只朗读 LLM 回复的第一句话（建议 True，避免一段话太长）
USE_FIRST_SENTENCE_ONLY = os.getenv("USE_FIRST_SENTENCE_ONLY", "true").lower() in ("1", "true", "yes")

# 提示词场景模式：default / comfort / teaching / story / qa
PROMPT_SCENE_MODE = os.getenv("PROMPT_SCENE_MODE", "default")

# 是否启用结构化输出（LLM 输出 JSON，便于前端解析情绪/动作）
USE_STRUCTURED_OUTPUT = os.getenv("USE_STRUCTURED_OUTPUT", "false").lower() in ("1", "true", "yes")

# ---------------------------------------------------------------------------
# MySQL（记忆系统）
# ---------------------------------------------------------------------------
MEMORY_ENABLED = os.getenv("MEMORY_ENABLED", "true").lower() in ("1", "true", "yes")
MEMORY_DB_HOST = os.getenv("MEMORY_DB_HOST", "127.0.0.1")
MEMORY_DB_PORT = int(os.getenv("MEMORY_DB_PORT", "3306"))
MEMORY_DB_USER = os.getenv("MEMORY_DB_USER", "root")
MEMORY_DB_PASSWORD = os.getenv("MEMORY_DB_PASSWORD", "")
MEMORY_DB_NAME = os.getenv("MEMORY_DB_NAME", "toy_ai")
MEMORY_DB_CHARSET = os.getenv("MEMORY_DB_CHARSET", "utf8mb4")
MEMORY_DB_CONNECT_TIMEOUT = int(os.getenv("MEMORY_DB_CONNECT_TIMEOUT", "5"))

# 记忆检索参数
MEMORY_RECENT_TURNS = int(os.getenv("MEMORY_RECENT_TURNS", "8"))
MEMORY_RECALL_LIMIT = int(os.getenv("MEMORY_RECALL_LIMIT", "6"))
