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

## 🏗️ 项目架构

```
toys/
├── config/                 # 配置文件
│   ├── prompts/           # 提示词模板
│   │   ├── role_base.yaml
│   │   ├── story_teller.yaml
│   │   └── character_recognition.yaml
│   └── settings.py        # 全局配置
├── src/
│   ├── vision/            # 视觉模块
│   │   ├── detector.py           # 物体检测（YOLO）
│   │   ├── scene_describer.py    # 场景描述
│   │   └── vlm_describer.py      # VLM视觉语言模型
│   ├── language/          # 语言模块
│   │   ├── llm_client.py         # LLM客户端
│   │   ├── prompt_builder.py     # 提示词构建
│   │   └── response_parser.py    # 响应解析
│   ├── audio/             # 音频模块
│   │   ├── tts_engine.py         # 文本转语音
│   │   ├── asr_engine.py         # 语音识别
│   │   └── player.py             # 音频播放
│   ├── pipeline/          # 流水线
│   │   ├── __init__.py           # 同步pipeline
│   │   └── async_pipeline.py     # 异步pipeline
│   └── memory/            # 记忆管理（待实现）
├── scripts/               # 工具脚本
│   ├── download_models.py
│   └── run_demo.py
├── test/                  # 测试
├── app.py                 # FastAPI服务
└── requirements.txt       # 依赖
```

## 🚀 快速开始

### 1. 环境准备

```bash
# 克隆项目
git clone <repository-url>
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

### 3. 下载模型

```bash
python toys/scripts/download_models.py
```

### 4. 运行Demo

```bash
# 摄像头实时模式（按空格触发对话）
python toys/scripts/run_demo.py

# 故事模式
python toys/scripts/run_demo.py --story

# 自定义角色
python toys/scripts/run_demo.py --role 皮卡丘 --personality "活泼爱卖萌"
```

### 5. 启动API服务

```bash
cd toys
uvicorn app:app --host 0.0.0.0 --port 8000 --reload
```

访问 http://localhost:8000/docs 查看API文档

## 📱 移动端集成

### API端点

#### 1. 创建会话
```http
POST /api/v1/session/create
Content-Type: application/json

{
  "role_name": "皮卡丘",
  "personality": "活泼可爱",
  "story_mode": false
}
```

#### 2. 处理对话
```http
POST /api/v1/chat/process
Content-Type: multipart/form-data

session_id: <session_id>
image: <file>
text: "你好呀"
```

#### 3. WebSocket实时通信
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
  // 播放音频: data.audio_url
};
```

## 🎯 四大优化方向

### ✅ 1. 提示词优化
- [x] 增强角色扮演提示词（加入行为准则、说话风格）
- [x] 优化故事讲述提示词（结构化指导）
- [x] 新增角色识别提示词模板

### ✅ 2. VLM视觉模型集成
- [x] 实现VLM描述器基类
- [x] 集成Qwen-VL（API模式）
- [x] 支持本地VLM模型（MiniCPM-V、LLaVA）
- [x] 角色识别功能
- [ ] 玩具数据集微调（LoRA）

### ✅ 3. 降低延迟优化
- [x] 异步pipeline实现
- [x] 帧跳过与场景差异检测
- [x] 流式TTS（边生成边播放）
- [x] 并发任务处理
- [x] 语音识别模块（FunASR、Whisper）
- [x] VAD语音活动检测

### ✅ 4. 移动端对接
- [x] FastAPI服务框架
- [x] RESTful API接口
- [x] WebSocket实时通信
- [x] 会话管理
- [x] 文件上传与音频下载
- [ ] 移动端SDK（待开发）

## 🔧 高级配置

### 环境变量

| 变量名 | 说明 | 默认值 |
|--------|------|--------|
| `DASHSCOPE_API_KEY` | 通义千问API密钥 | 必填 |
| `LLM_MODEL` | 模型名称 | `qwen-plus` |
| `DETECTOR_MODEL_PATH` | YOLO模型路径 | `yolov8n.pt` |
| `TTS_VOICE` | TTS音色 | `zh-CN-XiaoyiNeural` |
| `USE_FIRST_SENTENCE_ONLY` | 只读第一句 | `true` |

详见 `toys/config/README.md`

### 使用VLM模型

```python
from vision.vlm_describer import create_vlm_describer

# 使用Qwen-VL API
vlm = create_vlm_describer(describer_type="qwen-vl")

# 使用本地模型
vlm = create_vlm_describer(
    describer_type="local",
    model_name="openbmb/MiniCPM-V-2_6",
    device="cuda"
)

# 场景描述
desc = vlm.describe_scene(image, detections)

# 角色识别
character = vlm.recognize_character(image, bbox)
```

### 异步Pipeline

```python
from pipeline.async_pipeline import AsyncToyAIPipeline, StreamingConfig

config = StreamingConfig(
    enable_frame_skip=True,
    frame_skip_interval=2.0,
    enable_streaming_tts=True,
)

pipeline = AsyncToyAIPipeline(..., config=config)

# 异步处理
result = await pipeline.process_frame_async(frame, user_utterance="你好")
```

## 📊 性能指标

| 指标 | 同步模式 | 异步模式 |
|------|---------|---------|
| 端到端延迟 | ~3-5秒 | ~1-2秒 |
| 首字延迟 | ~3秒 | ~0.5秒（流式TTS） |
| 并发处理 | 1 | 3+ |
| 帧率 | 按需触发 | 智能跳帧 |

## 🛠️ 待优化项

### 短期（1-2周）
- [ ] 完善记忆管理模块（长期记忆、情感状态）
- [ ] 玩具数据集收集与标注
- [ ] VLM模型微调（LoRA）
- [ ] 移动端SDK开发

### 中期（1个月）
- [ ] 多模态融合（视觉+语音+触觉）
- [ ] 情感识别与表达
- [ ] 多玩具协同对话
- [ ] 云端部署与边缘计算优化

### 长期（3个月+）
- [ ] 个性化学习（用户偏好适应）
- [ ] 3D虚拟形象生成
- [ ] AR增强现实集成
- [ ] 社区分享平台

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

## 📧 联系方式

如有问题或建议，欢迎通过Issue联系我们。

---

<div align="center">
Made with ❤️ for making toys smarter
</div>
