# VLM模型微调指南

## 目标

使用玩具数据集对视觉语言模型进行微调，提升玩具角色识别和场景理解能力。

## 数据集准备

### 1. 数据收集

#### 数据来源
- 用户上传的玩具照片
- 公开玩具数据集（如Toys-200K）
- 网络爬取（注意版权）
- 自行拍摄

#### 数据要求
- **图像数量**：至少1000张（每个角色50-100张）
- **图像质量**：分辨率≥512x512，清晰无模糊
- **场景多样性**：不同光照、角度、背景
- **标注信息**：角色名、特征描述、情感状态

### 2. 数据标注

创建标注文件 `annotations.jsonl`：

```jsonl
{"image": "pikachu_001.jpg", "conversations": [{"from": "human", "value": "描述这个玩具的特征"}, {"from": "assistant", "value": "这是一只皮卡丘玩偶，黄色身体，红色脸颊，尖尖的耳朵，表情可爱"}]}
{"image": "pikachu_002.jpg", "conversations": [{"from": "human", "value": "这是什么角色？"}, {"from": "assistant", "value": "这是皮卡丘，宝可梦系列的经典角色，性格活泼开朗"}]}
{"image": "doraemon_001.jpg", "conversations": [{"from": "human", "value": "识别这个玩具"}, {"from": "assistant", "value": "这是哆啦A梦，蓝色机器猫，有一个四次元口袋，温柔耐心"}]}
```

### 3. 数据集结构

```
dataset/
├── images/
│   ├── pikachu_001.jpg
│   ├── pikachu_002.jpg
│   ├── doraemon_001.jpg
│   └── ...
├── annotations.jsonl
└── split.json  # 训练/验证/测试集划分
```

## 微调方案

### 方案一：Qwen-VL LoRA微调（推荐）

#### 优点
- 参数高效（只训练少量参数）
- 训练快速（单卡即可）
- 效果好

#### 步骤

1. **安装依赖**

```bash
pip install peft transformers datasets accelerate bitsandbytes
```

2. **准备训练脚本** `train_qwen_vl_lora.py`

```python
import torch
from transformers import AutoModelForCausalLM, AutoTokenizer, TrainingArguments
from peft import LoraConfig, get_peft_model, prepare_model_for_kbit_training
from datasets import load_dataset
from trl import SFTTrainer

# 加载模型
model_name = "Qwen/Qwen-VL-Chat"
model = AutoModelForCausalLM.from_pretrained(
    model_name,
    torch_dtype=torch.float16,
    device_map="auto",
    trust_remote_code=True,
    load_in_8bit=True,  # 8bit量化节省显存
)
tokenizer = AutoTokenizer.from_pretrained(model_name, trust_remote_code=True)

# 准备LoRA配置
lora_config = LoraConfig(
    r=64,  # LoRA秩
    lora_alpha=16,
    target_modules=["c_attn", "c_proj", "w1", "w2"],  # 目标层
    lora_dropout=0.05,
    bias="none",
    task_type="CAUSAL_LM",
)

# 应用LoRA
model = prepare_model_for_kbit_training(model)
model = get_peft_model(model, lora_config)
model.print_trainable_parameters()

# 加载数据集
dataset = load_dataset("json", data_files="dataset/annotations.jsonl")

# 训练参数
training_args = TrainingArguments(
    output_dir="./qwen-vl-toy-lora",
    num_train_epochs=3,
    per_device_train_batch_size=4,
    gradient_accumulation_steps=4,
    learning_rate=2e-4,
    logging_steps=10,
    save_steps=100,
    save_total_limit=3,
    fp16=True,
    report_to="tensorboard",
)

# 训练
trainer = SFTTrainer(
    model=model,
    args=training_args,
    train_dataset=dataset["train"],
    tokenizer=tokenizer,
    max_seq_length=2048,
)

trainer.train()

# 保存LoRA权重
model.save_pretrained("./qwen-vl-toy-lora/final")
```

3. **运行训练**

```bash
python train_qwen_vl_lora.py
```

4. **使用微调模型**

```python
from peft import PeftModel
from transformers import AutoModelForCausalLM, AutoTokenizer

# 加载基础模型
base_model = AutoModelForCausalLM.from_pretrained(
    "Qwen/Qwen-VL-Chat",
    torch_dtype=torch.float16,
    device_map="auto",
    trust_remote_code=True,
)

# 加载LoRA权重
model = PeftModel.from_pretrained(base_model, "./qwen-vl-toy-lora/final")
tokenizer = AutoTokenizer.from_pretrained("Qwen/Qwen-VL-Chat", trust_remote_code=True)

# 推理
response = model.chat(tokenizer, image="pikachu.jpg", query="这是什么角色？")
print(response)
```

### 方案二：MiniCPM-V微调

#### 优点
- 模型更轻量（2.4B参数）
- 推理速度快
- 适合边缘设备

#### 步骤

```bash
# 克隆官方仓库
git clone https://github.com/OpenBMB/MiniCPM-V.git
cd MiniCPM-V

# 准备数据（转换为官方格式）
python scripts/convert_dataset.py \
    --input ../dataset/annotations.jsonl \
    --output ./data/toy_dataset

# 微调
bash finetune/finetune_lora.sh \
    --model_name_or_path openbmb/MiniCPM-V-2_6 \
    --data_path ./data/toy_dataset \
    --output_dir ./output/minicpm-toy-lora \
    --num_train_epochs 3 \
    --per_device_train_batch_size 2 \
    --learning_rate 1e-4
```

