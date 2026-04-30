# 配置说明

## 必须配置（否则无法调用大模型）

- **`DASHSCOPE_API_KEY`**（环境变量）  
  阿里云 DashScope / 通义千问 API 密钥。  
  - Windows: `set DASHSCOPE_API_KEY=sk-xxx`  
  - Linux/macOS: `export DASHSCOPE_API_KEY=sk-xxx`  
  - 或在 PyCharm / 终端里配置运行环境变量。

## 可选配置（环境变量，有默认值）

| 变量名 | 含义 | 默认值 |
|--------|------|--------|
| `LLM_BASE_URL` | 大模型 API 地址 | DashScope 兼容地址 |
| `LLM_MODEL` | 模型名 | `qwen-plus` |
| `LLM_CLIENT_TYPE` | `api` 或 `local` | `api` |
| `LLM_LOCAL_MODEL_PATH` | 本地模型路径（仅 local） | Qwen2.5-7B-Instruct |
| `DETECTOR_MODEL_PATH` | YOLO 权重路径/名称 | `yolov8n.pt` |
| `DETECTOR_CONF_THRESHOLD` | 检测置信度阈值 | `0.5` |
| `DETECTOR_DEVICE` | 检测设备 | `cpu` |
| `TTS_VOICE` | Edge TTS 音色 | `zh-CN-XiaoyiNeural` |
| `TTS_RATE` / `TTS_VOLUME` | 语速、音量 | `+0%` |
| `DEFAULT_ROLE_NAME` | 默认角色名 | 小玩偶 |
| `DEFAULT_PERSONALITY` | 默认性格描述 | 温柔、耐心… |
| `DEFAULT_STORY_SETTING` | 故事模式背景 | 一个温暖的儿童房间 |
| `USE_FIRST_SENTENCE_ONLY` | 是否只读第一句 | `true` |
| `MEMORY_ENABLED` | 是否启用MySQL记忆系统 | `true` |
| `MEMORY_DB_HOST` | MySQL主机 | `127.0.0.1` |
| `MEMORY_DB_PORT` | MySQL端口 | `3306` |
| `MEMORY_DB_USER` | MySQL用户名 | `root` |
| `MEMORY_DB_PASSWORD` | MySQL密码 | 空 |
| `MEMORY_DB_NAME` | 记忆库名称 | `toy_ai` |
| `MEMORY_DB_CHARSET` | 连接字符集 | `utf8mb4` |
| `MEMORY_RECENT_TURNS` | 记忆构建时读取最近轮次 | `8` |
| `MEMORY_RECALL_LIMIT` | 每轮召回记忆条数 | `6` |

## 配置文件

- **`settings.py`**：集中读取上述环境变量与路径，供各模块使用。
- **`prompts/`**：提示词 YAML 模板（如 `role_base.yaml`、`story_teller.yaml`），可按需修改文案。

## 使用方式

在代码中可从 `config.settings` 读取默认值，例如：

```python
from config.settings import LLM_MODEL, DASHSCOPE_API_KEY, PROMPTS_DIR
# 或把 settings 所在目录加入 path 后：
# from settings import LLM_MODEL
```

注意：运行或测试时需把项目根目录或 `config` 所在目录加入 `sys.path`，才能 `import config.settings` 或 `import settings`。
