"""
VLM 提示词使用示例

演示如何加载和使用自定义 VLM 提示词配置
"""

import os
import sys
import cv2
import json
from pathlib import Path

# 添加项目路径
ROOT = Path(__file__).parent.parent
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT / "src"))


def example_1_load_custom_prompts():
    """示例1：加载自定义提示词配置"""
    print("\n" + "="*60)
    print("示例1：加载自定义提示词配置")
    print("="*60)

    from language.prompt_builder import PromptBuilder

    # 加载自定义提示词
    pb = PromptBuilder(template_dir=str(ROOT / "config" / "prompts"))
    custom_prompts = pb.load_template("custom_vlm_prompts")

    print("\n✅ 已加载的提示词类型：")
    for key in custom_prompts.keys():
        print(f"  - {key}")

    # 查看场景描述提示词
    print("\n📝 场景描述提示词（system）：")
    print(custom_prompts["scene_description"]["system"][:200] + "...")

    print("\n📝 场景描述提示词（user）：")
    print(custom_prompts["scene_description"]["user"][:200] + "...")


def example_2_modify_yaml_prompt():
    """示例2：修改 YAML 配置文件中的提示词"""
    print("\n" + "="*60)
    print("示例2：修改 YAML 配置文件中的提示词")
    print("="*60)

    yaml_path = ROOT / "config" / "prompts" / "character_recognition.yaml"

    print(f"\n📂 配置文件位置：{yaml_path}")
    print("\n修改步骤：")
    print("1. 打开文件：character_recognition.yaml")
    print("2. 编辑 system 部分：修改已知角色库")
    print("3. 编辑 user 部分：修改输入格式和任务说明")
    print("4. 保存文件")
    print("5. 重启应用使配置生效")

    print("\n📝 示例修改 - 添加新角色：")
    print("""
    system: |
      ...
      【已知角色库】
      - 皮卡丘：黄色电气鼠，活泼可爱，爱说"皮卡皮卡"
      - 哆啦A梦：蓝色机器猫，温柔耐心，喜欢铜锣烧
      + 你的新玩具：描述特征，性格特点，口头禅
      ...
    """)


def example_3_modify_python_prompt():
    """示例3：在 Python 代码中修改提示词"""
    print("\n" + "="*60)
    print("示例3：在 Python 代码中修改提示词")
    print("="*60)

    print("\n📂 文件位置：toys/src/vision/vlm_describer.py")
    print("\n修改步骤：")
    print("1. 打开 QwenVLDescriber 类")
    print("2. 找到 describe_scene() 方法")
    print("3. 修改 prompt 变量")
    print("4. 保存并重新运行")

    print("\n📝 示例修改 - 更详细的描述：")
    print("""
    # 原始提示词
    prompt = f\"\"\"请详细描述这个画面中的玩具和场景。
已检测到的物体：{', '.join(obj_names)}

请重点描述：
1. 玩具的外观特征（颜色、形状、材质、表情）
2. 玩具的姿态和位置关系
3. 周围环境和氛围

用1-2句话简洁描述，适合给儿童讲故事使用。\"\"\"

    # 修改后的提示词
    prompt = f\"\"\"请详细描述这个画面中的玩具和场景。
已检测到的物体：{', '.join(obj_names)}

请按以下格式描述：
1. 【玩具名称】：识别玩具的名称或类型
2. 【外观特征】：颜色、形状、材质、表情、装饰品等
3. 【姿态动作】：玩具的姿态、是否在运动、表情
4. 【场景环境】：周围环境、光线、背景
5. 【整体氛围】：温暖、冒险、搞笑等

用2-3句话生动描述，适合给儿童讲故事使用。\"\"\"
    """)


def example_4_use_custom_prompts():
    """示例4：使用自定义提示词进行识别"""
    print("\n" + "="*60)
    print("示例4：使用自定义提示词进行识别")
    print("="*60)

    print("\n代码示例：")
    print("""
from toys.src.vision.vlm_describer import create_vlm_describer
from toys.src.language.prompt_builder import PromptBuilder
import cv2

# 1. 创建VLM描述器
vlm = create_vlm_describer(describer_type="qwen-vl")

# 2. 加载自定义提示词
pb = PromptBuilder(template_dir="toys/config/prompts")
custom_prompts = pb.load_template("custom_vlm_prompts")

# 3. 加载图像
image = cv2.imread("toy.jpg")

# 4. 使用自定义提示词进行识别
# 注意：需要修改 vlm_describer.py 中的提示词才能使用自定义配置
character = vlm.recognize_character(image)

print("识别结果：")
print(json.dumps(character, indent=2, ensure_ascii=False))
    """)


