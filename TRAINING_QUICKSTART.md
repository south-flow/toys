"""
Model Training Framework - 快速使用指南

如何正确使用训练框架
"""

# Model Training Framework - 快速使用指南

## 问题解决

### 问题: ModuleNotFoundError: No module named 'toys'

**原因**: 在错误的目录下运行命令

**解决方案**: 始终在项目根目录 (`e:\toys-main`) 运行命令

```bash
# 错误 ❌
cd e:\toys-main\docs
python -m toys.src.training.main --generate-config yolo

# 正确 ✅
cd e:\toys-main
python -m toys.src.training.main --generate-config yolo
```

## 快速开始

### 步骤1: 进入项目根目录

```bash
cd e:\toys-main
```

### 步骤2: 生成配置文件

```bash
# 生成YOLO训练配置
python -m toys.src.training.main --generate-config yolo

# 生成VLM微调配置
python -m toys.src.training.main --generate-config vlm

# 生成LLM微调配置
python -m toys.src.training.main --generate-config llm
```

**输出文件**:
- `config_yolo.json` - YOLO物体检测配置
- `config_vlm.json` - VLM视觉语言模型微调配置
- `config_llm.json` - LLM大语言模型微调配置

### 步骤3: 查看可用的训练器

```bash
python -m toys.src.training.main --list-trainers
```

**输出**:
```
Available trainers:
  - yolo
  - vlm
  - llm
  - custom
```

### 步骤4: 修改配置文件

编辑生成的配置文件，根据你的需求调整参数。

**YOLO配置示例** (`config_yolo.json`):
```json
{
  "model_type": "yolo",
  "training": {
    "project_name": "toy_detection",
    "model_size": "n",        # 改为 "m" 或 "l" 获得更好的精度
    "epochs": 100,            # 改为 50 快速测试
    "batch_size": 16,         # 根据GPU显存调整
    "learning_rate": 0.001,
    "patience": 20,
    "imgsz": 640,
    "device": "cuda"          # 确保使用GPU
  },
  "dataset": {
    "name": "toy_dataset",
    "data_dir": "./data/toy_detection",  # 改为你的数据目录
    "train_split": 0.8,
    "val_split": 0.1,
    "test_split": 0.1,
    "augmentation": true
  }
}
```

### 步骤5: 准备数据集

#### YOLO数据集格式

```
data/toy_detection/
├── images/
│   ├── train/
│   │   ├── image1.jpg
│   │   ├── image2.jpg
│   │   └── ...
│   ├── val/
│   │   └── ...
│   └── test/
│       └── ...
├── labels/
│   ├── train/
│   │   ├── image1.txt
│   │   ├── image2.txt
│   │   └── ...
│   ├── val/
│   │   └── ...
│   └── test/
│       └── ...
└── data.yaml
```

**data.yaml 格式**:
```yaml
path: /path/to/data
train: images/train
val: images/val
test: images/test

nc: 5  # 类别数
names: ['pikachu', 'doraemon', 'toy1', 'toy2', 'toy3']
```

#### VLM/LLM数据集格式

```
data/toy_vlm/
├── train.json
├── val.json
└── test.json
```

**JSON格式**:
```json
[
  {
    "image": "path/to/image.jpg",
    "text": "这是一个皮卡丘玩具",
    "label": "pikachu"
  },
  {
    "image": "path/to/image2.jpg",
    "text": "这是一个哆啦A梦玩具",
    "label": "doraemon"
  }
]
```

### 步骤6: 开始训练

```bash
# 训练YOLO模型
python -m toys.src.training.main --config config_yolo.json --mode train

# 评估模型
python -m toys.src.training.main --config config_yolo.json --mode evaluate

# 导出模型
python -m toys.src.training.main --config config_yolo.json --mode export
```

## Python API 使用

### 基础使用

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
    device="cuda",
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

### 自定义训练器

```python
from toys.src.training import BaseTrainer, TrainerFactory

class MyTrainer(BaseTrainer):
    def build_model(self):
        print("Building model...")
        # 实现你的模型构建逻辑
    
    def load_data(self):
        print("Loading data...")
        # 实现你的数据加载逻辑
        return train_loader, val_loader, test_loader
    
    def train_epoch(self, epoch):
        print(f"Training epoch {epoch+1}")
        # 实现训练逻辑
        return {"loss": 0.5}
    
    def validate(self):
        print("Validating...")
        # 实现验证逻辑
        return {"accuracy": 0.85}

# 注册自定义训练器
TrainerFactory.register("my_trainer", MyTrainer)

# 使用自定义训练器
from toys.src.training import TrainingConfig
config = TrainingConfig(
    project_name="my_project",
    model_type="my_trainer",
)
trainer = TrainerFactory.create(config, dataset_config)
trainer.train()
```

## 常见问题

### Q1: 如何使用GPU训练？

A: 在配置文件中设置 `"device": "cuda"`

