import 'dart:convert';
import 'dart:io';
import 'package:notebox/data/models/chat.dart';
import 'package:notebox/data/models/message.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:permission_handler/permission_handler.dart';

class ChatProvider extends ChangeNotifier {
  final _uuid = const Uuid();
  late Box<Chat> _chatBox;

  // Categories
  List<String> categories = ['Primary'];

  List<Chat> get chats {
    final allChats = _chatBox.values.toList();
    allChats.sort((a, b) {
      if (a.pinned == b.pinned) {
        return b.updatedAt.compareTo(a.updatedAt);
      }
      return a.pinned ? -1 : 1;
    });
    return allChats;
  }

  late Box _settingsBox;

Future<void> init() async {
    // Register adapters *once* – safe to call multiple times
    if (!Hive.isAdapterRegistered(2)) Hive.registerAdapter(MessageAdapter());
    if (!Hive.isAdapterRegistered(3)) Hive.registerAdapter(ChatAdapter());

    _chatBox = await Hive.openBox<Chat>('chats');
    _settingsBox = await Hive.openBox('settings');

    final saved = _settingsBox.get('categories');
    categories = (saved is List) ? List<String>.from(saved) : ['Primary'];
    if (categories.isEmpty) {
      categories = ['Primary'];
      _settingsBox.put('categories', categories);
    }

    notifyListeners();
  }

  //   CREATE CHAT
  void createChat(String title, {String category = 'Primary'}) {
    final newChat = Chat(id: _uuid.v4(), title: title, category: category);
    _chatBox.put(newChat.id, newChat);
    notifyListeners();
  }



