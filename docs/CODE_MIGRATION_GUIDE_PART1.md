"""
代码迁移指南 - 第一部分

TTS和提示词系统的详细迁移步骤
"""

# 代码迁移指南 - 第一部分

## 1. TTS音色升级 (tts_engine.py)

### 改动概览
- 新增音色预设表
- 新增运行时切换方法
- 新增异步合成支持
- 新增文本缓存机制

### 迁移步骤

#### 步骤1: 添加音色预设表
```python
# 在 toys/src/audio/tts_engine.py 顶部添加
VOICE_PRESETS = {
    "xiaoxiao_girl": "zh-CN-XiaoxiaoNeural",      # 晓晓女孩
    "yunxi_boy": "zh-CN-YunxiNeural",             # 云希男孩
    "xiaoyi_boy": "zh-CN-XiaoyiNeural",           # 晓伊男孩
    "xiaowan_girl": "zh-CN-XiaowanNeural",        # 晓晚女孩
    "yunyang_boy": "zh-CN-YunyangNeural",         # 云阳男孩
}
```

#### 步骤2: 更新构造函数
```python
class TTSEngine:
    def __init__(self, voice, rate, volume, enable_cache=True):
        self.voice = voice
        self.rate = rate
        self.volume = volume
        self.enable_cache = enable_cache
        self.cache = {} if enable_cache else None
        self.cache_size = 0
        self.max_cache_size = 100
```

#### 步骤3: 添加运行时切换方法
```python
def set_voice(self, voice_preset=None, voice=None):
    """运行时切换音色"""
    if voice_preset and voice_preset in VOICE_PRESETS:
        self.voice = VOICE_PRESETS[voice_preset]
    elif voice:
        self.voice = voice

def get_available_voices(self):
    """获取可用音色列表"""
    return list(VOICE_PRESETS.keys())
```

#### 步骤4: 添加异步支持
```python
async def synthesize_async(self, text):
    """异步合成语音"""
    # 检查缓存
    if self.enable_cache:
        cache_key = f"{text}_{self.voice}"
        if cache_key in self.cache:
            return self.cache[cache_key]
    
    # 合成语音
    audio = await self._synthesize(text)
    
    # 保存到缓存
    if self.enable_cache and self.cache_size < self.max_cache_size:
        self.cache[cache_key] = audio
        self.cache_size += 1
    
    return audio
```

#### 步骤5: 测试
```bash
# 运行测试
python -m pytest toys/test/test_audio.py::test_voice_presets -v
python -m pytest toys/test/test_audio.py::test_voice_switch -v
python -m pytest toys/test/test_audio.py::test_async_synthesis -v
```

---

## 2. 提示词系统升级 (prompt_builder.py)

### 改动概览
- 新增场景模式 (5种)
- 新增安全约束规则
- 新增结构化输出支持
- 新增运行时切换能力

### 迁移步骤

#### 步骤1: 添加场景定义
```python
# 在 toys/src/language/prompt_builder.py 顶部添加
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
```

#### 步骤2: 更新构造函数
```python
class PromptBuilder:
    def __init__(self, template_dir, scene_mode="default", use_structured_output=False):
        self.template_dir = template_dir
        self.scene_mode = scene_mode
        self.use_structured_output = use_structured_output
```

#### 步骤3: 添加场景切换方法
```python
def set_scene_mode(self, scene_mode):
    """运行时切换场景"""
    if scene_mode in PROMPT_SCENES:
        self.scene_mode = scene_mode

def get_available_scenes(self):
    """获取可用场景列表"""
    return list(PROMPT_SCENES.keys())
```

#### 步骤4: 更新build_prompt方法
```python
def build_prompt(self, role_name, personality, scene_mode=None):
    """构建提示词"""
    scene = scene_mode or self.scene_mode
    
    # 基础提示词
    prompt = f"你是{role_name}，性格是{personality}。"
    
    # 添加场景特定的指导
    if scene == "comfort":
        prompt += "请用温暖、鼓励的语气回应。"
    elif scene == "teaching":
        prompt += "请用知识性、启蒙性的语气回应。"
    elif scene == "story":
        prompt += "请继续故事，保持连贯性和悬念。"
    elif scene == "qa":
        prompt += "请简洁准确地回答问题。"
    
    # 添加安全约束
    prompt += f"\n\n安全约束：\n{SAFETY_RULES}"
    
    # 添加结构化输出指导
    if self.use_structured_output:
        prompt += "\n\n请以JSON格式返回，包含以下字段：\n"
        prompt += '{"text": "回复文本", "emotion": "情感", "action": "动作"}'
    
    return prompt
```

