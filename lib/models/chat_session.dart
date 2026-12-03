import 'package:flutter/material.dart';
import 'chat_message.dart';

class ChatSession {
  final String id;
  final String title;
  final DateTime timestamp;
  DateTime get updatedAt => timestamp;
  final List<ChatMessage> messages;

  ChatSession({
    required this.id,
    required this.title,
    required this.timestamp,
    required this.messages,
  });

  ChatSession copyWith({
    String? title,
    DateTime? timestamp,
    List<ChatMessage>? messages,
  }) {
    return ChatSession(
      id: this.id,
      title: title ?? this.title,
      timestamp: timestamp ?? this.timestamp,
      messages: messages ?? this.messages,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'timestamp': timestamp.toIso8601String(),
      'messages': messages.map((m) => {
        'id': m.id,
        'sender': m.sender,
        'senderName': m.senderName,
        'content': m.content,
        'timestamp': m.timestamp.toIso8601String(),
        'isUser': m.isUser,
        'status': m.status.index, // Store as enum index
        'modelColorValue': m.modelColor.value,
        'responseGroup': m.responseGroup,
      }).toList(),
    };
  }

  factory ChatSession.fromJson(Map<String, dynamic> json) {
    final rawMsgs = json['messages'] as List<dynamic>? ?? [];
    final List<ChatMessage> list = [];
    for (final item in rawMsgs) {
      list.add(ChatMessage(
        id: item['id'] as String,
        sender: item['sender'] as String,
        senderName: item['senderName'] as String,
        content: item['content'] as String,
        timestamp: DateTime.parse(item['timestamp'] as String),
        isUser: item['isUser'] as bool? ?? false,
        status: MessageStatus.values[(item['status'] as num?)?.toInt() ?? 2],
        modelColor: Color((item['modelColorValue'] as num?)?.toInt() ?? 0xFFFFFFFF),
        responseGroup: item['responseGroup'] as String? ?? '',
      ));
    }
    return ChatSession(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'New Chat',
      timestamp: DateTime.parse(json['timestamp'] as String),
      messages: list,
    );
  }
}
