"""
Flutter 异步故事生成服务
对接后端 Celery 异步 API

使用方式:
1. 调用 generateStory() 触发任务
2. 使用 pollTaskStatus() 轮询状态
3. 任务完成后获取结果
"""

import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class AsyncStoryService {
  final String baseUrl;
  
  AsyncStoryService({this.baseUrl = 'http://localhost:8000'});
  
  Future<StoryTaskResponse> generateStory({
    required int userId,
    required int toyId,
    required String toyName,
    String? basePrompt,
    String? sessionId,
    String? storySetting,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/story/generate'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'user_id': userId,
        'toy_id': toyId,
        'toy_name': toyName,
        'base_prompt': basePrompt ?? '',
        'session_id': sessionId,
        'story_setting': storySetting,
      }),
    );
    
    if (response.statusCode == 200) {
      return StoryTaskResponse.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to start story generation: ${response.body}');
    }
  }
  
  Future<TaskStatusResponse> getTaskStatus(String taskId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/v1/story/status/$taskId'),
    );
    
    if (response.statusCode == 200) {
      return TaskStatusResponse.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to get task status: ${response.body}');
    }
  }
  
  Future<Map<String, dynamic>> pollTaskStatus(
    String taskId, {
    Duration interval = const Duration(seconds: 2),
    Duration timeout = const Duration(minutes: 5),
    void Function(String status, String? progress)? onProgress,
  }) async {
    final startTime = DateTime.now();
    
    while (DateTime.now().difference(startTime) < timeout) {
      final status = await getTaskStatus(taskId);
      
      onProgress?.call(status.status, status.progress);
      
      if (status.status == 'SUCCESS') {
        return status.result ?? {};
      } else if (status.status == 'FAILED') {
        throw Exception('Task failed: ${status.error}');
      }
      
      await Future.delayed(interval);
    }
    
    throw Exception('Task polling timeout');
  }
  
  Future<void> cancelTask(String taskId) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/api/v1/story/task/$taskId'),
    );
    
    if (response.statusCode != 200) {
      throw Exception('Failed to cancel task: ${response.body}');
    }
  }
}

class StoryTaskResponse {
  final String message;
  final String taskId;
  
  StoryTaskResponse({required this.message, required this.taskId});
  
  factory StoryTaskResponse.fromJson(Map<String, dynamic> json) {
    return StoryTaskResponse(
      message: json['message'] ?? '',
      taskId: json['task_id'] ?? '',
    );
  }
}

class TaskStatusResponse {
  final String taskId;
  final String status;
  final String? message;
  final String? progress;
  final String? stage;
  final Map<String, dynamic>? result;
  final String? error;
  
  TaskStatusResponse({
    required this.taskId,
    required this.status,
    this.message,
    this.progress,
    this.stage,
    this.result,
    this.error,
  });
  
  factory TaskStatusResponse.fromJson(Map<String, dynamic> json) {
    return TaskStatusResponse(
      taskId: json['task_id'] ?? '',
      status: json['status'] ?? '',
      message: json['message'],
      progress: json['progress'],
      stage: json['stage'],
      result: json['result'] != null 
          ? Map<String, dynamic>.from(json['result']) 
          : null,
      error: json['error'],
    );
  }
}
