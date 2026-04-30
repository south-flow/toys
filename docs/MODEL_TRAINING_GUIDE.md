"""
Model Training Framework - 使用指南

这个框架提供了一个可扩展的模型训练系统，支持多种模型类型。
"""

# Model Training Framework - 使用指南

## 1. 快速开始

### 1.1 生成配置文件

```bash
# 生成YOLO训练配置
python -m toys.src.training.main --generate-config yolo

# 生成VLM微调配置
python -m toys.src.training.main --generate-config vlm

# 生成LLM微调配置
python -m toys.src.training.main --generate-config llm
```

### 1.2 开始训练

```bash
# 使用配置文件训练
python -m toys.src.training.main --config config_yolo.json --mode train

# 评估模型
python -m toys.src.training.main --config config_yolo.json --mode evaluate

# 导出模型
python -m toys.src.training.main --config config_yolo.json --mode export
```

### 1.3 列出可用训练器

```bash
python -m toys.src.training.main --list-trainers
```

## 2. 配置文件格式

### 2.1 YOLO配置示例

```json
{
  "model_type": "yolo",
  "training": {
    "project_name": "toy_detection",
    "model_size": "n",
    "epochs": 100,
    "batch_size": 16,
    "learning_rate": 0.001,
    "patience": 20,
    "imgsz": 640,
    "device": "cuda"
  },
  "dataset": {
    "name": "toy_dataset",
    "data_dir": "./data/toy_detection",
    "train_split": 0.8,
    "val_split": 0.1,
    "test_split": 0.1,
    "augmentation": true
  }
}
```

### 2.2 VLM配置示例

```json
{
  "model_type": "vlm",
  "training": {
    "project_name": "toy_vlm_finetune",
    "base_model": "qwen-vl-plus",
    "lora_rank": 8,
    "lora_alpha": 16,
    "epochs": 3,
    "batch_size": 4,
    "learning_rate": 0.0001,
    "device": "cuda"
  },
  "dataset": {
    "name": "toy_vlm_dataset",
    "data_dir": "./data/toy_vlm",
    "train_split": 0.8,
    "val_split": 0.1,
    "test_split": 0.1,
    "augmentation": true
  }
}
```

### 2.3 LLM配置示例

```json
{
  "model_type": "llm",
  "training": {
    "project_name": "toy_llm_finetune",
    "base_model": "qwen-7b",
    "lora_rank": 8,
    "lora_alpha": 16,
    "epochs": 3,
    "batch_size": 2,
    "learning_rate": 0.00005,
    "use_qlora": true,
    "device": "cuda"
  },
  "dataset": {
    "name": "toy_llm_dataset",
    "data_dir": "./data/toy_llm",
    "train_split": 0.8,
    "val_split": 0.1,
    "test_split": 0.1
  }
}
```

## 3. Python API使用

### 3.1 基础使用

```python
from toys.src.training import (
    YOLOTrainingConfig,
    DatasetConfig,
    TrainerFactory,
)

# 创建配置
training_config = YOLOTrainingConfig(
    project_name="my_toy_detection",
    model_size="m",
    epochs=50,
    batch_size=32,
)

dataset_config = DatasetConfig(
    name="my_dataset",
    data_dir="./data/toy_detection",
)

# 创建训练器
trainer = TrainerFactory.create(training_config, dataset_config)

# 开始训练
trainer.train()
```

### 3.2 自定义训练器

```python
from toys.src.training import BaseTrainer, TrainingConfig, DatasetConfig

class MyCustomTrainer(BaseTrainer):
    """自定义训练器"""
    
    def build_model(self):
        # 实现模型构建逻辑
        pass
    
    def load_data(self):
        # 实现数据加载逻辑
        return train_loader, val_loader, test_loader
    
    def train_epoch(self, epoch):
        # 实现单个epoch的训练逻辑
        return {"loss": 0.5}
    
    def validate(self):
        # 实现验证逻辑
        return {"accuracy": 0.85}

# 注册自定义训练器
from toys.src.training import TrainerFactory
TrainerFactory.register("my_custom", MyCustomTrainer)

# 使用自定义训练器
config = TrainingConfig(
    project_name="my_project",
    model_type="my_custom",
)
trainer = TrainerFactory.create(config, dataset_config)
trainer.train()
```

### 3.3 从配置文件加载

