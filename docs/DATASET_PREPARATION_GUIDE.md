"""
数据集准备指南 - 如何准备玩具检测数据集

详细的数据准备步骤和工具
"""

# 数据集准备指南

## 1. 快速总结

### COCO 数据集评估

| 方面 | 评分 | 说明 |
|------|------|------|
| **玩具覆盖** | ❌ 很低 | COCO中玩具类别极少 |
| **适用性** | ❌ 不适合 | 不推荐直接用于玩具识别 |
| **推荐度** | ⭐⭐ | 仅作为预训练基础 |

### 推荐方案

✅ **最佳**: OpenImages + 自定义数据混合
✅ **次优**: 仅使用自定义玩具数据
✅ **快速**: 使用 COCO 预训练模型微调

---

## 2. 已生成的配置文件

### 2.1 OpenImages 配置

**文件**: `config_openimages.json`

```json
{
  "model_type": "yolo",
  "training": {
    "project_name": "toy_detection_openimages",
    "model_size": "m",
    "epochs": 100,
    "batch_size": 32,
    "learning_rate": 0.001,
    "device": "cuda"
  },
  "dataset": {
    "name": "openimages_toys",
    "data_dir": "./data/openimages"
  }
}
```

**适用场景**: 使用 OpenImages 玩具数据集训练

**使用命令**:
```bash
cd e:\toys-main
python -m toys.src.training.main --config config_openimages.json --mode train
```

---

### 2.2 自定义玩具数据配置

**文件**: `config_custom_toys.json`

```json
{
  "model_type": "yolo",
  "training": {
    "project_name": "toy_detection_custom",
    "model_size": "m",
    "epochs": 50,
    "batch_size": 16,
    "learning_rate": 0.001,
    "device": "cuda"
  },
  "dataset": {
    "name": "custom_toys",
    "data_dir": "./data/custom_toys"
  }
}
```

**适用场景**: 使用自己收集的玩具数据训练

**使用命令**:
```bash
cd e:\toys-main
python -m toys.src.training.main --config config_custom_toys.json --mode train
```

---

### 2.3 预训练+微调配置

**文件**: `config_pretrained.json`

```json
{
  "model_type": "yolo",
  "training": {
    "project_name": "toy_detection_pretrained",
    "model_size": "m",
    "epochs": 30,
    "batch_size": 32,
    "learning_rate": 0.0001,
    "device": "cuda"
  },
  "dataset": {
    "name": "toy_detection_mixed",
    "data_dir": "./data/toy_detection"
  }
}
```

**适用场景**: 使用预训练模型在自定义数据上微调

**使用命令**:
```bash
cd e:\toys-main
python -m toys.src.training.main --config config_pretrained.json --mode train
```

---

## 3. 数据准备步骤

### 步骤1: 下载 OpenImages 玩具数据

```bash
# 安装 OID 工具
pip install oid

# 下载玩具类别数据
oid download --dataset openimages --type_csv all --classes Toy --limit 5000

# 输出目录结构
openimages/
├── Toy/
│   ├── images/
│   └── annotations/
```

---

### 步骤2: 转换为 YOLO 格式

#### 方法1: 使用 Roboflow

1. 访问 https://roboflow.com/
2. 上传数据集
3. 选择 YOLO 格式导出
4. 下载转换后的数据

#### 方法2: 手动转换

```python
# convert_to_yolo.py
import os
import json
from pathlib import Path

def convert_openimages_to_yolo(input_dir, output_dir):
    """将 OpenImages 格式转换为 YOLO 格式"""
    
    # 创建输出目录
    Path(output_dir).mkdir(parents=True, exist_ok=True)
    
    # 处理图像和标注
    # ... 转换逻辑 ...
    
    print(f"转换完成: {output_dir}")

# 使用
convert_openimages_to_yolo("./openimages", "./data/openimages")
```

---

### 步骤3: 组织数据目录

```
data/openimages/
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

---

### 步骤4: 创建 data.yaml

```yaml
# data.yaml
path: /path/to/data
train: images/train
val: images/val
test: images/test

nc: 1  # 玩具类别数
names: ['toy']  # 类别名称
```

**多类别示例**:
```yaml
path: /path/to/data
train: images/train
val: images/val
test: images/test

nc: 10
names: ['pikachu', 'doraemon', 'toy_bear', 'toy_car', 'toy_doll', 'toy_robot', 'toy_plane', 'toy_ship', 'toy_ball', 'other_toy']
```

---

### 步骤5: 验证数据

```python
# verify_dataset.py
import os
from pathlib import Path

def verify_yolo_dataset(data_dir):
    """验证 YOLO 数据集格式"""
    
    required_dirs = ['images/train', 'images/val', 'images/test', 
                     'labels/train', 'labels/val', 'labels/test']
    
    for dir_path in required_dirs:
        full_path = Path(data_dir) / dir_path
        if not full_path.exists():
            print(f"❌ 缺少目录: {dir_path}")
            return False
        
        files = list(full_path.glob('*'))
        print(f"✅ {dir_path}: {len(files)} 个文件")
    
    # 检查 data.yaml
    yaml_path = Path(data_dir) / 'data.yaml'
    if not yaml_path.exists():
        print("❌ 缺少 data.yaml")
        return False
    
    print("✅ data.yaml 存在")
    print("\n✅ 数据集验证通过!")
    return True

