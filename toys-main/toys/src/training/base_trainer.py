"""
Model Training Framework - 配置和基础类

支持多种模型训练的可扩展框架
"""

import os
import logging
from abc import ABC, abstractmethod
from dataclasses import dataclass, asdict, field
from pathlib import Path
from typing import Dict, List, Optional, Any, Tuple
from datetime import datetime

# 配置日志
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)


# ==================== 配置类 ====================

@dataclass
class TrainingConfig:
    """基础训练配置"""
    project_name: str
    model_type: str  # "yolo", "vlm", "llm", "custom"
    output_dir: str = "./outputs/models"
    checkpoint_dir: str = "./checkpoints"
    log_dir: str = "./logs"
    seed: int = 42
    device: str = "cuda"
    mixed_precision: bool = True
    num_workers: int = 4
    
    def __post_init__(self):
        """创建必要的目录"""
        Path(self.output_dir).mkdir(parents=True, exist_ok=True)
        Path(self.checkpoint_dir).mkdir(parents=True, exist_ok=True)
        Path(self.log_dir).mkdir(parents=True, exist_ok=True)


@dataclass
class YOLOTrainingConfig(TrainingConfig):
    """YOLO检测模型训练配置"""
    model_size: str = "n"  # n, s, m, l, x
    epochs: int = 100
    batch_size: int = 16
    learning_rate: float = 0.001
    weight_decay: float = 0.0005
    momentum: float = 0.937
    patience: int = 20
    imgsz: int = 640
    augment: bool = True
    mosaic: float = 1.0
    
    def get_model_name(self) -> str:
        return f"yolov8{self.model_size}"


@dataclass
class VLMTrainingConfig(TrainingConfig):
    """VLM微调配置"""
    base_model: str = "qwen-vl-plus"
    lora_rank: int = 8
    lora_alpha: int = 16
    lora_dropout: float = 0.05
    epochs: int = 3
    batch_size: int = 4
    learning_rate: float = 1e-4
    warmup_steps: int = 100
    max_seq_length: int = 2048
    gradient_accumulation_steps: int = 4


@dataclass
class LLMTrainingConfig(TrainingConfig):
    """LLM微调配置"""
    base_model: str = "qwen-7b"
    lora_rank: int = 8
    lora_alpha: int = 16
    lora_dropout: float = 0.05
    epochs: int = 3
    batch_size: int = 2
    learning_rate: float = 5e-5
    warmup_steps: int = 100
    max_seq_length: int = 2048
    gradient_accumulation_steps: int = 8
    use_qlora: bool = True


@dataclass
class DatasetConfig:
    """数据集配置"""
    name: str
    data_dir: str
    train_split: float = 0.8
    val_split: float = 0.1
    test_split: float = 0.1
    augmentation: bool = True
    num_samples: Optional[int] = None
    
    def validate(self):
        """验证配置"""
        total = self.train_split + self.val_split + self.test_split
        assert abs(total - 1.0) < 1e-6, f"Split ratios must sum to 1.0, got {total}"
        assert Path(self.data_dir).exists(), f"Data directory not found: {self.data_dir}"


# ==================== 基础训练器 ====================

class BaseTrainer(ABC):
    """基础训练器抽象类"""
    
    def __init__(self, config: TrainingConfig, dataset_config: DatasetConfig):
        self.config = config
        self.dataset_config = dataset_config
        self.device = config.device
        self.model = None
        self.optimizer = None
        self.scheduler = None
        self.best_metric = None
        self.start_epoch = 0
        
        # 创建日志文件
        self.log_file = Path(config.log_dir) / f"{config.project_name}_{datetime.now().strftime('%Y%m%d_%H%M%S')}.log"
        self.setup_logging()
        
        logger.info(f"Initialized {self.__class__.__name__}")
    
    def setup_logging(self):
        """设置日志"""
        file_handler = logging.FileHandler(self.log_file)
        file_handler.setFormatter(logging.Formatter(
            '%(asctime)s - %(name)s - %(levelname)s - %(message)s'
        ))
        logger.addHandler(file_handler)
    
    @abstractmethod
    def build_model(self):
        """构建模型"""
        pass
    
    @abstractmethod
    def load_data(self) -> Tuple[Any, Any, Any]:
        """加载数据集"""
        pass
    
    @abstractmethod
    def train_epoch(self, epoch: int) -> Dict[str, float]:
        """训练一个epoch"""
        pass
    
    @abstractmethod
    def validate(self) -> Dict[str, float]:
        """验证"""
        pass
    
    def train(self):
        """完整训练流程"""
        logger.info("Starting training...")
        self.build_model()
        train_loader, val_loader, test_loader = self.load_data()
        
        for epoch in range(self.start_epoch, self.config.epochs):
            logger.info(f"\nEpoch {epoch+1}/{self.config.epochs}")
            train_metrics = self.train_epoch(epoch)
            val_metrics = self.validate()
            logger.info(f"Train: {train_metrics}, Val: {val_metrics}")
            self.save_checkpoint(epoch, val_metrics)
        
        logger.info("Training completed!")
        return self.best_metric
    
    def save_checkpoint(self, epoch: int, metrics: Dict[str, float]):
        """保存检查点"""
        checkpoint_path = Path(self.config.checkpoint_dir) / f"epoch_{epoch:03d}.pt"
        logger.info(f"Saving checkpoint to {checkpoint_path}")
    
    def save_model(self, path: str):
        """保存最终模型"""
        logger.info(f"Saving model to {path}")
