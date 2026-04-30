# 部署指南

## 部署架构

```
┌─────────────┐
│  移动端App  │
└──────┬──────┘
       │ HTTPS/WSS
       ▼
┌─────────────────┐
│   Nginx/Caddy   │ (反向代理 + SSL)
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  FastAPI服务    │ (Uvicorn)
│  - API接口      │
│  - WebSocket    │
└────────┬────────┘
         │
    ┌────┴────┬────────┬────────┐
    ▼         ▼        ▼        ▼
┌────────┐ ┌────┐  ┌─────┐  ┌─────┐
│ YOLO   │ │LLM │  │ TTS │  │Redis│
│检测器  │ │API │  │引擎 │  │缓存 │
└────────┘ └────┘  └─────┘  └─────┘
```

## 部署方案

### 方案一：云服务器部署（推荐）

#### 1. 服务器要求

**最低配置**
- CPU: 4核
- 内存: 8GB
- 存储: 50GB SSD
- GPU: 可选（有GPU可使用本地VLM）

**推荐配置**
- CPU: 8核
- 内存: 16GB
- 存储: 100GB SSD
- GPU: NVIDIA T4 / V100（用于本地模型推理）

#### 2. 系统准备

```bash
# 更新系统
sudo apt update && sudo apt upgrade -y

# 安装Python 3.10
sudo apt install python3.10 python3.10-venv python3-pip -y

# 安装系统依赖
sudo apt install -y \
    libgl1-mesa-glx \
    libglib2.0-0 \
    libsm6 \
    libxext6 \
    libxrender-dev \
    libgomp1 \
    ffmpeg

# 安装CUDA（如果有GPU）
wget https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2204/x86_64/cuda-ubuntu2204.pin
sudo mv cuda-ubuntu2204.pin /etc/apt/preferences.d/cuda-repository-pin-600
sudo apt-key adv --fetch-keys https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2204/x86_64/3bf863cc.pub
sudo add-apt-repository "deb https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2204/x86_64/ /"
sudo apt update
sudo apt install cuda-toolkit-12-1 -y
```

#### 3. 部署应用

```bash
# 克隆项目
git clone <repository-url>
cd toys-main

# 创建虚拟环境
python3.10 -m venv venv
source venv/bin/activate

# 安装依赖
pip install -r requirements.txt

# 配置环境变量
cat > .env << EOF
DASHSCOPE_API_KEY=your_api_key_here
LLM_MODEL=qwen-plus
DETECTOR_DEVICE=cuda  # 或 cpu
TTS_VOICE=zh-CN-XiaoyiNeural
EOF

# 下载模型
python toys/scripts/download_models.py

# 测试运行
cd toys
python app.py
```

#### 4. 使用Systemd管理服务

创建服务文件 `/etc/systemd/system/toy-ai.service`：

```ini
[Unit]
Description=Toy AI FastAPI Service
After=network.target

[Service]
Type=simple
User=ubuntu
WorkingDirectory=/home/ubuntu/toys-main/toys
Environment="PATH=/home/ubuntu/toys-main/venv/bin"
EnvironmentFile=/home/ubuntu/toys-main/.env
ExecStart=/home/ubuntu/toys-main/venv/bin/uvicorn app:app --host 0.0.0.0 --port 8000 --workers 4
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
```

启动服务：

```bash
sudo systemctl daemon-reload
sudo systemctl enable toy-ai
sudo systemctl start toy-ai
sudo systemctl status toy-ai
```

#### 5. 配置Nginx反向代理

安装Nginx：

```bash
sudo apt install nginx -y
```

创建配置文件 `/etc/nginx/sites-available/toy-ai`：

```nginx
upstream toy_ai_backend {
    server 127.0.0.1:8000;
}

server {
    listen 80;
    server_name your-domain.com;

    # 重定向到HTTPS
    return 301 https://$server_name$request_uri;
}

server {
    listen 443 ssl http2;
    server_name your-domain.com;

    # SSL证书（使用Let's Encrypt）
    ssl_certificate /etc/letsencrypt/live/your-domain.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/your-domain.com/privkey.pem;

    # SSL配置
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    ssl_prefer_server_ciphers on;

    # 上传文件大小限制
    client_max_body_size 50M;

    # API接口
    location /api/ {
        proxy_pass http://toy_ai_backend;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    # WebSocket
    location /ws/ {
        proxy_pass http://toy_ai_backend;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_read_timeout 86400;
    }

    # 静态文件（如果有）
    location /static/ {
        alias /home/ubuntu/toys-main/toys/static/;
    }

    # 健康检查
    location /health {
        proxy_pass http://toy_ai_backend;
    }
}
```

