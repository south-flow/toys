"""
代码整合方案 - toys_another 改动集成

将同学的改动（语音音色选择、延迟优化、提示词系统升级）整合到主项目
"""

# 代码整合方案 - toys_another 改动集成

## 1. 改动概览

同学的改动涉及三个核心模块的升级：

### 1.1 语音模块升级 (TTS)
- ✅ 多音色预设机制
- ✅ 运行时切换能力
- ✅ 音色查询接口
- ✅ 向后兼容旧配置

### 1.2 提示词系统升级 (Prompt)
- ✅ 多场景模式 (default/comfort/teaching/story/qa)
- ✅ 儿童安全约束
- ✅ 结构化输出支持
- ✅ 向后兼容旧链路

### 1.3 延迟优化 (Pipeline)
- ✅ 阶段耗时统计
- ✅ 异步TTS支持
- ✅ 文本缓存机制
- ✅ LLM低延迟参数配置

## 2. 整合步骤

### 步骤1: 备份原始代码

```bash
# 创建备份分支
git checkout -b backup/before-integration
git add -A
git commit -m "Backup before integration"

# 返回主分支
git checkout main
```

### 步骤2: 分析改动文件

涉及的主要文件：
1. `toys/src/audio/tts_engine.py` - TTS音色升级
2. `toys/src/language/prompt_builder.py` - 提示词系统升级
3. `toys/src/language/response_parser.py` - 响应解析升级
4. `toys/src/language/llm_client.py` - LLM参数配置
5. `toys/config/settings.py` - 配置项新增
6. `toys/src/pipeline/__init__.py` - 管道耗时统计
7. `toys/app.py` - API接口新增
8. `toys/scripts/run_demo.py` - Demo脚本更新

### 步骤3: 逐个集成改动

#### 3.1 TTS音色升级

**改动内容**:
```python
# 新增音色预设表
VOICE_PRESETS = {
    "yunxi_boy": "zh-CN-YunxiNeural",      # 云希男孩
    "xiaoxiao_girl": "zh-CN-XiaoxiaoNeural", # 晓晓女孩
    "xiaoyi_boy": "zh-CN-XiaoyiNeural",    # 晓伊男孩
    # ... 更多音色
}

# 新增运行时切换方法
def set_voice(self, voice_preset=None, voice=None):
    """运行时切换音色"""
    if voice_preset:
        self.voice = VOICE_PRESETS.get(voice_preset)
    elif voice:
        self.voice = voice
```

**集成方式**:
1. 在 `toys/src/audio/tts_engine.py` 中添加音色预设表
2. 添加 `set_voice()` 方法
3. 保留原有 `TTS_VOICE` 参数兼容性
4. 新增 `TTS_VOICE_PRESET` 配置项

**验证**:
```bash
# 测试音色切换
python -c "
from toys.src.audio.tts_engine import create_tts_engine
tts = create_tts_engine()
tts.set_voice(voice_preset='yunxi_boy')
print('✅ 音色切换成功')
"
```

---

#### 3.2 提示词系统升级

**改动内容**:
```python
# 新增场景模式
PROMPT_SCENES = {
    "default": "默认模式",
    "comfort": "舒适模式（温暖、鼓励）",
    "teaching": "教学模式（知识、启蒙）",
    "story": "故事模式（连贯、悬念）",
    "qa": "问答模式（简洁、准确）"
}

# 新增安全约束
SAFETY_RULES = [
    "避免危险内容",
    "避免成人化内容",
    "避免恐吓内容",
    "保持角色口吻一致"
]

# 新增结构化输出支持
def build_prompt_with_structure(self, scene_mode, use_structured_output):
    """构建支持结构化输出的提示词"""
    # ...
```

**集成方式**:
1. 在 `toys/src/language/prompt_builder.py` 中添加场景模式
2. 添加安全约束规则
3. 实现结构化输出支持
4. 在 `toys/config/settings.py` 中新增配置项

**验证**:
```bash
# 测试场景切换
python -c "
from toys.src.language.prompt_builder import PromptBuilder
pb = PromptBuilder()
prompt = pb.build_prompt(scene_mode='comfort')
print('✅ 场景切换成功')
"
```

---

#### 3.3 延迟优化

