# 移动端集成指南

## 概述

本文档提供iOS和Android移动端集成Toy AI后端服务的完整示例。

## API接口说明

### 基础配置

```
Base URL: https://your-domain.com
API Version: v1
Content-Type: application/json (除文件上传外)
```

## iOS集成示例（Swift）

### 1. 创建API客户端

```swift
import Foundation
import UIKit

class ToyAIClient {
    static let shared = ToyAIClient()
    private let baseURL = "https://your-domain.com/api/v1"
    private var sessionId: String?
    
    func createSession(roleName: String, personality: String, completion: @escaping (Result<String, Error>) -> Void) {
        let url = URL(string: "\(baseURL)/session/create")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "role_name": roleName,
            "personality": personality,
            "story_mode": false
        ]
        
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let sessionId = json["session_id"] as? String else {
                completion(.failure(NSError(domain: "ToyAI", code: -1)))
                return
            }
            
            self.sessionId = sessionId
            completion(.success(sessionId))
        }.resume()
    }
    
    func processChat(image: UIImage, text: String?, completion: @escaping (Result<ChatResponse, Error>) -> Void) {
        guard let sessionId = sessionId else {
            completion(.failure(NSError(domain: "ToyAI", code: -1)))
            return
        }
        
        let url = URL(string: "\(baseURL)/chat/process")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        
        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"session_id\"\r\n\r\n".data(using: .utf8)!)
        body.append("\(sessionId)\r\n".data(using: .utf8)!)
        
        if let imageData = image.jpegData(compressionQuality: 0.8) {
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"image\"; filename=\"image.jpg\"\r\n".data(using: .utf8)!)
            body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
            body.append(imageData)
            body.append("\r\n".data(using: .utf8)!)
        }
        
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = body
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            // 解析响应...
        }.resume()
    }
}

struct ChatResponse: Codable {
    let sessionId: String
    let visualDesc: String
    let responseText: String
    let audioUrl: String
}
```

## Android集成示例（Kotlin）

### 1. 添加依赖（build.gradle）

```gradle
dependencies {
    implementation 'com.squareup.retrofit2:retrofit:2.9.0'
    implementation 'com.squareup.retrofit2:converter-gson:2.9.0'
    implementation 'androidx.camera:camera-camera2:1.3.0'
    implementation 'androidx.camera:camera-lifecycle:1.3.0'
}
```

### 2. 创建API接口

```kotlin
interface ToyAIApi {
    @POST("session/create")
    fun createSession(@Body request: SessionCreateRequest): Call<SessionCreateResponse>
    
    @Multipart
    @POST("chat/process")
    fun processChat(
        @Part("session_id") sessionId: RequestBody,
        @Part image: MultipartBody.Part
    ): Call<ChatResponse>
}

data class SessionCreateRequest(
    val role_name: String,
    val personality: String
)

data class ChatResponse(
    val session_id: String,
    val response_text: String,
    val audio_url: String
)
```

## WebSocket实时通信

```javascript
const ws = new WebSocket('wss://your-domain.com/ws/chat/<session_id>');

ws.onopen = () => {
  ws.send(JSON.stringify({
    type: 'frame',
    image: base64Image,
    text: '你好'
  }));
};

ws.onmessage = (event) => {
  const data = JSON.parse(event.data);
  console.log('AI回复:', data.text);
};
```

## 最佳实践

1. **图像压缩**：上传前压缩到800x600，质量70-80%
2. **错误处理**：实现重试机制和友好的错误提示
3. **缓存策略**：缓存常用响应，减少网络请求
4. **音频预加载**：提前下载音频文件，减少播放延迟

详细代码示例请参考项目仓库中的 `examples/mobile/` 目录。