def example_5_environment_variables():
    """示例5：使用环境变量配置提示词"""
    print("\n" + "="*60)
    print("示例5：使用环境变量配置提示词")
    print("="*60)

    print("\n1. 创建 .env 文件：")
    print("""
# .env
VLM_SCENE_PROMPT="请详细描述这个画面中的玩具和场景..."
VLM_CHARACTER_PROMPT="请识别这个玩具角色..."
VLM_MODEL=qwen-vl-plus
VLM_TEMPERATURE=0.7
    """)

    print("\n2. 在代码中读取：")
    print("""
import os
from dotenv import load_dotenv

load_dotenv()

scene_prompt = os.getenv("VLM_SCENE_PROMPT", "默认提示词")
character_prompt = os.getenv("VLM_CHARACTER_PROMPT", "默认提示词")
model = os.getenv("VLM_MODEL", "qwen-vl-plus")
temperature = float(os.getenv("VLM_TEMPERATURE", "0.7"))

print(f"使用提示词：{scene_prompt}")
print(f"使用模型：{model}")
print(f"温度参数：{temperature}")
    """)

    print("\n3. 设置环境变量（Windows）：")
    print("set VLM_SCENE_PROMPT=你的提示词")

    print("\n4. 设置环境变量（Linux/Mac）：")
    print("export VLM_SCENE_PROMPT=你的提示词")


def example_6_few_shot_prompts():
    """示例6：使用 Few-Shot 示例提高准确率"""
    print("\n" + "="*60)
    print("示例6：使用 Few-Shot 示例提高准确率")
    print("="*60)

    print("\n📝 Few-Shot 提示词示例：")
    print("""
请识别这个玩具角色。

【示例1】
输入：黄色圆形，有黑色眼睛和嘴巴，尖耳朵，红色脸颊
输出：{"is_known": true, "character_name": "皮卡丘", "personality": "活泼可爱", ...}

【示例2】
输入：蓝色圆脸，大眼睛，没有嘴巴，圆形身体
输出：{"is_known": true, "character_name": "哆啦A梦", "personality": "温柔耐心", ...}

【示例3】
输入：红色球形，有白色条纹，没有明显特征
输出：{"is_known": false, "character_name": "红球", "personality": "可爱", ...}

现在请识别：{visual_desc}
    """)

    print("\n💡 Few-Shot 的优点：")
    print("✅ 提高识别准确率")
    print("✅ 让 VLM 理解期望的输出格式")
    print("✅ 减少歧义和错误")


def example_7_chain_of_thought():
    """示例7：使用链式思考（Chain-of-Thought）"""
    print("\n" + "="*60)
    print("示例7：使用链式思考（Chain-of-Thought）")
    print("="*60)

    print("\n📝 Chain-of-Thought 提示词示例：")
    print("""
请按以下步骤识别这个玩具角色：

【步骤1】分析玩具的主要特征
- 颜色：
- 形状：
- 表情：
- 装饰品：

【步骤2】与已知角色对比
- 相似角色：
- 相似度：
- 匹配度：

【步骤3】做出判断
- 是否已知：
- 角色名称：
- 性格描述：

【步骤4】输出结果
{
  "is_known": true/false,
  "character_name": "角色名",
  "personality": "性格",
  "confidence": 0.0-1.0
}

视觉信息：{visual_desc}
    """)

    print("\n💡 Chain-of-Thought 的优点：")
    print("✅ 提高推理准确率")
    print("✅ 让 VLM 的思考过程更清晰")
    print("✅ 便于调试和改进")


