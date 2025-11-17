import 'package:flutter/material.dart';
import 'package:notebox/data/local_storage.dart';
import 'package:notebox/providers/chat_provider.dart';
import 'package:notebox/ui/chat/chat_list_page.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive
  await LocalStorage.initHive();

  // Create provider and initialize Hive boxes
  final chatProvider = ChatProvider();
  await chatProvider.init(); //  crucial step

  runApp(
    MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => chatProvider)],
      child: const DomboxApp(),
    ),
  );
}

class DomboxApp extends StatelessWidget {
  const DomboxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DOMBOX',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigoAccent,
        scaffoldBackgroundColor: Colors.grey.shade100,
        appBarTheme: const AppBarTheme(
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),
      home: const ChatListPage(),
    );
  }
}
