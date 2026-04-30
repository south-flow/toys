#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""
Model Training Framework - 使用示例

演示如何使用训练框架进行模型训练
"""

import sys
from pathlib import Path

# 添加项目路径
ROOT = Path(__file__).parent.parent
sys.path.insert(0, str(ROOT))


def example_1_generate_config():
    """示例1: 生成配置文件"""
    print("\n" + "="*60)
    print("示例1: 生成配置文件")
    print("="*60)
    
    from toys.src.training import ConfigGenerator
    
    # 生成YOLO配置
    ConfigGenerator.generate_yolo_config("config_yolo_example.json")
    print("[OK] YOLO配置已生成: config_yolo_example.json")
    
    # 生成VLM配置
    ConfigGenerator.generate_vlm_config("config_vlm_example.json")
    print("[OK] VLM配置已生成: config_vlm_example.json")
    
    # 生成LLM配置
    ConfigGenerator.generate_llm_config("config_llm_example.json")
    print("[OK] LLM配置已生成: config_llm_example.json")


def example_2_list_trainers():
    """示例2: 列出可用的训练器"""
    print("\n" + "="*60)
    print("示例2: 列出可用的训练器")
    print("="*60)
    
    from toys.src.training import TrainerFactory
    
    trainers = TrainerFactory.list_trainers()
    print("[INFO] 可用的训练器:")
    for trainer in trainers:
        print(f"  - {trainer}")


def example_3_create_trainer_programmatically():
    """示例3: 通过Python API创建训练器"""
    print("\n" + "="*60)
    print("示例3: 通过Python API创建训练器")
    print("="*60)
    
    from toys.src.training import (
        YOLOTrainingConfig,
        DatasetConfig,
        TrainerFactory,
    )
    
    # 创建YOLO训练配置
    training_config = YOLOTrainingConfig(
        project_name="toy_detection_demo",
        model_size="n",
        epochs=10,
        batch_size=16,
        learning_rate=0.001,
        device="cpu",  # 使用CPU以便演示
    )
    
    # 创建数据集配置
    dataset_config = DatasetConfig(
        name="toy_dataset",
        data_dir="./data/toy_detection",
        train_split=0.8,
        val_split=0.1,
        test_split=0.1,
    )
    
    print(f"[INFO] 训练配置:")
    print(f"  项目名: {training_config.project_name}")
    print(f"  模型大小: {training_config.model_size}")
    print(f"  轮数: {training_config.epochs}")
    print(f"  批大小: {training_config.batch_size}")
    
    print(f"\n[INFO] 数据集配置:")
    print(f"  数据集名: {dataset_config.name}")
    print(f"  数据目录: {dataset_config.data_dir}")
    print(f"  训练/验证/测试比例: {dataset_config.train_split}/{dataset_config.val_split}/{dataset_config.test_split}")
    
    # 创建训练器
    try:
        trainer = TrainerFactory.create(training_config, dataset_config)
        print(f"\n[OK] 训练器已创建: {trainer.__class__.__name__}")
    except Exception as e:
        print(f"\n[WARN] 训练器创建失败: {e}")
        print("[INFO] 这是正常的，因为数据集目录不存在")


def example_4_custom_trainer():
    """示例4: 创建自定义训练器"""
    print("\n" + "="*60)
    print("示例4: 创建自定义训练器")
    print("="*60)
    
    from toys.src.training import (
        BaseTrainer,
        TrainingConfig,
        DatasetConfig,
        TrainerFactory,
    )
    
    class SimpleTrainer(BaseTrainer):
        """简单的自定义训练器"""
        
        def build_model(self):
            print("[CUSTOM] Building model...")
            self.model = "SimpleModel"
        
        def load_data(self):
            print("[CUSTOM] Loading data...")
            return None, None, None
        
        def train_epoch(self, epoch):
            print(f"[CUSTOM] Training epoch {epoch+1}")
            return {"loss": 0.5 - epoch * 0.05}
        
        def validate(self):
            print("[CUSTOM] Validating...")
            return {"accuracy": 0.8}
    
    # 注册自定义训练器
    TrainerFactory.register("simple", SimpleTrainer)
    print("[OK] 自定义训练器已注册: simple")
    
    # 创建配置
    config = TrainingConfig(
        project_name="simple_demo",
        model_type="simple",
        epochs=3,
    )
    
    dataset_config = DatasetConfig(
        name="demo_dataset",
        data_dir="./data",
    )
    
    # 创建训练器
    try:
        trainer = TrainerFactory.create(config, dataset_config)
        print(f"[OK] 自定义训练器已创建: {trainer.__class__.__name__}")
    except Exception as e:
        print(f"[ERROR] 创建失败: {e}")


def example_5_load_from_config_file():
    """示例5: 从配置文件加载"""
    print("\n" + "="*60)
    print("示例5: 从配置文件加载")
    print("="*60)
    
    from toys.src.training import ConfigLoader
    import json
    
    # 创建示例配置
    config_dict = {
        "model_type": "yolo",
        "training": {
            "project_name": "example_project",
            "model_size": "n",
            "epochs": 5,
            "batch_size": 16,
            "device": "cpu",
        },
        "dataset": {
            "name": "example_dataset",
            "data_dir": "./data/example",
        }
    }
    
    # 保存配置
    config_file = "example_config.json"
    with open(config_file, 'w') as f:
        json.dump(config_dict, f, indent=2)
    
    print(f"[OK] 配置文件已保存: {config_file}")
    
    # 加载配置
    loaded_config = ConfigLoader.load_json(config_file)
    training_config, dataset_config = ConfigLoader.create_config(loaded_config)
    
    print(f"\n[INFO] 加载的配置:")
    print(f"  项目名: {training_config.project_name}")
    print(f"  模型类型: {training_config.model_type}")
    print(f"  轮数: {training_config.epochs}")


def main():
    """主函数"""
    print("\n" + "="*60)
    print("Model Training Framework - 使用示例")
    print("="*60)
    
    print("\n请选择要运行的示例:")
    print("1. 生成配置文件")
    print("2. 列出可用的训练器")
    print("3. 通过Python API创建训练器")
    print("4. 创建自定义训练器")
    print("5. 从配置文件加载")
    print("0. 运行所有示例")
    
    choice = input("\n请选择 (0-5): ").strip()
    
    if choice == "1":
        example_1_generate_config()
    elif choice == "2":
        example_2_list_trainers()
    elif choice == "3":
        example_3_create_trainer_programmatically()
    elif choice == "4":
        example_4_custom_trainer()
    elif choice == "5":
        example_5_load_from_config_file()
    elif choice == "0":
        example_1_generate_config()
        example_2_list_trainers()
        example_3_create_trainer_programmatically()
        example_4_custom_trainer()
        example_5_load_from_config_file()
    else:
        print("[ERROR] 无效选择")
    
    print("\n" + "="*60)
    print("示例运行完成!")
    print("="*60 + "\n")


if __name__ == "__main__":
    main()
