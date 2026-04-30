"""
基于视觉语言模型（VLM）的场景描述器

支持的模型：
- Qwen-VL：阿里通义千问视觉模型
- LLaVA：开源多模态模型
- MiniCPM-V：面壁智能轻量级VLM

设计思路：
1. 使用VLM替代简单的模板描述，获得更自然、更丰富的场景理解
2. 支持玩具特征识别（颜色、材质、表情、姿态等）
3. 可通过LoRA微调适配特定玩具数据集
"""

from abc import ABC, abstractmethod
from typing import List, Optional, Dict, Any
import numpy as np
import base64
from io import BytesIO
from PIL import Image

from .detector import DetectionResult


class BaseVLMDescriber(ABC):
    """VLM描述器抽象基类"""

    @abstractmethod
    def describe_scene(self, image: np.ndarray, detections: Optional[List[DetectionResult]] = None) -> str:
        """
        使用VLM生成场景描述
        :param image: BGR格式图像
        :param detections: 可选的检测结果，可作为VLM的辅助信息
        :return: 自然语言描述
        """
        pass

    @abstractmethod
    def recognize_character(self, image: np.ndarray, bbox: Optional[tuple] = None) -> Dict[str, Any]:
        """
        识别玩具角色
        :param image: BGR格式图像
        :param bbox: 可选的边界框 (x, y, w, h)，如果提供则只分析该区域
        :return: 角色信息字典 {name, personality, is_known, confidence}
        """
        pass


class QwenVLDescriber(BaseVLMDescriber):
    """
    基于通义千问VL的描述器
    
    使用前需要：
    1. 安装依赖：pip install dashscope pillow
    2. 设置环境变量：DASHSCOPE_API_KEY
    """

    def __init__(self, api_key: Optional[str] = None, model: str = "qwen-vl-plus"):
        """
        初始化Qwen-VL客户端
        :param api_key: DashScope API密钥
        :param model: 模型名称，可选 qwen-vl-plus / qwen-vl-max
        """
        import os
        self.api_key = api_key or os.getenv("DASHSCOPE_API_KEY")
        if not self.api_key:
            raise ValueError("请提供API_KEY或设置环境变量DASHSCOPE_API_KEY")
        self.model = model

    def _image_to_base64(self, image: np.ndarray) -> str:
        """将numpy图像转为base64编码"""
        import cv2
        # BGR转RGB
        image_rgb = cv2.cvtColor(image, cv2.COLOR_BGR2RGB)
        pil_image = Image.fromarray(image_rgb)
        buffered = BytesIO()
        pil_image.save(buffered, format="JPEG", quality=85)
        return base64.b64encode(buffered.getvalue()).decode()

    def _call_qwen_vl(self, image_b64: str, prompt: str) -> str:
        """调用Qwen-VL API"""
        try:
            import dashscope
            from dashscope import MultiModalConversation
        except ImportError:
            raise ImportError("请安装 dashscope: pip install dashscope")

        dashscope.api_key = self.api_key

        messages = [
            {
                "role": "user",
                "content": [
                    {"image": f"data:image/jpeg;base64,{image_b64}"},
                    {"text": prompt}
                ]
            }
        ]

        response = MultiModalConversation.call(
            model=self.model,
            messages=messages
        )

        if response.status_code == 200:
            return response.output.choices[0].message.content[0]["text"]
        else:
            raise RuntimeError(f"Qwen-VL API调用失败: {response.message}")

    def describe_scene(self, image: np.ndarray, detections: Optional[List[DetectionResult]] = None) -> str:
        """使用Qwen-VL生成场景描述"""
        image_b64 = self._image_to_base64(image)

        # 构建提示词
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

    def recognize_character(self, image: np.ndarray, bbox: Optional[tuple] = None) -> Dict[str, Any]:
        """识别玩具角色"""
        # 如果提供了bbox，裁剪图像
        if bbox:
            import cv2
            x, y, w, h = bbox
            image = image[y:y+h, x:x+w]

        image_b64 = self._image_to_base64(image)

        prompt = """请识别这个玩具角色。如果是知名角色（如皮卡丘、哆啦A梦等），请说出名字；如果不是，请根据外观特征为它起一个可爱的名字。

请以JSON格式输出：
{
  "is_known": true/false,
  "character_name": "角色名",
  "personality": "性格描述（3-5个词）",
  "features": "外观特征描述",
  "confidence": 0.0-1.0
}"""

        response_text = self._call_qwen_vl(image_b64, prompt)

        # 解析JSON响应
        import json
        import re
        # 提取JSON部分
        json_match = re.search(r'\{.*\}', response_text, re.DOTALL)
        if json_match:
            try:
                return json.loads(json_match.group())
            except json.JSONDecodeError:
                pass

        # 如果解析失败，返回默认值
        return {
            "is_known": False,
            "character_name": "小玩偶",
            "personality": "可爱、友好",
            "features": response_text,
            "confidence": 0.5
        }


