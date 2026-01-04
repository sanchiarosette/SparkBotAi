import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ChatMessage extends StatelessWidget {
  const ChatMessage(
      {super.key,
      required this.text,
      required this.sender,
      this.isImage = false,
      required this.time});

  final String text;
  final String sender;
  final bool isImage;
  final DateTime time;

  Map<String, dynamic> toJson() {
    return {
      'text': text,
      'sender': sender,
      'isImage': isImage,
      'time': time.toIso8601String(),
    };
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      text: json['text'],
      sender: json['sender'],
      isImage: json['isImage'] ?? false,
      time: DateTime.parse(json['time']),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isUser = sender == "user";
    final alignment = isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final bubbleColor = isUser ? Colors.grey : Theme.of(context).colorScheme.secondaryContainer;
    final textColor = isUser ? Colors.white : Theme.of(context).colorScheme.onSurface;
    final timeString = DateFormat('HH:mm').format(time);

    return Column(
      crossAxisAlignment: alignment,
      children: [
        Container(
          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: isUser ? const Radius.circular(16) : const Radius.circular(4),
              bottomRight: isUser ? const Radius.circular(4) : const Radius.circular(16),
            ),
          ),
          child: isImage
              ? Image.file(
                  File(text),
                  height: 200,
                  width: 200,
                  fit: BoxFit.cover,
                )
              : Text(
                  text.trim(),
                  style: TextStyle(color: textColor, fontSize: 16),
                ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            timeString,
            style: TextStyle(color: Colors.grey[600], fontSize: 12),
          ),
        ),
      ],
    );
  }
}