启用配置：

```bash
sudo ln -s /etc/nginx/sites-available/toy-ai /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl restart nginx
```

#### 6. 配置SSL证书（Let's Encrypt）

```bash
sudo apt install certbot python3-certbot-nginx -y
sudo certbot --nginx -d your-domain.com
sudo systemctl reload nginx
```

### 方案二：Docker部署

#### 1. 创建Dockerfile

```dockerfile
FROM python:3.10-slim

# 安装系统依赖
RUN apt-get update && apt-get install -y \
    libgl1-mesa-glx \
    libglib2.0-0 \
    libsm6 \
    libxext6 \
    libxrender-dev \
    libgomp1 \
    ffmpeg \
    && rm -rf /var/lib/apt/lists/*

# 设置工作目录
WORKDIR /app

# 复制依赖文件
COPY requirements.txt .

# 安装Python依赖
RUN pip install --no-cache-dir -r requirements.txt

# 复制项目文件
COPY toys/ ./toys/

# 下载模型
RUN python toys/scripts/download_models.py

# 暴露端口
EXPOSE 8000

# 启动命令
CMD ["uvicorn", "toys.app:app", "--host", "0.0.0.0", "--port", "8000"]
```

#### 2. 创建docker-compose.yml

```yaml
version: '3.8'

services:
  toy-ai:
    build: .
    container_name: toy-ai-service
    ports:
      - "8000:8000"
    environment:
      - DASHSCOPE_API_KEY=${DASHSCOPE_API_KEY}
      - LLM_MODEL=qwen-plus
      - DETECTOR_DEVICE=cpu
    volumes:
      - ./toys/outputs:/app/toys/outputs
      - ./toys/data:/app/toys/data
    restart: unless-stopped
    deploy:
      resources:
        limits:
          cpus: '4'
          memory: 8G

  nginx:
    image: nginx:alpine
    container_name: toy-ai-nginx
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./nginx.conf:/etc/nginx/nginx.conf:ro
      - ./ssl:/etc/nginx/ssl:ro
    depends_on:
      - toy-ai
    restart: unless-stopped

  redis:
    image: redis:alpine
    container_name: toy-ai-redis
    ports:
      - "6379:6379"
    restart: unless-stopped
```

#### 3. 构建和运行

```bash
# 构建镜像
docker-compose build

# 启动服务
docker-compose up -d

# 查看日志
docker-compose logs -f toy-ai

# 停止服务
docker-compose down
```

### 方案三：Kubernetes部署（大规模）

#### 1. 创建Deployment

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: toy-ai-deployment
spec:
  replicas: 3
  selector:
    matchLabels:
      app: toy-ai
  template:
    metadata:
      labels:
        app: toy-ai
    spec:
      containers:
      - name: toy-ai
        image: your-registry/toy-ai:latest
        ports:
        - containerPort: 8000
        env:
        - name: DASHSCOPE_API_KEY
          valueFrom:
            secretKeyRef:
              name: toy-ai-secrets
              key: api-key
        resources:
          requests:
            memory: "4Gi"
            cpu: "2"
          limits:
            memory: "8Gi"
            cpu: "4"
        livenessProbe:
          httpGet:
            path: /health
            port: 8000
          initialDelaySeconds: 30
          periodSeconds: 10
        readinessProbe:
          httpGet:
            path: /health
            port: 8000
          initialDelaySeconds: 10
          periodSeconds: 5
```

#### 2. 创建Service

```yaml
apiVersion: v1
kind: Service
metadata:
  name: toy-ai-service
spec:
  selector:
    app: toy-ai
  ports:
  - protocol: TCP
    port: 80
    targetPort: 8000
  type: LoadBalancer
```

## 性能优化

### 1. 启用Redis缓存

```python
# 在app.py中添加Redis缓存
import redis
from functools import lru_cache

