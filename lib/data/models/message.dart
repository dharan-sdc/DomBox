import 'package:hive/hive.dart';

part 'message.g.dart';

@HiveType(typeId: 2)
class Message extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String content;

  @HiveField(2)
  final DateTime timestamp;

  @HiveField(3)
  final bool isSentByUser;

  @HiveField(4)
  bool starred;

  @HiveField(5)
  bool edited;

  @HiveField(6)
  String status;

  @HiveField(7)
  bool isChecked;

  Message({
    required this.id,
    required this.content,
    required this.timestamp,
    required this.isSentByUser,
    this.starred = false,
    this.edited = false,
    this.status = 'saved',
    this.isChecked = false,
  });

  Message copyWith({
    String? content,
    DateTime? timestamp,
    bool? starred,
    bool? edited,
    String? status,
    bool? isChecked,
  }) {
    return Message(
      id: id,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      isSentByUser: isSentByUser,
      starred: starred ?? this.starred,
      edited: edited ?? this.edited,
      status: status ?? this.status,
      isChecked: isChecked ?? this.isChecked,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'content': content,
    'timestamp': timestamp.toIso8601String(),
    'isSentByUser': isSentByUser,
    'starred': starred,
    'edited': edited,
    'status': status,
    'isChecked': isChecked,
  };

  factory Message.fromMap(Map<String, dynamic> map) => Message(
    id: map['id'] as String,
    content: map['content'] as String,
    timestamp: DateTime.parse(map['timestamp'] as String),
    isSentByUser: map['isSentByUser'] as bool? ?? true,
    starred: map['starred'] as bool? ?? false,
    edited: map['edited'] as bool? ?? false,
    status: map['status'] as String? ?? 'sent',
    isChecked: map['isChecked'] as bool? ?? false,
  );
}
