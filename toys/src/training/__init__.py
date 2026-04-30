"""
Model Training Framework - 训练模块初始化

提供便捷的导入接口
"""

from .base_trainer import (
    BaseTrainer,
    TrainingConfig,
    YOLOTrainingConfig,
    VLMTrainingConfig,
    LLMTrainingConfig,
    DatasetConfig,
)

from .trainers import (
    YOLOTrainer,
    VLMTrainer,
    LLMTrainer,
    CustomTrainer,
    TrainerFactory,
)

from .main import (
    ConfigLoader,
    ConfigGenerator,
)

__all__ = [
    # Base classes
    "BaseTrainer",
    "TrainingConfig",
    "YOLOTrainingConfig",
    "VLMTrainingConfig",
    "LLMTrainingConfig",
    "DatasetConfig",
    # Trainers
    "YOLOTrainer",
    "VLMTrainer",
    "LLMTrainer",
    "CustomTrainer",
    "TrainerFactory",
    # Utilities
    "ConfigLoader",
    "ConfigGenerator",
]