**改动内容**:
```python
# 新增耗时统计
class TimingStats:
    detect: float
    describe: float
    prompt: float
    llm: float
    postprocess: float
    tts: float
    play: float
    total: float

# 异步TTS支持
async def generate_audio_async(self, text, voice):
    """异步生成音频"""
    job_id = generate_job_id()
    # 后台任务
    asyncio.create_task(self._generate_audio_task(job_id, text, voice))
    return job_id

# 文本缓存
class TTSCache:
    def get(self, text, voice):
        key = f"{text}_{voice}"
        return self.cache.get(key)
    
    def set(self, text, voice, audio):
        key = f"{text}_{voice}"
        self.cache[key] = audio
```

**集成方式**:
1. 在 `toys/src/pipeline/__init__.py` 中添加耗时统计
2. 在 `toys/src/audio/tts_engine.py` 中添加异步支持和缓存
3. 在 `toys/src/language/llm_client.py` 中添加低延迟参数
4. 更新 `toys/app.py` 中的API接口

**验证**:
```bash
# 测试异步TTS
python -c "
import asyncio
from toys.src.audio.tts_engine import create_tts_engine
async def test():
    tts = create_tts_engine()
    job_id = await tts.generate_audio_async('你好', 'zh-CN-XiaoxiaoNeural')
    print(f'✅ 异步任务创建成功: {job_id}')
asyncio.run(test())
"
```

---

### 步骤4: 更新API接口

**新增接口**:

```python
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
        "ttsVoice": settings.TTS_VOICE,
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
        setattr(settings, key, value)
    return {"status": "ok"}

# 5. 异步音频查询
@app.get("/api/audio/jobs/{job_id}")
def get_audio_job(job_id: str):
    job = audio_jobs.get(job_id)
    if not job:
        return {"status": "not_found"}
    return {
        "status": job.status,
        "audioUrl": job.audio_url if job.status == "done" else None
    }

# 6. 异步故事生成
@app.post("/api/story/generate")
async def generate_story_async(request: dict):
    async_tts = request.get("asyncTts", True)
    
    # 生成故事文本
    story = await generate_story(...)
    
    if async_tts:
        # 异步生成音频
        job_id = await tts_engine.generate_audio_async(story, ...)
        return {
            "story": story,
            "audioJobId": job_id,
            "audioPending": True,
            "timingsMs": timings
        }
    else:
        # 同步生成音频
        audio_url = await tts_engine.generate_audio(story, ...)
        return {
            "story": story,
            "audioUrl": audio_url,
            "timingsMs": timings
        }
```

---

### 步骤5: 更新配置文件

**在 `toys/config/settings.py` 中新增**:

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
```

---

### 步骤6: 更新测试

**在 `toys/test/test_audio.py` 中添加**:

```python
def test_voice_preset():
    """测试音色预设"""
    tts = create_tts_engine()
    tts.set_voice(voice_preset='yunxi_boy')
    assert tts.voice == VOICE_PRESETS['yunxi_boy']

def test_voice_switch():
    """测试运行时切换音色"""
    tts = create_tts_engine()
    tts.set_voice(voice_preset='xiaoxiao_girl')
    assert tts.voice == VOICE_PRESETS['xiaoxiao_girl']
    tts.set_voice(voice_preset='yunxi_boy')
    assert tts.voice == VOICE_PRESETS['yunxi_boy']

async def test_async_tts():
    """测试异步TTS"""
    tts = create_tts_engine()
    job_id = await tts.generate_audio_async('你好', 'zh-CN-XiaoxiaoNeural')
    assert job_id is not None
    # 等待完成
    await asyncio.sleep(2)
    job = tts.get_job(job_id)
    assert job.status == "done"

def test_tts_cache():
    """测试TTS缓存"""
    tts = create_tts_engine()
    text = "你好"
    voice = "zh-CN-XiaoxiaoNeural"
    
    # 第一次生成
    audio1 = tts.generate_audio(text, voice)
    # 第二次应该从缓存获取
    audio2 = tts.generate_audio(text, voice)
    assert audio1 == audio2
