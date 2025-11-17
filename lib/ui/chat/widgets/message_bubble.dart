import 'package:notebox/data/models/message.dart';
import 'package:flutter/material.dart';


class MessageBubble extends StatelessWidget {
  final Message message;
  const MessageBubble({super.key, required this.message, required Color textColor, required Color backgroundColor});

  @override
  Widget build(BuildContext context) {
    final isUser = message.isSentByUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isUser ? Colors.green[200] : Colors.grey[300],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(message.content),
      ),
    );
  }
}
