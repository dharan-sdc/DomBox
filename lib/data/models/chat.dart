import 'package:hive/hive.dart';
import 'message.dart';

part 'chat.g.dart'; // <-- run build_runner once

@HiveType(typeId: 3)
class Chat extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  String title;

  @HiveField(2)
  final List<Message> messages;

  @HiveField(3)
  String category;

  @HiveField(4)
  bool pinned;

  @HiveField(5)
  bool locked;

  @HiveField(6)
  String? lockPattern;

  @HiveField(7)
  final DateTime createdAt;

  @HiveField(8)
  DateTime updatedAt;

  Chat({
    required this.id,
    required this.title,
    List<Message>? messages,
    this.category = 'Primary',
    this.pinned = false,
    this.locked = false,
    this.lockPattern,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : messages = messages ?? [],
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  Chat copyWith({
    String? title,
    List<Message>? messages,
    String? category,
    bool? pinned,
    bool? locked,
    String? lockPattern,
    DateTime? updatedAt,
  }) {
    return Chat(
      id: id,
      title: title ?? this.title,
      messages: messages ?? this.messages,
      category: category ?? this.category,
      pinned: pinned ?? this.pinned,
      locked: locked ?? this.locked,
      lockPattern: lockPattern ?? this.lockPattern,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}
