"""
语言模型客户端模块
支持两种模式：
- api: 通过 HTTP 调用 Qwen API（兼容 OpenAI 格式）
- local: 使用 Transformers 加载本地 Qwen 模型
"""
from abc import ABC, abstractmethod
from typing import Optional, List, Dict, Any
import os
import requests
import json
import torch


class BaseLLMClient(ABC):
    """语言模型客户端抽象基类"""

    @abstractmethod
    def generate(self, prompt: str, **kwargs) -> str:
        """
        根据 prompt 生成文本
        :param prompt: 输入提示词
        :param kwargs: 额外参数（如 temperature, max_tokens）
        :return: 生成的文本
        """
        pass


class QwenAPIClient(BaseLLMClient):
    """通过 API 调用 Qwen 模型（兼容 OpenAI 接口）"""

    def __init__(self, api_key: str = None, base_url: str = "https://dashscope.aliyuncs.com/compatible-mode/v1",
                 model: str = "qwen-plus", timeout: int = 30):
        """
        初始化 API 客户端
        :param api_key: API密钥，默认从环境变量 DASHSCOPE_API_KEY 读取
        :param base_url: API 端点，DashScope 兼容 OpenAI 格式
        :param model: 模型名称，如 qwen-plus, qwen-max 等
        :param timeout: 请求超时时间
        """
        self.api_key = api_key or os.getenv("DASHSCOPE_API_KEY")
        if not self.api_key:
            raise ValueError("请提供 API_KEY 或设置环境变量 DASHSCOPE_API_KEY")
        self.base_url = base_url.rstrip('/')
        self.model = model
        self.timeout = timeout

    def generate(self, prompt: str, **kwargs) -> str:
        """
        调用 API 生成回复
        :param prompt: 用户提示
        :param kwargs: 可选参数：temperature, max_tokens, top_p 等
        :return: 生成的文本
        """
        headers = {
            "Authorization": f"Bearer {self.api_key}",
            "Content-Type": "application/json"
        }

        # 构造消息（简单的单轮对话，可根据需要扩展为多轮）
        messages = [
            {"role": "user", "content": prompt}
        ]

        payload = {
            "model": self.model,
            "messages": messages,
            **kwargs  # 合并额外参数
        }

        try:
            response = requests.post(
                f"{self.base_url}/chat/completions",
                headers=headers,
                json=payload,
                timeout=self.timeout
            )
            response.raise_for_status()
            result = response.json()
            # 解析 OpenAI 格式的响应
            return result["choices"][0]["message"]["content"]
        except Exception as e:
            raise RuntimeError(f"API 调用失败: {e}")


class QwenLocalClient(BaseLLMClient):
    """本地加载 Qwen 模型（使用 Transformers）"""

    def __init__(self, model_name_or_path: str = "Qwen/Qwen2.5-7B-Instruct",
                 device: str = "auto", load_in_8bit: bool = False):
        """
        初始化本地模型
        :param model_name_or_path: Hugging Face 模型名称或本地路径
        :param device: 运行设备 ('cpu', 'cuda', 'auto')
        :param load_in_8bit: 是否使用 8-bit 量化（减少显存占用）
        """
        try:
            from transformers import AutoModelForCausalLM, AutoTokenizer
            import torch
        except ImportError:
            raise ImportError("请安装 transformers 和 torch: pip install transformers torch")

        self.tokenizer = AutoTokenizer.from_pretrained(
            model_name_or_path,
            trust_remote_code=True
        )

        # 加载模型
        model_kwargs = {
            "trust_remote_code": True,
            "device_map": device if device != "auto" else "auto",
        }
        if load_in_8bit:
            model_kwargs["load_in_8bit"] = True

        self.model = AutoModelForCausalLM.from_pretrained(
            model_name_or_path,
            **model_kwargs
        )

        # 如果 device 指定为 cpu 或 cuda，手动移动模型
        if device in ["cpu", "cuda"]:
            self.model = self.model.to(device)
            self.device = device
        else:
            self.device = self.model.device

    def generate(self, prompt: str, **kwargs) -> str:
        """
        使用本地模型生成回复
        :param prompt: 输入提示
        :param kwargs: 生成参数，如 max_new_tokens, temperature, top_p
        :return: 生成的文本
        """
        # 应用聊天模板（Qwen 使用特定的格式）
        messages = [{"role": "user", "content": prompt}]
        text = self.tokenizer.apply_chat_template(
            messages,
            tokenize=False,
            add_generation_prompt=True
        )

        # 编码
        model_inputs = self.tokenizer([text], return_tensors="pt").to(self.device)

        # 生成参数
        gen_kwargs = {
            "max_new_tokens": kwargs.get("max_new_tokens", 256),
            "temperature": kwargs.get("temperature", 0.7),
            "top_p": kwargs.get("top_p", 0.9),
            "do_sample": kwargs.get("do_sample", True),
        }

        # 生成
        with torch.no_grad():
            generated_ids = self.model.generate(
                **model_inputs,
                **gen_kwargs
            )

        # 只保留新生成的 tokens，去掉输入部分
        generated_ids = generated_ids[0][len(model_inputs['input_ids'][0]):]
        response = self.tokenizer.decode(generated_ids, skip_special_tokens=True)

        return response.strip()


# 工厂函数，方便创建客户端
def create_llm_client(client_type: str = "api", **kwargs) -> BaseLLMClient:
    """
    创建语言模型客户端实例
    :param client_type: "api" 或 "local"
    :param kwargs: 传递给具体客户端的参数
    :return: BaseLLMClient 实例
    """
    if client_type == "api":
        return QwenAPIClient(**kwargs)
    elif client_type == "local":
        return QwenLocalClient(**kwargs)
    else:
        raise ValueError(f"不支持的客户端类型: {client_type}")