```

---

## 3. 整合检查清单

### 代码集成
- [ ] TTS音色预设表添加
- [ ] TTS运行时切换方法实现
- [ ] 提示词场景模式实现
- [ ] 安全约束规则添加
- [ ] 结构化输出支持实现
- [ ] 耗时统计实现
- [ ] 异步TTS实现
- [ ] 文本缓存实现
- [ ] LLM低延迟参数配置

### API接口
- [ ] GET /api/voices
- [ ] GET /api/prompt-scenes
- [ ] GET /api/config
- [ ] POST /api/config
- [ ] GET /api/audio/jobs/{job_id}
- [ ] POST /api/story/generate (异步支持)

### 配置更新
- [ ] settings.py 新增配置项
- [ ] 环境变量文档更新
- [ ] .env.example 更新

### 测试
- [ ] 单元测试编写
- [ ] 集成测试编写
- [ ] 向后兼容性测试
- [ ] 性能测试

### 文档
- [ ] API文档更新
- [ ] 配置文档更新
- [ ] 使用指南更新

---

## 4. 风险评估

### 低风险
- ✅ 音色预设（新增功能，不影响现有）
- ✅ 场景模式（新增功能，不影响现有）

### 中风险
- ⚠️ 异步TTS（需要测试并发场景）
- ⚠️ 缓存机制（需要测试缓存失效）

### 高风险
- ❌ 无（所有改动都向后兼容）

---

## 5. 整合时间估计

| 任务 | 时间 | 优先级 |
|------|------|--------|
| TTS音色升级 | 2小时 | ⭐⭐⭐ |
| 提示词系统升级 | 3小时 | ⭐⭐⭐ |
| 延迟优化 | 4小时 | ⭐⭐⭐ |
| API接口更新 | 2小时 | ⭐⭐⭐ |
| 测试和验证 | 3小时 | ⭐⭐⭐ |
| 文档更新 | 2小时 | ⭐⭐ |
| **总计** | **16小时** | - |

---

## 6. 推荐整合顺序

### 第一阶段 (2小时) - TTS音色升级
1. 添加音色预设表
2. 实现 `set_voice()` 方法
3. 添加API接口
4. 编写测试

### 第二阶段 (3小时) - 提示词系统升级
1. 添加场景模式
2. 实现安全约束
3. 实现结构化输出
4. 编写测试

### 第三阶段 (4小时) - 延迟优化
1. 实现耗时统计
2. 实现异步TTS
3. 实现文本缓存
4. 编写测试

### 第四阶段 (2小时) - API和配置
1. 更新API接口
2. 更新配置文件
3. 更新环境变量

### 第五阶段 (3小时) - 测试和验证
1. 单元测试
2. 集成测试
3. 性能测试
4. 向后兼容性测试

### 第六阶段 (2小时) - 文档更新
1. API文档
2. 配置文档
3. 使用指南

---

## 7. 验证方案

### 功能验证

```bash
# 1. 测试音色切换
curl -X POST http://localhost:8000/api/config \
  -H "Content-Type: application/json" \
  -d '{"ttsVoicePreset": "yunxi_boy"}'

# 2. 测试场景切换
curl -X POST http://localhost:8000/api/config \
  -H "Content-Type: application/json" \
  -d '{"promptSceneMode": "comfort"}'

# 3. 测试异步故事生成
curl -X POST http://localhost:8000/api/story/generate \
  -H "Content-Type: application/json" \
  -d '{"asyncTts": true}'

# 4. 查询异步任务
curl http://localhost:8000/api/audio/jobs/{job_id}
```

### 性能验证

```python
# 测试延迟改进
import time

# 原始延迟
start = time.time()
result = generate_story_sync()
sync_time = time.time() - start

# 异步延迟
start = time.time()
result = generate_story_async()
async_time = time.time() - start

print(f"同步耗时: {sync_time}ms")
print(f"异步耗时: {async_time}ms")
print(f"改进: {(sync_time - async_time) / sync_time * 100:.1f}%")
```

---

## 8. 后续优化建议

### 短期 (1周)
- [ ] 完成整合和测试
- [ ] 部署到测试环境
- [ ] 收集用户反馈

### 中期 (2周)
- [ ] 添加更多音色
- [ ] 优化缓存策略
- [ ] 添加监控和告警

### 长期 (1个月+)
- [ ] 支持更多语言
- [ ] 支持自定义音色
- [ ] 支持情感识别

---

## 9. 总结

这次整合涉及三个核心升级：

✅ **TTS音色升级** - 提供多音色选择和运行时切换
✅ **提示词系统升级** - 支持多场景和儿童安全
✅ **延迟优化** - 异步处理和缓存机制

所有改动都**向后兼容**，不会破坏现有功能。

**建议**: 按照推荐顺序逐步整合，每个阶段完成后进行充分测试。

---

**整合预计时间**: 16小时
**风险等级**: 低
**优先级**: 高
"""
