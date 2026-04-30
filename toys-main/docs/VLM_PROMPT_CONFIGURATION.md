"""
VLM 提示词配置指南

如何修改和优化 VLM（视觉语言模型）的提示词，以获得更好的识别和描述效果
"""

# VLM 提示词配置指南

## 1. 当前配置位置

### 1.1 YAML 配置文件
**文件**: `toys/config/prompts/character_recognition.yaml`

包含两部分：
- `system`: 系统级提示词（角色定义、规则说明）
- `user`: 用户级提示词模板（输入格式、任务说明）

### 1.2 Python 代码中的提示词
**文件**: `toys/src/vision/vlm_describer.py`

在 `QwenVLDescriber` 和 `LocalVLMDescriber` 类中硬编码的提示词

### 1.3 VLM 微调配置
**文件**: `config_vlm.json`

VLM 模型微调参数（LoRA、学习率等）

---

## 2. 修改 YAML 配置文件

### 2.1 编辑 character_recognition.yaml

```yaml
# 系统提示词 - 定义VLM的角色和规则
system: |
  你是一个玩具角色识别与创建专家。你的任务是根据视觉描述，判断玩具是否为已知角色，或为新玩具创建角色设定。
  
  【核心规则】
  1. 严格遵守输出格式（JSON）
  2. 角色名称必须是中文，2-3个字
  3. 性格描述用3-5个形容词
  4. 不输出任何额外说明或解释
  
  【已知角色库】
  - 皮卡丘：黄色电气鼠，活泼可爱，爱说"皮卡皮卡"
  - 哆啦A梦：蓝色机器猫，温柔耐心，喜欢铜锣烧
  - 小黄人：黄色胶囊形，搞笑幽默，说话夹杂"banana"
  - 泰迪熊：棕色毛绒熊，温暖治愈，像个老朋友
  - 米老鼠：黑色圆耳鼠，活力充沛，热爱冒险
  
  【创建新角色规则】
  如果不是已知角色，需要创建：
  1. 名字：根据外观特征起一个可爱、易记的中文名（2-3字）
  2. 性格：3-5个形容词，符合玩具的视觉特征
  3. 背景故事：1-2句话，简短有趣
  4. 口头禅：一句标志性的话（可选）

# 用户提示词 - 定义输入格式和任务
user: |
  ## 视觉信息
  {visual_desc}
  
  ## 检测到的物体
  {detected_objects}
  
  ## 任务
  请判断这是否为已知角色。输出JSON格式：
  ```json
  {
    "is_known": true/false,
    "character_name": "角色名",
    "personality": "性格描述",
    "backstory": "背景故事",
    "catchphrase": "口头禅（可选）"
  }
  ```
```

### 2.2 自定义角色库

在 `system` 部分的【已知角色库】中添加你的玩具：

```yaml
system: |
  ...
  【已知角色库】
  - 皮卡丘：黄色电气鼠，活泼可爱，爱说"皮卡皮卡"
  - 哆啦A梦：蓝色机器猫，温柔耐心，喜欢铜锣烧
  - 你的玩具1：描述特征，性格特点，口头禅
  - 你的玩具2：描述特征，性格特点，口头禅
  ...
```

### 2.3 调整识别严格度

**宽松模式**（更容易识别为已知角色）：
```yaml
system: |
  ...
  【识别规则】
  - 如果玩具的主要特征与已知角色相似（颜色、形状、表情），判定为已知角色
  - 相似度阈值：60%
  ...
```

**严格模式**（只识别完全匹配）：
```yaml
system: |
  ...
  【识别规则】
  - 只有完全匹配已知角色的特征才判定为已知角色
  - 相似度阈值：90%
  ...
```

---

## 3. 修改 Python 代码中的提示词

### 3.1 修改场景描述提示词

**文件**: `toys/src/vision/vlm_describer.py`

在 `describe_scene()` 方法中修改：

```python
def describe_scene(self, image: np.ndarray, detections: Optional[List[DetectionResult]] = None) -> str:
    """使用Qwen-VL生成场景描述"""
    image_b64 = self._image_to_base64(image)

    # 原始提示词
    if detections:
        obj_names = [d.class_name for d in detections]
        prompt = f"""请详细描述这个画面中的玩具和场景。
已检测到的物体：{', '.join(obj_names)}

请重点描述：
1. 玩具的外观特征（颜色、形状、材质、表情）
2. 玩具的姿态和位置关系
3. 周围环境和氛围

用1-2句话简洁描述，适合给儿童讲故事使用。"""
    else:
        prompt = "请用1-2句话描述画面中的玩具和场景，重点关注玩具的外观特征和氛围。"

    return self._call_qwen_vl(image_b64, prompt)
```

**修改示例 - 更详细的描述**：
```python
prompt = f"""请详细描述这个画面中的玩具和场景。
已检测到的物体：{', '.join(obj_names)}

请按以下格式描述：
1. 【玩具名称】：识别玩具的名称或类型
2. 【外观特征】：颜色、形状、材质、表情、装饰品等
3. 【姿态动作】：玩具的姿态、是否在运动、表情
4. 【场景环境】：周围环境、光线、背景
5. 【整体氛围】：温暖、冒险、搞笑等

用2-3句话生动描述，适合给儿童讲故事使用。"""
```

