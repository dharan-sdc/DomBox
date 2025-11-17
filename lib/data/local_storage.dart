import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'models/chat.dart';
import 'models/message.dart';

class LocalStorage {
  static Future<void> registerAdapters() async {
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(MessageAdapter());
    }
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(ChatAdapter());
    }
  }

  static Future<String> get _localPath async {
    final dir = await getApplicationDocumentsDirectory();
    return dir.path;
  }

  static Future<void> initHive() async {
    final path = await _localPath;
    Hive.init(path);
    await registerAdapters();

    // await Hive.deleteBoxFromDisk('chats');
  }
}
