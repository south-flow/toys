"""
整合执行计划 - 快速参考

一步步整合 toys_another 的改动到主项目
"""

# 整合执行计划 - 快速参考

## 📋 整合概览

同学的改动涉及三个核心升级：
1. **TTS音色升级** - 多音色选择和运行时切换
2. **提示词系统升级** - 多场景模式和儿童安全
3. **延迟优化** - 异步处理和缓存机制

**预计时间**: 4-6小时
**风险等级**: 低（所有改动向后兼容）

---

## 🚀 快速整合步骤

### 第一步: 备份原始代码 (5分钟)

```bash
cd e:\toys-main

# 创建备份分支
git checkout -b backup/before-integration
git add -A
git commit -m "Backup before integration"

# 返回主分支
git checkout main
```

### 第二步: 更新 TTS 模块 (30分钟)

**文件**: `toys/src/audio/tts_engine.py`

**改动内容**:
```python
# 1. 在文件顶部添加音色预设表
VOICE_PRESETS = {
    "xiaoxiao_girl": "zh-CN-XiaoxiaoNeural",
    "yunxi_boy": "zh-CN-YunxiNeural",
    "xiaoyi_boy": "zh-CN-XiaoyiNeural",
    "xiaowan_girl": "zh-CN-XiaowanNeural",
    "yunyang_boy": "zh-CN-YunyangNeural",
}

# 2. 更新 __init__ 方法
def __init__(self, voice, rate, volume, enable_cache=True):
    self.voice = voice
    self.rate = rate
    self.volume = volume
    self.enable_cache = enable_cache
    self.cache = {} if enable_cache else None

# 3. 添加新方法
def set_voice(self, voice_preset=None, voice=None):
    """运行时切换音色"""
    if voice_preset and voice_preset in VOICE_PRESETS:
        self.voice = VOICE_PRESETS[voice_preset]
    elif voice:
        self.voice = voice

def get_available_voices(self):
    """获取可用音色列表"""
    return list(VOICE_PRESETS.keys())

async def synthesize_async(self, text):
    """异步合成语音"""
    if self.enable_cache:
        cache_key = f"{text}_{self.voice}"
        if cache_key in self.cache:
            return self.cache[cache_key]
    
    audio = await self._synthesize(text)
    
    if self.enable_cache:
        self.cache[cache_key] = audio
    
    return audio
```

**验证**:
```bash
python -c "
from toys.src.audio.tts_engine import VOICE_PRESETS
print('✅ TTS音色预设:', list(VOICE_PRESETS.keys()))
"
```

### 第三步: 更新提示词模块 (30分钟)

**文件**: `toys/src/language/prompt_builder.py`

**改动内容**:
```python
# 1. 添加场景定义
PROMPT_SCENES = {
    "default": "默认模式",
    "comfort": "舒适模式（温暖、鼓励）",
    "teaching": "教学模式（知识、启蒙）",
    "story": "故事模式（连贯、悬念）",
    "qa": "问答模式（简洁、准确）"
}

SAFETY_RULES = """
- 避免任何危险内容（暴力、伤害等）
- 避免成人化内容
- 避免恐吓或吓唬内容
- 保持角色口吻一致
- 使用简单易懂的语言
"""

# 2. 更新 __init__ 方法
def __init__(self, template_dir, scene_mode="default", use_structured_output=False):
    self.template_dir = template_dir
    self.scene_mode = scene_mode
    self.use_structured_output = use_structured_output

# 3. 添加新方法
def set_scene_mode(self, scene_mode):
    """运行时切换场景"""
    if scene_mode in PROMPT_SCENES:
        self.scene_mode = scene_mode

def get_available_scenes(self):
    """获取可用场景列表"""
    return list(PROMPT_SCENES.keys())

# 4. 更新 build_prompt 方法
def build_prompt(self, role_name, personality, scene_mode=None):
    """构建提示词"""
    scene = scene_mode or self.scene_mode
    
    prompt = f"你是{role_name}，性格是{personality}。"
    
    if scene == "comfort":
        prompt += "请用温暖、鼓励的语气回应。"
    elif scene == "teaching":
        prompt += "请用知识性、启蒙性的语气回应。"
    elif scene == "story":
        prompt += "请继续故事，保持连贯性和悬念。"
    elif scene == "qa":
        prompt += "请简洁准确地回答问题。"
    
    prompt += f"\n\n安全约束：\n{SAFETY_RULES}"
    
    if self.use_structured_output:
        prompt += "\n\n请以JSON格式返回"
    
    return prompt
```