class LocalVLMDescriber(BaseVLMDescriber):
    """
    本地VLM模型描述器（支持LLaVA、MiniCPM-V等）
    
    使用前需要：
    pip install transformers torch pillow accelerate
    """

    def __init__(self, model_name: str = "openbmb/MiniCPM-V-2_6", device: str = "cuda", load_in_8bit: bool = False):
        """
        初始化本地VLM模型
        :param model_name: HuggingFace模型名或本地路径
        :param device: 运行设备
        :param load_in_8bit: 是否使用8bit量化
        """
        try:
            from transformers import AutoModel, AutoTokenizer
            import torch
        except ImportError:
            raise ImportError("请安装 transformers torch: pip install transformers torch")

        self.device = device
        self.tokenizer = AutoTokenizer.from_pretrained(model_name, trust_remote_code=True)

        model_kwargs = {"trust_remote_code": True}
        if load_in_8bit:
            model_kwargs["load_in_8bit"] = True
        if device == "cuda":
            model_kwargs["torch_dtype"] = torch.float16

        self.model = AutoModel.from_pretrained(model_name, **model_kwargs)
        if not load_in_8bit and device in ["cuda", "cpu"]:
            self.model = self.model.to(device)

        self.model.eval()

    def _prepare_image(self, image: np.ndarray) -> Image.Image:
        """将numpy图像转为PIL Image"""
        import cv2
        image_rgb = cv2.cvtColor(image, cv2.COLOR_BGR2RGB)
        return Image.fromarray(image_rgb)

    def describe_scene(self, image: np.ndarray, detections: Optional[List[DetectionResult]] = None) -> str:
        """使用本地VLM生成场景描述"""
        pil_image = self._prepare_image(image)

        if detections:
            obj_names = [d.class_name for d in detections]
            prompt = f"描述这个画面中的玩具和场景。已检测到：{', '.join(obj_names)}。请用1-2句话简洁描述。"
        else:
            prompt = "用1-2句话描述画面中的玩具和场景。"

        # 不同模型的推理接口可能不同，这里以MiniCPM-V为例
        try:
            import torch
            with torch.no_grad():
                response = self.model.chat(
                    image=pil_image,
                    msgs=[{"role": "user", "content": prompt}],
                    tokenizer=self.tokenizer
                )
            return response
        except Exception as e:
            # 如果模型接口不兼容，返回错误信息
            return f"VLM推理失败: {str(e)}"

    def recognize_character(self, image: np.ndarray, bbox: Optional[tuple] = None) -> Dict[str, Any]:
        """识别玩具角色"""
        if bbox:
            import cv2
            x, y, w, h = bbox
            image = image[y:y+h, x:x+w]

        pil_image = self._prepare_image(image)

        prompt = """识别这个玩具角色。如果是知名角色请说出名字，否则根据外观起名。
输出JSON格式：{"is_known": bool, "character_name": "名字", "personality": "性格", "confidence": float}"""

        try:
            import torch
            import json
            import re
            with torch.no_grad():
                response = self.model.chat(
                    image=pil_image,
                    msgs=[{"role": "user", "content": prompt}],
                    tokenizer=self.tokenizer
                )

            # 解析JSON
            json_match = re.search(r'\{.*\}', response, re.DOTALL)
            if json_match:
                return json.loads(json_match.group())
        except Exception:
            pass

        return {
            "is_known": False,
            "character_name": "小玩偶",
            "personality": "可爱、友好",
            "confidence": 0.5
        }


def create_vlm_describer(describer_type: str = "qwen-vl", **kwargs) -> BaseVLMDescriber:
    """
    创建VLM描述器实例
    :param describer_type: "qwen-vl" 或 "local"
    :param kwargs: 传递给具体描述器的参数
    """
    if describer_type == "qwen-vl":
        return QwenVLDescriber(**kwargs)
    elif describer_type == "local":
        return LocalVLMDescriber(**kwargs)
    else:
        raise ValueError(f"不支持的VLM类型: {describer_type}")
