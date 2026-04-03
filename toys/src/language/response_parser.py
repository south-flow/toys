"""
响应解析器模块
用于后处理模型生成的文本，如去除特殊标记、提取关键信息等。
"""
import json
from typing import Any, Dict

def clean_response(text: str) -> str:
    """
    简单清洗：去除首尾空格、多余换行
    """
    return text.strip()

def extract_first_sentence(text: str) -> str:
    """
    提取第一句话（可用于需要简短回应的场景）
    """
    sentences = text.split('。')
    if sentences:
        return sentences[0] + '。'
    return text


def parse_structured_response(text: str) -> Dict[str, Any]:
    """
    解析 LLM 的结构化 JSON 输出。
    如果不是合法 JSON，退化为纯文本 reply。
    """
    if not text:
        return {"reply": "", "raw": text}

    cleaned = text.strip()
    try:
        data = json.loads(cleaned)
        if isinstance(data, dict):
            if "reply" not in data:
                data["reply"] = ""
            data["raw"] = text
            return data
    except Exception:
        pass

    return {"reply": cleaned, "raw": text}