#### 步骤5: 测试
```bash
# 运行测试
python -m pytest toys/test/test_language.py::test_scene_modes -v
python -m pytest toys/test/test_language.py::test_safety_rules -v
python -m pytest toys/test/test_language.py::test_structured_output -v
```

---

## 3. 配置更新 (settings.py)

### 新增配置项
```python
# TTS音色配置
TTS_VOICE_PRESET = os.environ.get("TTS_VOICE_PRESET", "xiaoxiao_girl")
TTS_VOICE = os.environ.get("TTS_VOICE", "zh-CN-XiaoxiaoNeural")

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
ASYNC_TASK_TIMEOUT = int(os.environ.get("ASYNC_TASK_TIMEOUT", "300"))
```

### .env.example 更新
```bash
# TTS音色配置
TTS_VOICE_PRESET=xiaoxiao_girl
TTS_VOICE=zh-CN-XiaoxiaoNeural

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
ASYNC_TASK_TIMEOUT=300
```

---

## 4. 测试编写

### 创建测试文件
```python
# toys/test/test_integration.py
import asyncio
import pytest
from toys.src.audio.tts_engine import create_tts_engine, VOICE_PRESETS
from toys.src.language.prompt_builder import PromptBuilder, PROMPT_SCENES

class TestTTSUpgrade:
    def test_voice_presets(self):
        """测试音色预设"""
        tts = create_tts_engine()
        voices = tts.get_available_voices()
        assert len(voices) > 0
        assert "xiaoxiao_girl" in voices
    
    def test_voice_switch(self):
        """测试音色切换"""
        tts = create_tts_engine()
        tts.set_voice(voice_preset="yunxi_boy")
        assert tts.voice == VOICE_PRESETS["yunxi_boy"]
    
    @pytest.mark.asyncio
    async def test_async_synthesis(self):
        """测试异步合成"""
        tts = create_tts_engine()
        audio = await tts.synthesize_async("你好")
        assert audio is not None

class TestPromptUpgrade:
    def test_scene_modes(self):
        """测试场景模式"""
        pb = PromptBuilder("./prompts")
        scenes = pb.get_available_scenes()
        assert len(scenes) > 0
        assert "comfort" in scenes
    
    def test_scene_switch(self):
        """测试场景切换"""
        pb = PromptBuilder("./prompts", scene_mode="default")
        pb.set_scene_mode("comfort")
        assert pb.scene_mode == "comfort"
    
    def test_safety_rules(self):
        """测试安全约束"""
        pb = PromptBuilder("./prompts")
        prompt = pb.build_prompt("皮卡丘", "活泼可爱")
        assert "安全约束" in prompt
    
    def test_structured_output(self):
        """测试结构化输出"""
        pb = PromptBuilder("./prompts", use_structured_output=True)
        prompt = pb.build_prompt("皮卡丘", "活泼可爱")
        assert "JSON" in prompt
```

---

## 5. 验证清单

### 代码层面
- [ ] tts_engine.py 更新完成
- [ ] prompt_builder.py 更新完成
- [ ] settings.py 更新完成
- [ ] .env.example 更新完成

### 测试层面
- [ ] 单元测试编写完成
- [ ] 单元测试全部通过
- [ ] 集成测试编写完成
- [ ] 集成测试全部通过

### 文档层面
- [ ] API文档更新
- [ ] 配置文档更新
- [ ] 使用指南更新

---

## 6. 常见问题

### Q1: 如何确保向后兼容性？

A: 所有新增功能都是可选的：
- 原有 `TTS_VOICE` 参数仍然有效
- 新增 `TTS_VOICE_PRESET` 作为便捷方式
- 如果不设置新参数，系统使用默认值

### Q2: 缓存会占用多少内存？

A: 默认缓存100条记录，每条约1MB，总计约100MB。可通过 `TTS_CACHE_SIZE` 调整。

### Q3: 如何处理异步任务超时？

A: 设置 `ASYNC_TASK_TIMEOUT` 环境变量，默认300秒。

---

**下一步**: 查看 CODE_MIGRATION_GUIDE_PART2.md 了解API和延迟优化的迁移步骤。
"""