### 3.2 修改角色识别提示词

在 `recognize_character()` 方法中修改：

```python
# 原始提示词
prompt = """请识别这个玩具角色。如果是知名角色（如皮卡丘、哆啦A梦等），请说出名字；如果不是，请根据外观特征为它起一个可爱的名字。

请以JSON格式输出：
{
  "is_known": true/false,
  "character_name": "角色名",
  "personality": "性格描述（3-5个词）",
  "features": "外观特征描述",
  "confidence": 0.0-1.0
}"""
```

**修改示例 - 更详细的识别**：
```python
prompt = """请识别这个玩具角色。

【识别步骤】
1. 分析玩具的主要特征（颜色、形状、表情、装饰品）
2. 与已知角色库对比（皮卡丘、哆啦A梦、小黄人等）
3. 如果是已知角色，输出角色名；否则根据特征创建新角色

【输出格式】
{
  "is_known": true/false,
  "character_name": "角色名（中文，2-3字）",
  "personality": "性格描述（3-5个形容词）",
  "features": "外观特征（颜色、形状、材质等）",
  "backstory": "背景故事（1-2句话，可选）",
  "catchphrase": "口头禅（可选）",
  "confidence": 0.0-1.0
}"""
```

---

## 4. 创建自定义提示词配置文件

### 4.1 创建新的 YAML 文件

**文件**: `toys/config/prompts/custom_vlm_prompts.yaml`

```yaml
# 自定义VLM提示词配置

# 场景描述提示词
scene_description:
  system: |
    你是一个专业的场景描述师。你的任务是用生动、有趣的语言描述玩具和场景。
    
    【描述原则】
    1. 用儿童能理解的语言
    2. 强调玩具的特点和情感
    3. 创造故事感和想象空间
    4. 避免技术性语言
  
  user: |
    请描述这个画面中的玩具和场景。
    
    已检测到的物体：{detected_objects}
    
    请用2-3句话生动描述，包括：
    - 玩具的外观和特点
    - 玩具的表情和姿态
    - 周围的环境和氛围
    
    让描述充满想象力和趣味性！

# 角色识别提示词
character_recognition:
  system: |
    你是一个玩具角色识别专家。你需要识别玩具是否为已知角色，或为新玩具创建角色设定。
    
    【已知角色库】
    - 皮卡丘：黄色电气鼠，活泼可爱
    - 哆啦A梦：蓝色机器猫，温柔耐心
    - 小黄人：黄色胶囊形，搞笑幽默
    
    【创建新角色规则】
    1. 名字：2-3个中文字
    2. 性格：3-5个形容词
    3. 特征：外观描述
    4. 故事：1-2句背景故事
  
  user: |
    请识别这个玩具角色。
    
    视觉信息：{visual_desc}
    
    输出JSON格式：
    {
      "is_known": true/false,
      "character_name": "角色名",
      "personality": "性格",
      "features": "特征",
      "confidence": 0.0-1.0
    }

# 情感识别提示词
emotion_recognition:
  system: |
    你是一个情感识别专家。根据玩具的表情和姿态，识别其表达的情感。
  
  user: |
    请识别这个玩具表达的情感。
    
    输出JSON格式：
    {
      "emotion": "happy/sad/angry/surprised/neutral",
      "intensity": 0.0-1.0,
      "description": "情感描述"
    }

# 故事创作提示词
story_creation:
  system: |
    你是一个儿童故事创作家。根据玩具的特点，创作有趣的故事。
  
  user: |
    请根据这个玩具创作一个有趣的故事开头。
    
    玩具信息：{character_info}
    
    故事要求：
    1. 适合儿童理解
    2. 充满想象力
    3. 2-3句话
    4. 留下悬念
```

### 4.2 在代码中使用自定义配置

```python
from toys.src.language.prompt_builder import PromptBuilder

# 加载自定义提示词
pb = PromptBuilder(template_dir="toys/config/prompts")
custom_prompts = pb.load_template("custom_vlm_prompts")

# 使用自定义提示词
scene_prompt = custom_prompts["scene_description"]["user"]
character_prompt = custom_prompts["character_recognition"]["user"]
```

---

## 5. 通过环境变量配置提示词

### 5.1 创建 .env 文件

**文件**: `.env`

```bash
# VLM 提示词配置
VLM_SCENE_PROMPT="请详细描述这个画面中的玩具和场景..."
VLM_CHARACTER_PROMPT="请识别这个玩具角色..."
VLM_EMOTION_PROMPT="请识别这个玩具表达的情感..."

# VLM 模型配置
VLM_MODEL=qwen-vl-plus
VLM_TEMPERATURE=0.7
VLM_TOP_P=0.9
```

### 5.2 在代码中读取

