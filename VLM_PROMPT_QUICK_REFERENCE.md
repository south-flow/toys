"""
VLM 提示词配置快速参考

快速查找和修改 VLM 提示词的方法
"""

# VLM 提示词配置快速参考

## 🎯 三种修改方式对比

| 方式 | 文件位置 | 优点 | 缺点 | 何时使用 |
|------|---------|------|------|---------|
| **YAML 配置** | `toys/config/prompts/character_recognition.yaml` | 易于维护、支持版本控制、非技术人员可编辑 | 需要重启应用 | 生产环境、长期配置 |
| **Python 代码** | `toys/src/vision/vlm_describer.py` | 灵活、支持动态修改、可调试 | 需要修改源代码、需要重启 | 开发阶段、快速测试 |
| **环境变量** | `.env` 文件 | 支持运行时修改、安全、易于部署 | 不适合长提示词 | 敏感配置、部署配置 |

---

## 📂 文件位置速查

### 核心配置文件
```
e:\toys-main\
├── toys/
│   ├── config/prompts/
│   │   ├── character_recognition.yaml      ← 角色识别提示词
│   │   ├── custom_vlm_prompts.yaml         ← 自定义提示词（新增）
│   │   ├── story_teller.yaml               ← 故事讲述提示词
│   │   └── role_base.yaml                  ← 角色基础提示词
│   ├── src/vision/
│   │   └── vlm_describer.py                ← VLM 实现代码
│   └── scripts/
│       └── vlm_prompt_examples.py          ← 使用示例（新增）
├── config_vlm.json                         ← VLM 微调配置
├── docs/
│   └── VLM_PROMPT_CONFIGURATION.md         ← 详细指南（新增）
└── .env                                    ← 环境变量（可选）
```

---

## ⚡ 快速修改指南

### 方式1：修改 YAML 配置（推荐）

**文件**: `toys/config/prompts/character_recognition.yaml`

**步骤**:
1. 打开文件
2. 编辑 `system` 部分的【已知角色库】
3. 编辑 `user` 部分的任务说明
4. 保存文件
5. 重启应用

**示例 - 添加新角色**:
```yaml
system: |
  ...
  【已知角色库】
  - 皮卡丘：黄色电气鼠，活泼可爱，爱说"皮卡皮卡"
  - 哆啦A梦：蓝色机器猫，温柔耐心，喜欢铜锣烧
  + 你的新玩具：描述特征，性格特点，口头禅
  ...
```

### 方式2：修改 Python 代码

**文件**: `toys/src/vision/vlm_describer.py`

**步骤**:
1. 打开文件
2. 找到 `QwenVLDescriber` 类
3. 修改 `describe_scene()` 或 `recognize_character()` 方法中的 `prompt` 变量
4. 保存文件
5. 重新运行

**示例 - 修改场景描述提示词**:
```python
def describe_scene(self, image: np.ndarray, detections: Optional[List[DetectionResult]] = None) -> str:
    """使用Qwen-VL生成场景描述"""
    image_b64 = self._image_to_base64(image)

    if detections:
        obj_names = [d.class_name for d in detections]
        # 修改这里的 prompt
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

### 方式3：使用环境变量

**文件**: `.env`

**步骤**:
1. 创建或编辑 `.env` 文件
2. 添加环境变量
3. 在代码中读取
4. 无需重启（如果支持热加载）

**示例**:
```bash
# .env
VLM_SCENE_PROMPT="请详细描述这个画面中的玩具和场景..."
VLM_CHARACTER_PROMPT="请识别这个玩具角色..."
VLM_MODEL=qwen-vl-plus
VLM_TEMPERATURE=0.7
```

**代码中读取**:
```python
import os
from dotenv import load_dotenv

load_dotenv()
scene_prompt = os.getenv("VLM_SCENE_PROMPT", "默认提示词")
```

---

## 🎨 常用提示词模板

### 场景描述提示词
```
请详细描述这个画面中的玩具和场景。
已检测到的物体：{detected_objects}

请重点描述：
1. 玩具的外观特征（颜色、形状、材质、表情）
2. 玩具的姿态和位置关系
3. 周围环境和氛围

用1-2句话简洁描述，适合给儿童讲故事使用。
```

### 角色识别提示词
```
请识别这个玩具角色。如果是知名角色（如皮卡丘、哆啦A梦等），请说出名字；如果不是，请根据外观特征为它起一个可爱的名字。

请以JSON格式输出：
{
  "is_known": true/false,
  "character_name": "角色名",
  "personality": "性格描述（3-5个词）",
  "features": "外观特征描述",
  "confidence": 0.0-1.0
}
```

### Few-Shot 示例
```
请识别这个玩具角色。

