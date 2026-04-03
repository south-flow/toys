"""
Model Training Framework - 配置加载和主程序

支持从YAML/JSON配置文件加载训练配置
"""

import json
import logging
from typing import Dict, Any, Tuple
from pathlib import Path

from .base_trainer import (
    TrainingConfig, YOLOTrainingConfig, VLMTrainingConfig,
    LLMTrainingConfig, DatasetConfig
)
from .trainers import TrainerFactory

logger = logging.getLogger(__name__)


# ==================== 配置加载器 ====================

class ConfigLoader:
    """配置加载器"""
    
    @staticmethod
    def load_yaml(config_path: str) -> Dict[str, Any]:
        """从YAML文件加载配置"""
        try:
            import yaml
        except ImportError:
            logger.error("PyYAML not installed. Install with: pip install pyyaml")
            raise
        
        with open(config_path, 'r', encoding='utf-8') as f:
            return yaml.safe_load(f)
    
    @staticmethod
    def load_json(config_path: str) -> Dict[str, Any]:
        """从JSON文件加载配置"""
        with open(config_path, 'r', encoding='utf-8') as f:
            return json.load(f)
    
    @staticmethod
    def create_config(config_dict: Dict[str, Any]) -> Tuple[TrainingConfig, DatasetConfig]:
        """从字典创建配置对象"""
        model_type = config_dict.get("model_type", "yolo")
        
        # 创建训练配置
        training_dict = config_dict.get("training", {})
        training_dict["model_type"] = model_type
        
        if model_type == "yolo":
            training_config = YOLOTrainingConfig(**training_dict)
        elif model_type == "vlm":
            training_config = VLMTrainingConfig(**training_dict)
        elif model_type == "llm":
            training_config = LLMTrainingConfig(**training_dict)
        else:
            training_config = TrainingConfig(**training_dict)
        
        # 创建数据集配置
        dataset_config = DatasetConfig(**config_dict.get("dataset", {}))
        dataset_config.validate()
        
        return training_config, dataset_config


# ==================== 配置示例生成器 ====================

class ConfigGenerator:
    """配置示例生成器"""
    
    @staticmethod
    def generate_yolo_config(output_path: str = "config_yolo.json"):
        """生成YOLO训练配置示例"""
        config = {
            "model_type": "yolo",
            "training": {
                "project_name": "toy_detection",
                "model_size": "n",
                "epochs": 100,
                "batch_size": 16,
                "learning_rate": 0.001,
                "patience": 20,
                "imgsz": 640,
                "device": "cuda",
            },
            "dataset": {
                "name": "toy_dataset",
                "data_dir": "./data/toy_detection",
                "train_split": 0.8,
                "val_split": 0.1,
                "test_split": 0.1,
                "augmentation": True,
            }
        }
        
        with open(output_path, 'w') as f:
            json.dump(config, f, indent=2)
        
        logger.info(f"Generated YOLO config: {output_path}")
        return config
    
    @staticmethod
    def generate_vlm_config(output_path: str = "config_vlm.json"):
        """生成VLM微调配置示例"""
        config = {
            "model_type": "vlm",
            "training": {
                "project_name": "toy_vlm_finetune",
                "base_model": "qwen-vl-plus",
                "lora_rank": 8,
                "lora_alpha": 16,
                "epochs": 3,
                "batch_size": 4,
                "learning_rate": 1e-4,
                "device": "cuda",
            },
            "dataset": {
                "name": "toy_vlm_dataset",
                "data_dir": "./data/toy_vlm",
                "train_split": 0.8,
                "val_split": 0.1,
                "test_split": 0.1,
                "augmentation": True,
            }
        }
        
        with open(output_path, 'w') as f:
            json.dump(config, f, indent=2)
        
        logger.info(f"Generated VLM config: {output_path}")
        return config
    
    @staticmethod
    def generate_llm_config(output_path: str = "config_llm.json"):
        """生成LLM微调配置示例"""
        config = {
            "model_type": "llm",
            "training": {
                "project_name": "toy_llm_finetune",
                "base_model": "qwen-7b",
                "lora_rank": 8,
                "lora_alpha": 16,
                "epochs": 3,
                "batch_size": 2,
                "learning_rate": 5e-5,
                "use_qlora": True,
                "device": "cuda",
            },
            "dataset": {
                "name": "toy_llm_dataset",
                "data_dir": "./data/toy_llm",
                "train_split": 0.8,
                "val_split": 0.1,
                "test_split": 0.1,
            }
        }
        
        with open(output_path, 'w') as f:
            json.dump(config, f, indent=2)
        
        logger.info(f"Generated LLM config: {output_path}")
        return config


# ==================== 主程序 ====================

def main():
    """主函数"""
    import argparse
    
    parser = argparse.ArgumentParser(
        description="Model Training Framework",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Examples:
  python -m toys.src.training.main --config config.json --mode train
  python -m toys.src.training.main --generate-config yolo
  python -m toys.src.training.main --list-trainers
        """
    )
    
    parser.add_argument("--config", type=str, help="Config file path (JSON or YAML)")
    parser.add_argument("--mode", choices=["train", "evaluate", "export"], default="train", help="Run mode")
    parser.add_argument("--generate-config", choices=["yolo", "vlm", "llm"], help="Generate example config")
    parser.add_argument("--list-trainers", action="store_true", help="List available trainers")
    
    args = parser.parse_args()
    
    # 生成配置示例
    if args.generate_config:
        if args.generate_config == "yolo":
            ConfigGenerator.generate_yolo_config()
        elif args.generate_config == "vlm":
            ConfigGenerator.generate_vlm_config()
        elif args.generate_config == "llm":
            ConfigGenerator.generate_llm_config()
        return
    
    # 列出可用训练器
    if args.list_trainers:
        trainers = TrainerFactory.list_trainers()
        print("Available trainers:")
        for trainer in trainers:
            print(f"  - {trainer}")
        return
    
    # 训练模式
    if not args.config:
        parser.print_help()
        return
    
    # 加载配置
    config_path = args.config
    if config_path.endswith(".yaml") or config_path.endswith(".yml"):
        config_dict = ConfigLoader.load_yaml(config_path)
    elif config_path.endswith(".json"):
        config_dict = ConfigLoader.load_json(config_path)
    else:
        raise ValueError(f"Unsupported config format: {config_path}")
    
    training_config, dataset_config = ConfigLoader.create_config(config_dict)
    
    # 创建训练器
    trainer = TrainerFactory.create(training_config, dataset_config)
    
    # 执行训练
    if args.mode == "train":
        trainer.train()
    elif args.mode == "evaluate":
        metrics = trainer.validate()
        logger.info(f"Evaluation results: {metrics}")
    elif args.mode == "export":
        trainer.save_model(f"{training_config.output_dir}/{training_config.project_name}_final.pt")


if __name__ == "__main__":
    main()