## 评估与测试

### 1. 定量评估

```python
from sklearn.metrics import accuracy_score, f1_score
import json

def evaluate_model(model, test_dataset):
    predictions = []
    ground_truths = []
    
    for item in test_dataset:
        image = item["image"]
        gt_character = item["character_name"]
        
        # 推理
        result = model.recognize_character(image)
        pred_character = result["character_name"]
        
        predictions.append(pred_character)
        ground_truths.append(gt_character)
    
    # 计算指标
    accuracy = accuracy_score(ground_truths, predictions)
    f1 = f1_score(ground_truths, predictions, average="weighted")
    
    print(f"准确率: {accuracy:.2%}")
    print(f"F1分数: {f1:.2%}")
    
    return {"accuracy": accuracy, "f1": f1}
```

### 2. 定性评估

```python
# 可视化预测结果
import matplotlib.pyplot as plt

def visualize_predictions(model, test_images, num_samples=10):
    fig, axes = plt.subplots(2, 5, figsize=(20, 8))
    
    for i, (image_path, ax) in enumerate(zip(test_images[:num_samples], axes.flat)):
        image = cv2.imread(image_path)
        result = model.recognize_character(image)
        
        ax.imshow(cv2.cvtColor(image, cv2.COLOR_BGR2RGB))
        ax.set_title(f"{result['character_name']}\n置信度: {result['confidence']:.2f}")
        ax.axis("off")
    
    plt.tight_layout()
    plt.savefig("predictions.png")
```

## 数据增强

提升模型泛化能力：

```python
import albumentations as A
from albumentations.pytorch import ToTensorV2

transform = A.Compose([
    A.RandomRotate90(p=0.5),
    A.Flip(p=0.5),
    A.RandomBrightnessContrast(p=0.5),
    A.GaussNoise(p=0.3),
    A.MotionBlur(p=0.3),
    A.ColorJitter(p=0.5),
    A.Resize(512, 512),
    A.Normalize(),
    ToTensorV2(),
])

# 应用增强
augmented = transform(image=image)
augmented_image = augmented["image"]
```

## 持续优化

### 1. 主动学习

```python
# 选择模型不确定的样本进行标注
def select_uncertain_samples(model, unlabeled_images, threshold=0.7):
    uncertain_samples = []
    
    for image_path in unlabeled_images:
        image = cv2.imread(image_path)
        result = model.recognize_character(image)
        
        if result["confidence"] < threshold:
            uncertain_samples.append({
                "image": image_path,
                "prediction": result,
            })
    
    return uncertain_samples
```

### 2. 在线学习

```python
# 用户反馈驱动的模型更新
def update_model_with_feedback(model, feedback_data):
    """
    feedback_data: [
        {"image": "xxx.jpg", "correct_label": "皮卡丘", "user_feedback": "正确"},
        {"image": "yyy.jpg", "correct_label": "哆啦A梦", "user_feedback": "错误，应该是..."},
    ]
    """
    # 筛选有价值的反馈
    training_samples = [
        item for item in feedback_data 
        if item["user_feedback"] != "正确"
    ]
    
    # 增量训练
    if len(training_samples) >= 100:  # 累积足够样本后再训练
        fine_tune_model(model, training_samples)
```

## 部署优化

### 1. 模型量化

```python
# INT8量化
from transformers import AutoModelForCausalLM
import torch

model = AutoModelForCausalLM.from_pretrained(
    "qwen-vl-toy-lora/final",
    torch_dtype=torch.float16,
    device_map="auto",
    load_in_8bit=True,  # 8bit量化
)

# 保存量化模型
model.save_pretrained("qwen-vl-toy-int8")
```

### 2. ONNX导出

```bash
# 导出为ONNX格式（加速推理）
python -m transformers.onnx \
    --model=qwen-vl-toy-lora/final \
    --feature=vision2seq-lm \
    onnx/qwen-vl-toy/
```

### 3. TensorRT优化

```python
# 使用TensorRT加速（NVIDIA GPU）
import tensorrt as trt

# 构建TensorRT引擎
builder = trt.Builder(TRT_LOGGER)
network = builder.create_network()
# ... 构建网络 ...
engine = builder.build_cuda_engine(network)

# 保存引擎
with open("qwen-vl-toy.trt", "wb") as f:
    f.write(engine.serialize())
```

## 常见问题

### Q1: 显存不足怎么办？
- 使用8bit/4bit量化
- 减小batch_size
- 使用梯度累积
- 使用DeepSpeed ZeRO

### Q2: 训练过拟合？
- 增加数据增强
- 使用Dropout
- 减小LoRA秩（r）
- 早停（Early Stopping）

### Q3: 推理速度慢？
- 模型量化
- 使用ONNX/TensorRT
- 批量推理
- 使用更小的模型（MiniCPM-V）

## 参考资源

- [Qwen-VL官方文档](https://github.com/QwenLM/Qwen-VL)
- [MiniCPM-V官方文档](https://github.com/OpenBMB/MiniCPM-V)
- [PEFT库文档](https://github.com/huggingface/peft)
- [LoRA论文](https://arxiv.org/abs/2106.09685)