# 使用
verify_yolo_dataset("./data/openimages")
```

---

## 4. 自定义玩具数据收集

### 4.1 数据收集清单

- [ ] 收集至少 500 张玩具图像
- [ ] 包含多个角度和光线条件
- [ ] 包含不同的玩具类型
- [ ] 包含背景变化
- [ ] 包含部分遮挡的情况

### 4.2 推荐的玩具类别

```
1. 皮卡丘 (Pikachu)
2. 哆啦A梦 (Doraemon)
3. 泰迪熊 (Teddy Bear)
4. 玩具车 (Toy Car)
5. 玩具娃娃 (Toy Doll)
6. 机器人 (Robot)
7. 飞机 (Airplane)
8. 船 (Ship)
9. 球 (Ball)
10. 其他玩具 (Other Toy)
```

### 4.3 标注工具

#### LabelImg (推荐)

```bash
# 安装
pip install labelImg

# 运行
labelImg

# 使用步骤
1. 打开图像目录
2. 选择 YOLO 格式
3. 标注物体
4. 保存标注
```

#### Roboflow

1. 访问 https://roboflow.com/
2. 创建项目
3. 上传图像
4. 在线标注
5. 导出为 YOLO 格式

---

## 5. 数据增强

### 5.1 推荐的增强策略

```python
# augmentation.py
import albumentations as A
import cv2

def get_augmentation():
    """获取数据增强管道"""
    return A.Compose([
        A.HorizontalFlip(p=0.5),
        A.VerticalFlip(p=0.1),
        A.Rotate(limit=30, p=0.5),
        A.RandomBrightnessContrast(p=0.2),
        A.GaussNoise(p=0.1),
        A.Blur(blur_limit=3, p=0.1),
        A.Resize(640, 640),
    ], bbox_params=A.BboxParams(format='pascal_voc'))

# 使用
transform = get_augmentation()
augmented = transform(image=image, bboxes=bboxes)
```

---

## 6. 训练前检查清单

- [ ] 数据目录结构正确
- [ ] data.yaml 文件存在
- [ ] 图像和标注文件数量匹配
- [ ] 标注格式正确 (YOLO 格式)
- [ ] 训练/验证/测试集分割合理
- [ ] 配置文件参数合理
- [ ] GPU 可用 (如果使用 CUDA)

---

## 7. 训练命令

### 使用 OpenImages

```bash
cd e:\toys-main
python -m toys.src.training.main --config config_openimages.json --mode train
```

### 使用自定义数据

```bash
cd e:\toys-main
python -m toys.src.training.main --config config_custom_toys.json --mode train
```

### 使用预训练模型

```bash
cd e:\toys-main
python -m toys.src.training.main --config config_pretrained.json --mode train
```

---

## 8. 监控训练

### 查看日志

```bash
# 实时查看日志
tail -f ./logs/toy_detection_*.log

# 查看最新日志
ls -lt ./logs/ | head -1
```

### 检查检查点

```bash
# 列出所有检查点
ls -la ./checkpoints/

# 查看最新检查点
ls -lt ./checkpoints/ | head -1
```

---

## 9. 评估模型

```bash
# 评估模型
python -m toys.src.training.main --config config_openimages.json --mode evaluate

# 导出模型
python -m toys.src.training.main --config config_openimages.json --mode export
```

---

## 10. 常见问题

### Q1: 需要多少数据？

A: 
- 最少: 100 张图像 (快速测试)
- 推荐: 500-1000 张图像
- 最佳: 5000+ 张图像

### Q2: 如何处理类别不平衡？

A:
- 收集更多少数类别数据
- 使用数据增强
- 调整损失函数权重

### Q3: 标注需要多精确？

A:
- 边界框应该紧贴物体
- 避免过度标注
- 保持一致性

### Q4: 如何加速训练？

A:
- 使用更小的模型 (model_size: "n")
- 增加 batch_size
- 减少 epochs
- 使用混合精度训练

---

## 11. 推荐流程

### 快速开始 (1天)
1. 下载 OpenImages 玩具数据
2. 转换为 YOLO 格式
3. 使用 config_openimages.json 训练
4. 评估结果

### 优化 (1周)
1. 收集自定义玩具数据
2. 标注数据
3. 使用 config_custom_toys.json 训练
4. 对比结果

### 生产 (2周+)
1. 混合 OpenImages 和自定义数据
2. 使用 config_pretrained.json 微调
3. 部署到应用

---

## 12. 文件清单

### 配置文件
- ✅ `config_openimages.json` - OpenImages 配置
- ✅ `config_custom_toys.json` - 自定义数据配置
- ✅ `config_pretrained.json` - 预训练配置

### 文档
- ✅ `docs/DATASET_SELECTION_GUIDE.md` - 数据集选择指南
- ✅ `TRAINING_QUICKSTART.md` - 训练快速开始
- ✅ `docs/MODEL_TRAINING_GUIDE.md` - 详细训练指南

---

**总结**: COCO 不适合玩具识别，推荐使用 OpenImages 或自定义数据。已为你生成了三个配置文件，可以直接使用！
"""