```python
import os
from dotenv import load_dotenv

load_dotenv()

scene_prompt = os.getenv("VLM_SCENE_PROMPT", "默认提示词")
character_prompt = os.getenv("VLM_CHARACTER_PROMPT", "默认提示词")
```

---

## 6. 提示词优化技巧

### 6.1 使用 Few-Shot 示例

```yaml
user: |
  请识别这个玩具角色。
  
  【示例】
  输入：黄色圆形，有黑色眼睛和嘴巴
  输出：{"is_known": true, "character_name": "皮卡丘", ...}
  
  输入：红色球形，有白色条纹
  输出：{"is_known": false, "character_name": "红球", ...}
  
  现在请识别：{visual_desc}
```

### 6.2 使用链式思考（Chain-of-Thought）

```yaml
user: |
  请按以下步骤识别这个玩具角色：
  
  【步骤1】分析玩具的主要特征
  - 颜色：
  - 形状：
  - 表情：
  
  【步骤2】与已知角色对比
  - 相似角色：
  - 相似度：
  
  【步骤3】做出判断
  - 是否已知：
  - 角色名称：
  
  视觉信息：{visual_desc}
```

### 6.3 使用角色扮演

```yaml
system: |
  你是一个资深的玩具收藏家和鉴定师。
  你有20年的玩具识别经验。
  你对各种玩具角色了如指掌。
  
  请根据你的专业知识识别这个玩具。
```

---

## 7. 测试和验证提示词

### 7.1 创建测试脚本

```python
# test_vlm_prompts.py
from toys.src.vision.vlm_describer import create_vlm_describer
import cv2

# 创建VLM描述器
vlm = create_vlm_describer(describer_type="qwen-vl")

# 加载测试图像
test_image = cv2.imread("test_toy.jpg")

# 测试场景描述
scene_desc = vlm.describe_scene(test_image)
print("场景描述:", scene_desc)

# 测试角色识别
character = vlm.recognize_character(test_image)
print("角色识别:", character)

# 验证输出格式
assert "character_name" in character
assert "personality" in character
assert "confidence" in character
print("✅ 测试通过")
```

### 7.2 评估提示词效果

```python
# 评估指标
metrics = {
    "准确率": "已知角色识别正确率",
    "创意度": "新角色创建的创意程度",
    "描述质量": "场景描述的生动程度",
    "响应时间": "VLM响应时间",
    "成本": "API调用成本"
}

# 对比不同提示词的效果
prompts = {
    "简洁版": "请识别这个玩具",
    "详细版": "请按步骤识别这个玩具...",
    "角色扮演版": "作为专家，请识别这个玩具..."
}

for name, prompt in prompts.items():
    # 测试并记录指标
    pass
```

---

## 8. 常见问题

### Q1: VLM 识别不准确怎么办？

**解决方案**：
1. 增加已知角色库的详细描述
2. 使用 Few-Shot 示例
3. 调整识别严格度
4. 微调 VLM 模型（使用 LoRA）

### Q2: 如何让 VLM 生成更有趣的描述？

**解决方案**：
1. 在提示词中加入"生动"、"有趣"等关键词
2. 使用角色扮演（如"你是故事讲述者"）
3. 提供示例（Few-Shot）
4. 调整 temperature 参数（0.7-0.9）

### Q3: 如何降低 VLM API 成本？

**解决方案**：
1. 使用本地 VLM 模型（LocalVLMDescriber）
2. 缩短提示词长度
3. 使用缓存机制
4. 批量处理请求

### Q4: 如何支持多语言提示词？

**解决方案**：
```python
# 创建多语言配置
prompts = {
    "zh": "请识别这个玩具...",
    "en": "Please identify this toy...",
    "ja": "このおもちゃを識別してください..."
}

# 根据语言选择提示词
language = "zh"
prompt = prompts[language]
```

---

## 9. 最佳实践

✅ **推荐做法**：
- 定期更新已知角色库
- 使用 YAML 配置文件管理提示词
- 为不同任务创建专门的提示词
- 使用 Few-Shot 示例提高准确率
- 定期测试和评估提示词效果

❌ **避免做法**：
- 过长的提示词（会增加成本和延迟）
- 模糊的指令（会降低准确率）
- 硬编码提示词（难以维护）
- 忽视提示词版本管理

---

## 10. 快速参考

### 修改提示词的三种方式

| 方式 | 文件 | 优点 | 缺点 |
|------|------|------|------|
| YAML 配置 | `character_recognition.yaml` | 易于维护、支持版本控制 | 需要重启应用 |
| Python 代码 | `vlm_describer.py` | 灵活、支持动态修改 | 需要修改源代码 |
| 环境变量 | `.env` | 支持运行时修改 | 不适合长提示词 |

### 推荐流程

1. **开发阶段**：在 Python 代码中测试提示词
2. **优化阶段**：将最佳提示词移到 YAML 配置
3. **生产阶段**：使用环境变量管理敏感配置

---

**总结**：通过合理配置 VLM 提示词，可以显著提高玩具识别和场景描述的质量。建议从 YAML 配置文件开始，逐步优化和迭代。
"""