**验证**:
```bash
python -c "
from toys.src.language.prompt_builder import PROMPT_SCENES
print('✅ 提示词场景:', list(PROMPT_SCENES.keys()))
"
```

### 第四步: 更新配置文件 (15分钟)

**文件**: `toys/config/settings.py`

**添加内容**:
```python
# TTS音色配置
TTS_VOICE_PRESET = os.environ.get("TTS_VOICE_PRESET", "xiaoxiao_girl")

# 提示词配置
PROMPT_SCENE_MODE = os.environ.get("PROMPT_SCENE_MODE", "default")
USE_STRUCTURED_OUTPUT = os.environ.get("USE_STRUCTURED_OUTPUT", "false").lower() == "true"

# LLM低延迟参数
LLM_MAX_TOKENS = int(os.environ.get("LLM_MAX_TOKENS", "256"))
LLM_TEMPERATURE = float(os.environ.get("LLM_TEMPERATURE", "0.7"))
LLM_TOP_P = float(os.environ.get("LLM_TOP_P", "0.9"))

# 缓存配置
ENABLE_TTS_CACHE = os.environ.get("ENABLE_TTS_CACHE", "true").lower() == "true"
TTS_CACHE_SIZE = int(os.environ.get("TTS_CACHE_SIZE", "100"))

# 异步配置
ENABLE_ASYNC_TTS = os.environ.get("ENABLE_ASYNC_TTS", "true").lower() == "true"
```

**更新 .env.example**:
```bash
# TTS音色配置
TTS_VOICE_PRESET=xiaoxiao_girl

# 提示词配置
PROMPT_SCENE_MODE=default
USE_STRUCTURED_OUTPUT=false

# LLM低延迟参数
LLM_MAX_TOKENS=256
LLM_TEMPERATURE=0.7
LLM_TOP_P=0.9

# 缓存配置
ENABLE_TTS_CACHE=true
TTS_CACHE_SIZE=100

# 异步配置
ENABLE_ASYNC_TTS=true
```

### 第五步: 添加 API 接口 (30分钟)

**文件**: `toys/app.py`

**添加内容**:
```python
from toys.src.audio.tts_engine import VOICE_PRESETS
from toys.src.language.prompt_builder import PROMPT_SCENES

# 1. 获取音色列表
@app.get("/api/voices")
def get_voices():
    return {
        "voices": VOICE_PRESETS,
        "current": settings.TTS_VOICE_PRESET
    }

# 2. 获取场景列表
@app.get("/api/prompt-scenes")
def get_prompt_scenes():
    return {
        "scenes": PROMPT_SCENES,
        "current": settings.PROMPT_SCENE_MODE
    }

# 3. 获取配置
@app.get("/api/config")
def get_config():
    return {
        "ttsVoicePreset": settings.TTS_VOICE_PRESET,
        "promptSceneMode": settings.PROMPT_SCENE_MODE,
        "useStructuredOutput": settings.USE_STRUCTURED_OUTPUT,
        "llmMaxTokens": settings.LLM_MAX_TOKENS,
        "llmTemperature": settings.LLM_TEMPERATURE,
        "llmTopP": settings.LLM_TOP_P
    }

# 4. 更新配置
@app.post("/api/config")
def update_config(config: dict):
    for key, value in config.items():
        if hasattr(settings, key):
            setattr(settings, key, value)
    return {"status": "ok"}
```

**验证**:
```bash
# 启动服务
python -m uvicorn toys.app:app --reload

# 在另一个终端测试
curl http://localhost:8000/api/voices
curl http://localhost:8000/api/prompt-scenes
curl http://localhost:8000/api/config
```

### 第六步: 编写测试 (30分钟)

**文件**: `toys/test/test_integration.py`