redis_client = redis.Redis(host='localhost', port=6379, db=0)

@lru_cache(maxsize=1000)
def get_cached_response(session_id: str, image_hash: str):
    cache_key = f"response:{session_id}:{image_hash}"
    cached = redis_client.get(cache_key)
    if cached:
        return json.loads(cached)
    return None

def cache_response(session_id: str, image_hash: str, response: dict):
    cache_key = f"response:{session_id}:{image_hash}"
    redis_client.setex(cache_key, 3600, json.dumps(response))  # 1小时过期
```

### 2. 使用Gunicorn多进程

```bash
pip install gunicorn

gunicorn toys.app:app \
    --workers 4 \
    --worker-class uvicorn.workers.UvicornWorker \
    --bind 0.0.0.0:8000 \
    --timeout 120 \
    --access-logfile - \
    --error-logfile -
```

### 3. 启用CDN加速音频文件

```python
# 使用阿里云OSS或AWS S3存储音频
import oss2

def upload_to_oss(audio_path: str) -> str:
    auth = oss2.Auth('access_key', 'secret_key')
    bucket = oss2.Bucket(auth, 'endpoint', 'bucket_name')
    
    filename = os.path.basename(audio_path)
    bucket.put_object_from_file(f"audio/{filename}", audio_path)
    
    return f"https://cdn.your-domain.com/audio/{filename}"
```

## 监控与日志

### 1. 配置日志

```python
import logging
from logging.handlers import RotatingFileHandler

# 配置日志
handler = RotatingFileHandler(
    'logs/toy-ai.log',
    maxBytes=10*1024*1024,  # 10MB
    backupCount=5
)
handler.setFormatter(logging.Formatter(
    '%(asctime)s - %(name)s - %(levelname)s - %(message)s'
))

logger = logging.getLogger('toy-ai')
logger.addHandler(handler)
logger.setLevel(logging.INFO)
```

### 2. 使用Prometheus监控

```python
from prometheus_client import Counter, Histogram, generate_latest

# 定义指标
request_count = Counter('toy_ai_requests_total', 'Total requests')
request_duration = Histogram('toy_ai_request_duration_seconds', 'Request duration')

@app.get("/metrics")
async def metrics():
    return Response(generate_latest(), media_type="text/plain")
```

### 3. 配置Grafana仪表板

```bash
# 安装Prometheus和Grafana
docker run -d -p 9090:9090 prom/prometheus
docker run -d -p 3000:3000 grafana/grafana
```

## 安全加固

### 1. API密钥认证

```python
from fastapi import Security, HTTPException
from fastapi.security import APIKeyHeader

API_KEY_HEADER = APIKeyHeader(name="X-API-Key")

def verify_api_key(api_key: str = Security(API_KEY_HEADER)):
    if api_key != os.getenv("API_SECRET_KEY"):
        raise HTTPException(status_code=403, detail="Invalid API Key")
    return api_key

@app.post("/api/v1/chat/process")
async def process_chat(api_key: str = Security(verify_api_key)):
    # ...
```

### 2. 限流

```python
from slowapi import Limiter, _rate_limit_exceeded_handler
from slowapi.util import get_remote_address

limiter = Limiter(key_func=get_remote_address)
app.state.limiter = limiter
app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)

@app.post("/api/v1/chat/process")
@limiter.limit("10/minute")
async def process_chat(request: Request):
    # ...
```

## 故障排查

### 常见问题

1. **服务无法启动**
   - 检查端口占用：`sudo lsof -i :8000`
   - 查看日志：`journalctl -u toy-ai -f`

2. **API响应慢**
   - 检查LLM API延迟
   - 启用Redis缓存
   - 增加worker数量

3. **内存溢出**
   - 减小batch_size
   - 使用模型量化
   - 增加服务器内存

## 备份与恢复

```bash
# 备份数据
tar -czf backup-$(date +%Y%m%d).tar.gz \
    toys/data/ \
    toys/outputs/ \
    .env

# 恢复数据
tar -xzf backup-20240314.tar.gz
```

## 参考资源

- [FastAPI部署文档](https://fastapi.tiangolo.com/deployment/)
- [Nginx配置指南](https://nginx.org/en/docs/)
- [Docker最佳实践](https://docs.docker.com/develop/dev-best-practices/)