def example_8_prompt_optimization():
    """示例8：提示词优化技巧"""
    print("\n" + "="*60)
    print("示例8：提示词优化技巧")
    print("="*60)

    tips = {
        "清晰的指令": {
            "差": "描述这个玩具",
            "好": "请用2-3句话描述这个玩具的外观、表情和周围环境"
        },
        "具体的格式": {
            "差": "输出结果",
            "好": "输出 JSON 格式：{\"name\": \"...\", \"personality\": \"...\"}"
        },
        "角色扮演": {
            "差": "识别这个玩具",
            "好": "作为资深玩具专家，请识别这个玩具"
        },
        "限制输出长度": {
            "差": "描述这个玩具",
            "好": "用1-2句话描述这个玩具"
        },
        "提供示例": {
            "差": "输出 JSON",
            "好": "输出 JSON 格式，示例：{\"name\": \"皮卡丘\", ...}"
        }
    }

    for technique, examples in tips.items():
        print(f"\n🎯 {technique}：")
        print(f"  ❌ 差：{examples['差']}")
        print(f"  ✅ 好：{examples['好']}")


def example_9_test_prompts():
    """示例9：测试和评估提示词"""
    print("\n" + "="*60)
    print("示例9：测试和评估提示词")
    print("="*60)

    print("\n📝 测试脚本示例：")
    print("""
import json
from toys.src.vision.vlm_describer import create_vlm_describer
import cv2

# 测试图像列表
test_images = [
    ("pikachu.jpg", "皮卡丘"),
    ("doraemon.jpg", "哆啦A梦"),
    ("unknown.jpg", "未知玩具")
]

# 创建VLM描述器
vlm = create_vlm_describer(describer_type="qwen-vl")

# 测试结果
results = []

for image_path, expected_name in test_images:
    image = cv2.imread(image_path)
    result = vlm.recognize_character(image)
    
    # 检查识别是否正确
    is_correct = result["character_name"] == expected_name
    
    results.append({
        "image": image_path,
        "expected": expected_name,
        "actual": result["character_name"],
        "confidence": result["confidence"],
        "correct": is_correct
    })

# 计算准确率
accuracy = sum(1 for r in results if r["correct"]) / len(results)
print(f"准确率：{accuracy:.1%}")

# 输出详细结果
for r in results:
    status = "✅" if r["correct"] else "❌"
    print(f"{status} {r['image']}: {r['actual']} (置信度: {r['confidence']:.2f})")
    """)


def example_10_best_practices():
    """示例10：最佳实践"""
    print("\n" + "="*60)
    print("示例10：VLM 提示词最佳实践")
    print("="*60)

    practices = {
        "✅ 推荐做法": [
            "定期更新已知角色库",
            "使用 YAML 配置文件管理提示词",
            "为不同任务创建专门的提示词",
            "使用 Few-Shot 示例提高准确率",
            "定期测试和评估提示词效果",
            "使用版本控制管理提示词变更",
            "记录提示词的改进历史"
        ],
        "❌ 避免做法": [
            "过长的提示词（会增加成本和延迟）",
            "模糊的指令（会降低准确率）",
            "硬编码提示词（难以维护）",
            "忽视提示词版本管理",
            "不测试就直接上线",
            "过度依赖单一提示词",
            "忽视用户反馈"
        ]
    }

    for category, items in practices.items():
        print(f"\n{category}：")
        for item in items:
            print(f"  • {item}")


def main():
    """主函数"""
    print("\n" + "="*60)
    print("VLM 提示词配置使用示例")
    print("="*60)

    examples = [
        ("1", "加载自定义提示词配置", example_1_load_custom_prompts),
        ("2", "修改 YAML 配置文件中的提示词", example_2_modify_yaml_prompt),
        ("3", "在 Python 代码中修改提示词", example_3_modify_python_prompt),
        ("4", "使用自定义提示词进行识别", example_4_use_custom_prompts),
        ("5", "使用环境变量配置提示词", example_5_environment_variables),
        ("6", "使用 Few-Shot 示例提高准确率", example_6_few_shot_prompts),
        ("7", "使用链式思考（Chain-of-Thought）", example_7_chain_of_thought),
        ("8", "提示词优化技巧", example_8_prompt_optimization),
        ("9", "测试和评估提示词", example_9_test_prompts),
        ("10", "最佳实践", example_10_best_practices),
    ]

    print("\n可用示例：")
    for num, title, _ in examples:
        print(f"  {num}. {title}")

    print("\n运行所有示例：")
    for num, title, func in examples:
        try:
            func()
        except Exception as e:
            print(f"\n⚠️  示例 {num} 执行出错：{e}")

    print("\n" + "="*60)
    print("✅ 所有示例执行完成")
    print("="*60)


if __name__ == "__main__":
    main()