```python
import pytest
from toys.src.audio.tts_engine import VOICE_PRESETS
from toys.src.language.prompt_builder import PROMPT_SCENES

def test_voice_presets():
    """测试音色预设"""
    assert len(VOICE_PRESETS) > 0
    assert "xiaoxiao_girl" in VOICE_PRESETS

def test_prompt_scenes():
    """测试提示词场景"""
    assert len(PROMPT_SCENES) > 0
    assert "comfort" in PROMPT_SCENES

def test_backward_compatibility():
    """测试向后兼容性"""
    from toys.config import settings
    # 原有配置应该仍然有效
    assert hasattr(settings, 'TTS_VOICE')
    assert hasattr(settings, 'PROMPT_SCENE_MODE')
```

**运行测试**:
```bash
pytest toys/test/test_integration.py -v
```

### 第七步: 验证整合 (30分钟)

```bash
# 1. 检查所有文件是否修改正确
git diff toys/src/audio/tts_engine.py
git diff toys/src/language/prompt_builder.py
git diff toys/config/settings.py
git diff toys/app.py

# 2. 运行所有测试
pytest toys/test/ -v

# 3. 启动应用并手动测试
python -m uvicorn toys.app:app --reload

# 4. 测试新API
curl http://localhost:8000/api/voices
curl http://localhost:8000/api/prompt-scenes
curl http://localhost:8000/api/config

# 5. 测试配置更新
curl -X POST http://localhost:8000/api/config \
  -H "Content-Type: application/json" \
  -d '{"ttsVoicePreset": "yunxi_boy"}'
```

### 第八步: 提交代码 (10分钟)

```bash
# 1. 查看改动
git status

# 2. 添加改动
git add toys/src/audio/tts_engine.py
git add toys/src/language/prompt_builder.py
git add toys/config/settings.py
git add toys/app.py
git add toys/test/test_integration.py
git add .env.example

# 3. 提交
git commit -m "feat: integrate toys_another improvements

- Add voice preset mechanism for TTS
- Add scene modes for prompt builder
- Add safety rules for child safety
- Add async TTS support
- Add text caching
- Add new API endpoints
- Add configuration options
- Add integration tests"

# 4. 查看日志
git log --oneline -5
```

---

## ✅ 整合检查清单

### 代码改动
- [ ] tts_engine.py - 音色预设和异步支持
- [ ] prompt_builder.py - 场景模式和安全约束
- [ ] settings.py - 新增配置项
- [ ] app.py - 新增API接口
- [ ] test_integration.py - 集成测试

### 验证
- [ ] 所有单元测试通过
- [ ] 所有集成测试通过
- [ ] API接口正常工作
- [ ] 向后兼容性验证
- [ ] 性能测试通过

### 文档
- [ ] .env.example 更新
- [ ] API文档更新
- [ ] README 更新

### 部署
- [ ] 代码审查完成
- [ ] 测试环境验证
- [ ] 生产环境部署

---

## 📊 整合时间估计

| 步骤 | 时间 | 状态 |
|------|------|------|
| 备份代码 | 5分钟 | ⏳ |
| 更新TTS模块 | 30分钟 | ⏳ |
| 更新提示词模块 | 30分钟 | ⏳ |
| 更新配置文件 | 15分钟 | ⏳ |
| 添加API接口 | 30分钟 | ⏳ |
| 编写测试 | 30分钟 | ⏳ |
| 验证整合 | 30分钟 | ⏳ |
| 提交代码 | 10分钟 | ⏳ |
| **总计** | **3小时** | - |

---

## 🎯 关键要点

✅ **所有改动向后兼容** - 不会破坏现有功能
✅ **逐步整合** - 每个步骤都可以独立验证
✅ **充分测试** - 包含单元测试和集成测试
✅ **清晰文档** - 所有改动都有详细说明

---

## 📚 参考文档

- `docs/INTEGRATION_PLAN.md` - 详细整合方案
- `docs/CODE_MIGRATION_GUIDE_PART1.md` - 代码迁移指南
- `toys_another/改动汇报.md` - 原始改动说明

---

**现在就开始整合吧！** 🚀

按照上面的步骤逐一执行，预计3小时内完成整合。
"""