```json
{
  "training": {
    "device": "cuda"
  }
}
```

### Q2: 如何减少显存占用？

A: 降低 `batch_size` 或使用更小的模型

```json
{
  "training": {
    "batch_size": 8,      # 从16改为8
    "model_size": "n"     # 使用最小模型
  }
}
```

### Q3: 如何快速测试配置？

A: 使用较少的轮数和较小的数据集

```json
{
  "training": {
    "epochs": 5,          # 快速测试
    "batch_size": 8
  },
  "dataset": {
    "num_samples": 100    # 限制样本数
  }
}
```

### Q4: 训练过程中如何监控进度？

A: 查看日志文件

```bash
# 日志文件位置
./logs/toy_detection_YYYYMMDD_HHMMSS.log

# 实时查看日志
tail -f ./logs/toy_detection_*.log
```

### Q5: 如何恢复中断的训练？

A: 加载检查点（需要在具体训练器中实现）

```python
trainer.load_checkpoint("./checkpoints/epoch_050.pt")
trainer.train()
```

## 配置参数说明

### 通用参数

| 参数 | 说明 | 默认值 | 示例 |
|------|------|--------|------|
| project_name | 项目名称 | - | "toy_detection" |
| model_type | 模型类型 | "yolo" | "yolo", "vlm", "llm" |
| output_dir | 输出目录 | "./outputs/models" | "./my_models" |
| device | 运行设备 | "cuda" | "cuda", "cpu" |
| seed | 随机种子 | 42 | 42 |

### YOLO特定参数

| 参数 | 说明 | 默认值 | 建议值 |
|------|------|--------|--------|
| model_size | 模型大小 | "n" | "n"(快速), "m"(平衡), "l"(精准) |
| epochs | 训练轮数 | 100 | 50-200 |
| batch_size | 批大小 | 16 | 8-64 (根据GPU显存) |
| learning_rate | 学习率 | 0.001 | 0.0001-0.01 |
| patience | 早停耐心值 | 20 | 10-50 |
| imgsz | 输入图像大小 | 640 | 320-1280 |

### VLM/LLM特定参数

| 参数 | 说明 | 默认值 | 建议值 |
|------|------|--------|--------|
| base_model | 基础模型 | "qwen-vl-plus" | 根据需求选择 |
| lora_rank | LoRA秩 | 8 | 4-16 |
| lora_alpha | LoRA alpha | 16 | 8-32 |
| epochs | 微调轮数 | 3 | 1-10 |
| batch_size | 批大小 | 4 | 1-8 |
| learning_rate | 学习率 | 1e-4 | 1e-5 to 1e-3 |

## 最佳实践

### 1. 数据准备
- ✅ 确保数据集格式正确
- ✅ 验证数据集大小和质量
- ✅ 使用合适的数据增强策略
- ✅ 保持训练/验证/测试集的平衡

### 2. 超参数调优
- ✅ 从默认参数开始
- ✅ 逐步调整学习率
- ✅ 监控训练曲线
- ✅ 使用早停防止过拟合

### 3. 模型评估
- ✅ 在测试集上评估最终模型
- ✅ 记录所有指标
- ✅ 对比不同配置的结果
- ✅ 保存最佳模型

### 4. 生产部署
- ✅ 导出训练好的模型
- ✅ 测试模型推理速度
- ✅ 集成到主应用
- ✅ 监控模型性能

## 文件清单

### 生成的配置文件
- ✅ `config_yolo.json` - YOLO配置
- ✅ `config_vlm.json` - VLM配置
- ✅ `config_llm.json` - LLM配置

### 框架文件
- ✅ `toys/src/training/__init__.py`
- ✅ `toys/src/training/base_trainer.py`
- ✅ `toys/src/training/trainers.py`
- ✅ `toys/src/training/main.py`

### 文档
- ✅ `docs/MODEL_TRAINING_GUIDE.md` - 详细指南
- ✅ `docs/MODEL_TRAINING_SUMMARY.md` - 项目总结
- ✅ `toys/src/training/README.md` - 项目概述

### 示例
- ✅ `toys/scripts/training_examples.py` - 使用示例

## 下一步

1. **准备数据集** - 按照格式要求准备你的数据
2. **修改配置** - 根据需求调整配置参数
3. **开始训练** - 运行训练命令
4. **监控进度** - 查看日志和指标
5. **评估模型** - 在测试集上评估
6. **导出模型** - 导出训练好的模型
7. **集成应用** - 集成到主应用中

## 获取帮助

- 📖 详细指南: `docs/MODEL_TRAINING_GUIDE.md`
- 📝 项目总结: `docs/MODEL_TRAINING_SUMMARY.md`
- 💡 使用示例: `toys/scripts/training_examples.py`
- 🔧 框架代码: `toys/src/training/`

---

**记住**: 始终在项目根目录 (`e:\toys-main`) 运行命令！
"""