【示例1】
输入：黄色圆形，有黑色眼睛和嘴巴，尖耳朵，红色脸颊
输出：{"is_known": true, "character_name": "皮卡丘", ...}

【示例2】
输入：蓝色圆脸，大眼睛，没有嘴巴
输出：{"is_known": true, "character_name": "哆啦A梦", ...}

现在请识别：{visual_desc}
```

### Chain-of-Thought 示例
```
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

【步骤4】输出结果
{...}
```

---

## 🔧 提示词优化技巧

### 1. 清晰的指令
```
❌ 差：描述这个玩具
✅ 好：请用2-3句话描述这个玩具的外观、表情和周围环境
```

### 2. 具体的格式
```
❌ 差：输出结果
✅ 好：输出 JSON 格式：{"name": "...", "personality": "..."}
```

### 3. 角色扮演
```
❌ 差：识别这个玩具
✅ 好：作为资深玩具专家，请识别这个玩具
```

### 4. 限制输出长度
```
❌ 差：描述这个玩具
✅ 好：用1-2句话描述这个玩具
```

### 5. 提供示例
```
❌ 差：输出 JSON
✅ 好：输出 JSON 格式，示例：{"name": "皮卡丘", ...}
```

---

## 📊 提示词效果评估

### 关键指标
- **准确率**: 已知角色识别正确率
- **创意度**: 新角色创建的创意程度
- **描述质量**: 场景描述的生动程度
- **响应时间**: VLM 响应时间
- **成本**: API 调用成本

### 测试方法
```python
# 测试脚本
test_images = [
    ("pikachu.jpg", "皮卡丘"),
    ("doraemon.jpg", "哆啦A梦"),
    ("unknown.jpg", "未知玩具")
]

results = []
for image_path, expected_name in test_images:
    image = cv2.imread(image_path)
    result = vlm.recognize_character(image)
    is_correct = result["character_name"] == expected_name
    results.append({"image": image_path, "correct": is_correct})

accuracy = sum(1 for r in results if r["correct"]) / len(results)
print(f"准确率：{accuracy:.1%}")
```

---

## 🚀 使用示例脚本

运行提供的示例脚本查看各种用法：

```bash
# 运行所有示例
python toys/scripts/vlm_prompt_examples.py

# 或在 Python 中导入
from toys.scripts.vlm_prompt_examples import example_1_load_custom_prompts
example_1_load_custom_prompts()
```

---

## ✅ 最佳实践

### 推荐做法
✅ 定期更新已知角色库
✅ 使用 YAML 配置文件管理提示词
✅ 为不同任务创建专门的提示词
✅ 使用 Few-Shot 示例提高准确率
✅ 定期测试和评估提示词效果
✅ 使用版本控制管理提示词变更
✅ 记录提示词的改进历史

### 避免做法
❌ 过长的提示词（会增加成本和延迟）
❌ 模糊的指令（会降低准确率）
❌ 硬编码提示词（难以维护）
❌ 忽视提示词版本管理
❌ 不测试就直接上线
❌ 过度依赖单一提示词
❌ 忽视用户反馈

---

## 📞 常见问题

### Q1: VLM 识别不准确怎么办？
**A**: 
1. 增加已知角色库的详细描述
2. 使用 Few-Shot 示例
3. 调整识别严格度
4. 微调 VLM 模型（使用 LoRA）

### Q2: 如何让 VLM 生成更有趣的描述？
**A**:
1. 在提示词中加入"生动"、"有趣"等关键词
2. 使用角色扮演（如"你是故事讲述者"）
3. 提供示例（Few-Shot）
4. 调整 temperature 参数（0.7-0.9）

### Q3: 如何降低 VLM API 成本？
**A**:
1. 使用本地 VLM 模型（LocalVLMDescriber）
2. 缩短提示词长度
3. 使用缓存机制
4. 批量处理请求

### Q4: 如何支持多语言提示词？
**A**:
```python
prompts = {
    "zh": "请识别这个玩具...",
    "en": "Please identify this toy...",
    "ja": "このおもちゃを識別してください..."
}
language = "zh"
prompt = prompts[language]
```

---

## 📚 相关文档

- **详细指南**: `docs/VLM_PROMPT_CONFIGURATION.md`
- **使用示例**: `toys/scripts/vlm_prompt_examples.py`
- **自定义提示词**: `toys/config/prompts/custom_vlm_prompts.yaml`
- **VLM 实现**: `toys/src/vision/vlm_describer.py`

---

**快速链接**:
- 🔗 [VLM 详细配置指南](../docs/VLM_PROMPT_CONFIGURATION.md)
- 🔗 [自定义提示词示例](../toys/config/prompts/custom_vlm_prompts.yaml)
- 🔗 [使用示例脚本](../toys/scripts/vlm_prompt_examples.py)
"""