```python
from toys.src.training import ConfigLoader, TrainerFactory

# 加载配置
training_config, dataset_config = ConfigLoader.create_config(
    ConfigLoader.load_json("config_yolo.json")
)

# 创建训练器
trainer = TrainerFactory.create(training_config, dataset_config)

# 训练
trainer.train()
```

## 4. 数据集准备

### 4.1 YOLO数据集格式

```
data/toy_detection/
├── images/
│   ├── train/
│   ├── val/
│   └── test/
├── labels/
│   ├── train/
│   ├── val/
│   └── test/
└── data.yaml
```

### 4.2 VLM/LLM数据集格式

```
data/toy_vlm/
├── train.json
├── val.json
└── test.json
```

每个JSON文件的格式：
```json
[
  {
    "image": "path/to/image.jpg",
    "text": "描述文本",
    "label": "标签"
  },
  ...
]
```

## 5. 配置参数说明

### 5.1 通用参数

| 参数 | 说明 | 默认值 |
|------|------|--------|
| project_name | 项目名称 | - |
| model_type | 模型类型 (yolo/vlm/llm/custom) | yolo |
| output_dir | 输出目录 | ./outputs/models |
| checkpoint_dir | 检查点目录 | ./checkpoints |
| log_dir | 日志目录 | ./logs |
| device | 运行设备 (cuda/cpu) | cuda |
| seed | 随机种子 | 42 |

### 5.2 YOLO特定参数

| 参数 | 说明 | 默认值 |
|------|------|--------|
| model_size | 模型大小 (n/s/m/l/x) | n |
| epochs | 训练轮数 | 100 |
| batch_size | 批大小 | 16 |
| learning_rate | 学习率 | 0.001 |
| patience | 早停耐心值 | 20 |
| imgsz | 输入图像大小 | 640 |

### 5.3 VLM/LLM特定参数

| 参数 | 说明 | 默认值 |
|------|------|--------|
| base_model | 基础模型名称 | qwen-vl-plus |
| lora_rank | LoRA秩 | 8 |
| lora_alpha | LoRA alpha | 16 |
| lora_dropout | LoRA dropout | 0.05 |
| epochs | 训练轮数 | 3 |
| batch_size | 批大小 | 4 |
| learning_rate | 学习率 | 1e-4 |

## 6. 扩展框架

### 6.1 添加新的训练器

```python
from toys.src.training import BaseTrainer, TrainingConfig, DatasetConfig

class MyNewTrainer(BaseTrainer):
    def build_model(self):
        # 实现模型构建
        pass
    
    def load_data(self):
        # 实现数据加载
        return train_loader, val_loader, test_loader
    
    def train_epoch(self, epoch):
        # 实现训练逻辑
        return metrics
    
    def validate(self):
        # 实现验证逻辑
        return metrics

# 注册新训练器
from toys.src.training import TrainerFactory
TrainerFactory.register("my_new_trainer", MyNewTrainer)
```

### 6.2 添加新的配置类

```python
from dataclasses import dataclass
from toys.src.training import TrainingConfig

@dataclass
class MyTrainingConfig(TrainingConfig):
    # 添加自定义参数
    custom_param1: str = "default"
    custom_param2: int = 100
```

## 7. 最佳实践

### 7.1 数据准备

1. 确保数据集格式正确
2. 验证数据集大小和质量
3. 使用合适的数据增强策略
4. 保持训练/验证/测试集的平衡

### 7.2 超参数调优

1. 从默认参数开始
2. 逐步调整学习率
3. 监控训练曲线
4. 使用早停防止过拟合

### 7.3 模型评估

1. 在测试集上评估最终模型
2. 记录所有指标
3. 对比不同配置的结果
4. 保存最佳模型

## 8. 常见问题

### Q1: 如何使用GPU训练？

A: 在配置文件中设置 `"device": "cuda"`

### Q2: 如何减少显存占用？

A: 
- 降低 batch_size
- 使用 QLoRA (LLM训练)
- 启用梯度累积

### Q3: 如何恢复中断的训练？

A: 加载检查点并继续训练（需要在具体训练器中实现）

### Q4: 如何导出训练好的模型？

A: 使用 `--mode export` 命令

## 9. 参考资源

- YOLO文档: https://docs.ultralytics.com/
- Hugging Face: https://huggingface.co/
- PEFT (LoRA): https://github.com/huggingface/peft
- Transformers: https://huggingface.co/docs/transformers/
"""