  List<Message> searchMessagesInChat(String chatId, String query) {
    final chat = chats.firstWhere((c) => c.id == chatId);
    return chat.messages
        .where((m) => m.content.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }

  //   DELETE CHAT
  void deleteChat(String chatId) {
    _chatBox.delete(chatId);
    notifyListeners();
  }

  //   UPDATE CHAT TITLE
  void updateChatTitle(String chatId, String newTitle) {
    final chat = _chatBox.get(chatId);
    if (chat == null) return;
    final updatedChat = chat.copyWith(title: newTitle);
    _chatBox.put(chatId, updatedChat);
    notifyListeners();
  }

  //   ADD MESSAGE
  void addMessage(
    String chatId,
    String content,
    bool isSentByUser, {
    String status = 'sending',
  }) {
    final chat = _chatBox.get(chatId);
    if (chat == null) return;

    final trimmed = content.trimLeft();
    final bool isChecked = trimmed.startsWith('☑');

    final newMessage = Message(
      id: _uuid.v4(),
      content: content,
      timestamp: DateTime.now(),
      isSentByUser: isSentByUser,
      status: status,
      isChecked: isChecked,
    );

    final updatedChat = chat.copyWith(
      messages: [...chat.messages, newMessage],
      updatedAt: DateTime.now(),
    );

    _chatBox.put(chatId, updatedChat);
    notifyListeners();

    // simulate send lifecycle (mock)
    if (isSentByUser) {
      Future.delayed(
        const Duration(milliseconds: 300),
        () => _updateMessageStatus(chatId, newMessage.id, 'sent'),
      );
      Future.delayed(
        const Duration(seconds: 1),
        () => _updateMessageStatus(chatId, newMessage.id, 'delivered'),
      );
      Future.delayed(
        const Duration(seconds: 2),
        () => _updateMessageStatus(chatId, newMessage.id, 'seen'),
      );
    }
  }

  //   UPDATE MESSAGE STATUS
  void _updateMessageStatus(String chatId, String messageId, String status) {
    final chat = _chatBox.get(chatId);
    if (chat == null) return;
    final updatedMessages = chat.messages.map((m) {
      if (m.id == messageId) return m.copyWith(status: status);
      return m;
    }).toList();
    final updatedChat = chat.copyWith(messages: updatedMessages);
    _chatBox.put(chatId, updatedChat);
    notifyListeners();
  }

  //   EDIT MESSAGE
  void editMessage(String chatId, String messageId, String newContent) {
    final chat = _chatBox.get(chatId);
    if (chat == null) return;
    final updatedMessages = chat.messages.map((m) {
      if (m.id == messageId) {
        return m.copyWith(content: newContent, edited: true);
      }
      return m;
    }).toList();
    _chatBox.put(
      chatId,
      chat.copyWith(messages: updatedMessages, updatedAt: DateTime.now()),
    );
    notifyListeners();
  }

  //   DELETE SINGLE MESSAGE
  void deleteMessage(String chatId, String messageId) {
    final chat = _chatBox.get(chatId);
    if (chat == null) return;
    final updatedChat = chat.copyWith(
      messages: chat.messages.where((m) => m.id != messageId).toList(),
      updatedAt: DateTime.now(),
    );
    _chatBox.put(chatId, updatedChat);
    notifyListeners();
  }

  //   TOGGLE STAR MESSAGE
  void toggleStarMessage(String chatId, String messageId) {
    final chat = _chatBox.get(chatId);
    if (chat == null) return;
    final updated = chat.messages.map((m) {
      if (m.id == messageId) return m.copyWith(starred: !m.starred);
      return m;
    }).toList();
    _chatBox.put(chatId, chat.copyWith(messages: updated));
    notifyListeners();
  }

  //   TOGGLE CHECKBOX (for task-like messages)
  void toggleCheckbox(String chatId, String messageId) {
    final chat = _chatBox.get(chatId);
    if (chat == null) return;
    final updatedMessages = chat.messages.map((m) {
      if (m.id == messageId) return m.copyWith(isChecked: !m.isChecked);
      return m;
    }).toList();
    _chatBox.put(chatId, chat.copyWith(messages: updatedMessages));
    notifyListeners();
  }

  //   BULK DELETE / STAR
  void deleteMessages(String chatId, Set<String> messageIds) {
    final chat = _chatBox.get(chatId);
    if (chat == null) return;
    final updatedChat = chat.copyWith(
      messages: chat.messages.where((m) => !messageIds.contains(m.id)).toList(),
      updatedAt: DateTime.now(),
    );
    _chatBox.put(chatId, updatedChat);
    notifyListeners();
  }

  void starMessages(String chatId, Set<String> messageIds) {
    final chat = _chatBox.get(chatId);
    if (chat == null) return;
    final updatedMessages = chat.messages.map((m) {
      if (messageIds.contains(m.id)) return m.copyWith(starred: true);
      return m;
    }).toList();
    _chatBox.put(chatId, chat.copyWith(messages: updatedMessages));
    notifyListeners();
  }

//   TOGGLE STAR FOR MULTIPLE MESSAGES (Star/Unstar bulk)
  void toggleStarForMultipleMessages(
    String chatId,
    Set<String> messageIds,
    bool star,
  ) {
    final chat = _chatBox.get(chatId);
    if (chat == null) return;

    final updatedMessages = chat.messages.map((m) {
      if (messageIds.contains(m.id)) {
        return m.copyWith(starred: star);
      }
      return m;
    }).toList();

    _chatBox.put(chatId, chat.copyWith(messages: updatedMessages));
    notifyListeners();
  }


  void pinMessagesTop(String chatId, Set<String> messageIds) {
    final chat = _chatBox.get(chatId);
    if (chat == null) return;
    final selected = chat.messages
        .where((m) => messageIds.contains(m.id))
        .toList();
    final others = chat.messages
        .where((m) => !messageIds.contains(m.id))
        .toList();
    _chatBox.put(chatId, chat.copyWith(messages: [...selected, ...others]));
    notifyListeners();
  }

  //   CATEGORY / PIN / LOCK
  void togglePin(String chatId) {
    final chat = _chatBox.get(chatId);
    if (chat == null) return;
    _chatBox.put(chatId, chat.copyWith(pinned: !chat.pinned));
    notifyListeners();
  }

  List<Message> getAllStarredMessages() {
    return _chatBox.values
        .expand((chat) => chat.messages.where((m) => m.starred))
        .toList();
  }

  void setLock(String chatId, String pattern) {
    final chat = _chatBox.get(chatId);
    if (chat == null) return;
    _chatBox.put(chatId, chat.copyWith(locked: true, lockPattern: pattern));
    notifyListeners();
  }

  bool unlockChat(String chatId, String attempt) {
    final chat = _chatBox.get(chatId);
    if (chat == null) return false;
    if (chat.lockPattern == attempt) {
      _chatBox.put(chatId, chat.copyWith(locked: false));
      notifyListeners();
      return true;
    }
    return false;
  }

  void removeLock(String chatId) {
    final chat = _chatBox.get(chatId);
    if (chat == null) return;
    _chatBox.put(chatId, chat.copyWith(locked: false, lockPattern: null));
    notifyListeners();
  }

  void assignCategory(String chatId, String category) {
    final chat = _chatBox.get(chatId);
    if (chat == null) return;
    _chatBox.put(chatId, chat.copyWith(category: category));
    notifyListeners();
  }

  void addCategory(String category) {
    if (category.isEmpty || categories.contains(category)) return;
    categories.add(category);
    _settingsBox.put('categories', categories);
    notifyListeners();
  }

  List<Chat> getPinnedChats() => chats.where((c) => c.pinned).toList();
  List<Chat> getChatsByCategory(String category) =>
      chats.where((c) => c.category == category).toList();
  Chat? getChatById(String id) => _chatBox.get(id);

  // ------------------------------------------------
  // Encryption Setup (you can replace with user password later)
  // ------------------------------------------------
  final _key = encrypt.Key.fromUtf8(
    '1234567890abcdef1234567890abcdef',
  ); // 32 chars
  final _iv = encrypt.IV.fromLength(16);

  encrypt.Encrypter get _encrypter => encrypt.Encrypter(encrypt.AES(_key));

  // ------------------------------------------------
  // BACKUP (encrypted .domboxdata file)
  // ------------------------------------------------
  Future<void> backupChats() async {
    try {
      final status = await Permission.storage.request();
      if (!status.isGranted) throw Exception("Storage permission not granted");

      Directory? downloadsDir;
      if (Platform.isAndroid) {
        downloadsDir = Directory(
          '/storage/emulated/0/Download/NoteBox_Backups',
        );
      } else {
        downloadsDir = await getApplicationDocumentsDirectory();
      }

      if (!downloadsDir.existsSync()) downloadsDir.createSync(recursive: true);

      // Convert all chats to JSON
      final chatsList = chats
          .map(
            (c) => {
              'id': c.id,
              'title': c.title,
              'category': c.category,
              'pinned': c.pinned,
              'locked': c.locked,
              'lockPattern': c.lockPattern,
              'updatedAt': c.updatedAt.toIso8601String(),
              'messages': c.messages.map((m) => m.toMap()).toList(),
            },
          )
          .toList();

      final jsonString = jsonEncode(chatsList);
      final encrypted = _encrypter.encrypt(jsonString, iv: _iv);

      final file = File(
        '${downloadsDir.path}/notebox_backup_${DateTime.now().millisecondsSinceEpoch}.dbx',
      );

      await file.writeAsString(encrypted.base64);

      debugPrint('  Encrypted backup saved: ${file.path}');
    } catch (e) {
      debugPrint(' Backup failed: $e');
    }
  }

  // ------------------------------------------------
  // RESTORE (decrypt .domboxdata file)
  // ------------------------------------------------
  Future<void> restoreChats() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any, // show all
    );

    if (result == null) return; // user canceled

    final path = result.files.single.path!;
    if (!path.endsWith('.dbx')) {
      debugPrint('Invalid file type selected');
      // Optionally show a snackbar/toast
      return;
    }

    try {
      final file = File(result.files.single.path!);
      final encryptedData = await file.readAsString();
      final decrypted = _encrypter.decrypt64(encryptedData, iv: _iv);
      final jsonData = jsonDecode(decrypted);

      await _chatBox.clear();

      for (var chatData in jsonData) {
        final chat = Chat(
          id: chatData['id'],
          title: chatData['title'],
          category: chatData['category'] ?? 'Primary',
          pinned: chatData['pinned'] ?? false,
          locked: chatData['locked'] ?? false,
          lockPattern: chatData['lockPattern'],
          updatedAt:
              DateTime.tryParse(chatData['updatedAt'] ?? '') ?? DateTime.now(),
          messages: (chatData['messages'] as List)
              .map((m) => Message.fromMap(m))
              .toList(),
        );

        await _chatBox.put(chat.id, chat); //   correct method
      }

      notifyListeners();
      debugPrint('Restore completed successfully');
    } catch (e) {
      debugPrint('Restore failed: $e');
    }
  }

}
