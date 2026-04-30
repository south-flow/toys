import os
import sys


# 确保可以从 src 目录导入业务代码
ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "src"))
if ROOT_DIR not in sys.path:
    sys.path.insert(0, ROOT_DIR)

from language.prompt_builder import PromptBuilder  # noqa: E402
from language.response_parser import (  # noqa: E402
    clean_response,
    extract_first_sentence,
)


def test_build_role_prompt_contains_core_fields():
    builder = PromptBuilder()
    prompt = builder.build_role_prompt(
        role_name="皮卡丘",
        personality="活泼可爱，喜欢卖萌",
        visual_desc="画面中有一个黄色的小电鼠。",
        history=["用户：你好", "皮卡丘：皮卡皮卡！"],
    )

    assert "皮卡丘" in prompt
    assert "活泼可爱" in prompt
    assert "画面中有一个黄色的小电鼠" in prompt
    assert "你们之前的对话" in prompt
    assert "用户：你好" in prompt
    assert "皮卡丘：皮卡皮卡" in prompt


def test_build_story_prompt_with_and_without_history():
    builder = PromptBuilder()

    # 无历史时，应提示“故事开头”
    p1 = builder.build_story_prompt(
        protagonist="小熊玩偶",
        setting="森林里的树屋",
        visual_desc="窗外下着小雨。",
        story_so_far=None,
    )
    assert "小熊玩偶" in p1
    assert "森林里的树屋" in p1
    assert "窗外下着小雨" in p1
    assert "故事开头" in p1

    # 有历史时，应提示“继续讲一段”
    p2 = builder.build_story_prompt(
        protagonist="小熊玩偶",
        setting="森林里的树屋",
        visual_desc="窗外下着小雨。",
        story_so_far="从前有一只住在树屋里的小熊。",
    )
    assert "已经讲过的故事" in p2
    assert "继续讲一段" in p2


def test_response_clean_and_first_sentence():
    raw = "  你好，小朋友！\n\n今天我们一起玩游戏吧。  "
    cleaned = clean_response(raw)
    # clean_response 只做 strip()，去掉首尾空白，中间的换行会保留
    assert cleaned.startswith("你好，小朋友")
    assert not cleaned.startswith(" ") and not cleaned.endswith(" ")

    first = extract_first_sentence("你好，小朋友。今天我们一起玩游戏吧。")
    assert first == "你好，小朋友。"

