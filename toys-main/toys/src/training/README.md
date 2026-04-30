"""
Model Training Framework - 项目总结

完整的、便于扩展的模型训练框架
"""

# Model Training Framework - 项目总结

## 项目概述

这是一个为 Toy AI 项目设计的**模块化、可扩展的模型训练框架**，支持多种模型类型的训练和微调。

## 核心特性

### 1. 模块化设计
- **BaseTrainer**: 抽象基类，定义训练器接口
- **具体训练器**: YOLOTrainer, VLMTrainer, LLMTrainer, CustomTrainer
- **工厂模式**: TrainerFactory 便于创建和管理训练器

### 2. 配置驱动
- 支持JSON和YAML配置文件
- 自动配置验证
- 配置示例生成器

### 3. 易于扩展
- 继承 BaseTrainer 即可添加新的训练器
- 注册机制支持动态添加训练器
- 灵活的配置系统

### 4. 完整的日志和监控
- 自动日志记录
- 检查点保存
- 训练指标跟踪

## 文件结构

```
toys/src/training/
├── __init__.py              # 模块初始化
├── base_trainer.py          # 基础类和配置
├── trainers.py              # 具体训练器实现
├── main.py                  # 配置加载和主程序
└── README.md                # 本文件

docs/
└── MODEL_TRAINING_GUIDE.md  # 详细使用指南

scripts/
└── training_examples.py     # 使用示例
```

## 快速开始

### 方式1: 命令行使用

```bash
# 生成配置文件
python -m toys.src.training.main --generate-config yolo

# 开始训练
python -m toys.src.training.main --config config_yolo.json --mode train

# 评估模型
python -m toys.src.training.main --config config_yolo.json --mode evaluate
```

### 方式2: Python API

```python
from toys.src.training import (
    YOLOTrainingConfig,
    DatasetConfig,
    TrainerFactory,
)

# 创建配置
training_config = YOLOTrainingConfig(
    project_name="my_project",
    epochs=100,
)

dataset_config = DatasetConfig(
    name="my_dataset",
    data_dir="./data",
)

# 创建和运行训练器
trainer = TrainerFactory.create(training_config, dataset_config)
trainer.train()
```

### 方式3: 运行示例

```bash
python toys/scripts/training_examples.py
```

## 支持的模型类型

### 1. YOLO (物体检测)
- 支持所有YOLO版本 (n, s, m, l, x)
- 自动数据增强
- 早停机制

**配置参数**:
- model_size: 模型大小
- epochs: 训练轮数
- batch_size: 批大小
- learning_rate: 学习率
- patience: 早停耐心值

### 2. VLM (视觉语言模型微调)
- 支持LoRA微调
- 基础模型: qwen-vl-plus, qwen-vl-max等
- 低显存占用

**配置参数**:
- base_model: 基础模型
- lora_rank: LoRA秩
- lora_alpha: LoRA alpha
- epochs: 微调轮数

### 3. LLM (大语言模型微调)
- 支持LoRA和QLoRA
- 基础模型: qwen-7b, qwen-14b等
- 梯度累积支持

**配置参数**:
- base_model: 基础模型
- use_qlora: 是否使用QLoRA
- lora_rank: LoRA秩
- epochs: 微调轮数

### 4. 自定义模型
- 继承 BaseTrainer
- 实现必要的方法
- 注册到工厂

## 配置文件示例

### YOLO配置

```json
{
  "model_type": "yolo",
  "training": {
    "project_name": "toy_detection",
    "model_size": "m",
    "epochs": 100,
    "batch_size": 32,
    "learning_rate": 0.001,
    "device": "cuda"
  },
  "dataset": {
    "name": "toy_dataset",
    "data_dir": "./data/toy_detection",
    "train_split": 0.8,
    "val_split": 0.1,
    "test_split": 0.1
  }
}
```

### VLM配置

```json
{
  "model_type": "vlm",
  "training": {
    "project_name": "toy_vlm",
    "base_model": "qwen-vl-plus",
    "lora_rank": 8,
    "epochs": 3,
    "batch_size": 4,
    "learning_rate": 0.0001,
    "device": "cuda"
  },
  "dataset": {
    "name": "toy_vlm_dataset",
    "data_dir": "./data/toy_vlm"
  }
}
```

## 扩展框架

### 添加新的训练器

```python
from toys.src.training import BaseTrainer, TrainingConfig, DatasetConfig

class MyTrainer(BaseTrainer):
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

# 注册
from toys.src.training import TrainerFactory
TrainerFactory.register("my_trainer", MyTrainer)
```

### 添加新的配置类

```python
from dataclasses import dataclass
from toys.src.training import TrainingConfig

@dataclass
class MyConfig(TrainingConfig):
    custom_param: str = "default"
```

## 最佳实践

### 1. 数据准备
- 确保数据集格式正确
- 验证数据集大小和质量
- 使用合适的数据增强策略

### 2. 超参数调优
- 从默认参数开始
- 逐步调整学习率
- 监控训练曲线

### 3. 模型评估
- 在测试集上评估
- 记录所有指标
- 对比不同配置

### 4. 模型保存
- 定期保存检查点
- 保存最佳模型
- 记录训练配置

## 常见问题

### Q1: 如何使用GPU训练？
A: 在配置中设置 `"device": "cuda"`

### Q2: 如何减少显存占用？
A: 
- 降低 batch_size
- 使用 QLoRA (LLM)
- 启用梯度累积

### Q3: 如何添加新的模型类型？
A: 继承 BaseTrainer 并注册到 TrainerFactory

### Q4: 如何恢复中断的训练？
A: 加载检查点并继续训练（需在具体训练器中实现）

## 依赖项

### 必需
- Python 3.8+
- PyYAML (配置文件)

### 可选
- ultralytics (YOLO训练)
- transformers (VLM/LLM)
- peft (LoRA/QLoRA)
- torch (深度学习)

## 使用示例

详见 `toys/scripts/training_examples.py`

运行示例:
```bash
python toys/scripts/training_examples.py
```

## 详细文档

详见 `docs/MODEL_TRAINING_GUIDE.md`

## 项目结构总结

```
toys/
├── src/
│   └── training/              # 训练框架
│       ├── __init__.py
│       ├── base_trainer.py    # 基础类
│       ├── trainers.py        # 具体实现
│       └── main.py            # 主程序
├── scripts/
│   └── training_examples.py   # 使用示例
└── docs/
    └── MODEL_TRAINING_GUIDE.md # 详细指南
```

## 下一步

1. **实现具体的数据加载器**: 为YOLO、VLM、LLM实现具体的数据加载逻辑
2. **添加更多训练器**: 支持更多模型类型
3. **性能优化**: 添加分布式训练支持
4. **监控和可视化**: 集成TensorBoard或Wandb

## 许可证

MIT License

## 联系方式

如有问题或建议，请提交Issue或Pull Request。
"""
