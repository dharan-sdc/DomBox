import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import '../../providers/chat_provider.dart';
import '../../data/models/chat.dart';
import 'chat_page.dart';
import 'package:intl/intl.dart';

class ChatListPage extends StatefulWidget {
  const ChatListPage({super.key});

  @override
  State<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends State<ChatListPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _selectedCategory;
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      setState(() {
        if (_tabController.index != 1) _selectedCategory = null;
        _searchQuery = ''; // clear search when switching tabs
        _searchCtrl.clear();
      });
    });

    // Load chats AFTER first frame
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final chatProvider = context.read<ChatProvider>();
      try {
        await chatProvider.init();
        debugPrint(" ChatProvider initialized successfully.");
      } catch (e) {
        debugPrint("ChatProvider init failed: $e");
        // optional: auto-fix if corrupted
        await Hive.deleteBoxFromDisk('chats');
        await chatProvider.init();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ChatProvider>(context);
    final tabs = ['All', 'Categories', 'Pinned'];
    final chatProvider = Provider.of<ChatProvider>(context);

    List<Chat> chatsToShow;
    if (_tabController.index == 0) {
      chatsToShow = provider.chats;
    } else if (_tabController.index == 2) {
      chatsToShow = provider.getPinnedChats();
    } else {
      final cats = provider.categories;
      _selectedCategory ??= cats.isNotEmpty ? cats.first : null;
      chatsToShow = _selectedCategory != null
          ? provider.getChatsByCategory(_selectedCategory!)
          : [];
    }

    List<Map<String, dynamic>> searchResults = [];

    if (_searchQuery.isNotEmpty) {
      for (var chat in chatsToShow) {
        // match in chat title
        if (chat.title.toLowerCase().contains(_searchQuery)) {
          searchResults.add({'chat': chat, 'snippet': null});
        } else {
          // match in any message content
          for (var msg in chat.messages) {
            if (msg.content.toLowerCase().contains(_searchQuery)) {
              searchResults.add({'chat': chat, 'snippet': msg.content});
              break; // stop after first matching message
            }
          }
        }
      }
      chatsToShow = searchResults.map((e) => e['chat'] as Chat).toList();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "DomBox Notes",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 3,
        backgroundColor: Colors.indigo.shade700,
        actions: [
          IconButton(
            icon: const Icon(Icons.backup, color: Colors.white),
            tooltip: "Backup Notes",
            onPressed: () async {
              await chatProvider.backupChats();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Backup saved successfully!")),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.restore, color: Colors.white),
            tooltip: "Restore Notes",
            onPressed: () async {
              await chatProvider.restoreChats();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Chats restored successfully!")),
              );
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: tabs.map((t) => Tab(text: t)).toList(),
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          indicatorWeight: 3.0,
        ),
      ),

      body: Column(
        children: [
          if (_tabController.index == 1) _buildCategorySelector(provider),

          //  Search Bar (All and Pinned tabs only)
          if (_tabController.index != 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade100, // light grey background
                  borderRadius: BorderRadius.circular(
                    14,
                  ), // smoother rounded edges
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.2), // subtle shadow
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) =>
                      setState(() => _searchQuery = v.toLowerCase()),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search, color: Colors.grey),
                    hintText: 'Search notes or messages...',
                    border: InputBorder.none, // remove default border
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 12,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.grey),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                  ),
                ),
              ),
            ),

          Expanded(
            child: chatsToShow.isEmpty
                ? const Center(
                    child: Text(
                      "No notes yet. Tap + to add one!",
                      style: TextStyle(color: Colors.grey, fontSize: 16),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: chatsToShow.length,
                    separatorBuilder: (_, __) => const Divider(height: 0),
                    itemBuilder: (context, index) {
                      final chat = chatsToShow[index];
                      final lastMsg = chat.messages.isNotEmpty
                          ? chat.messages.last
                          : null;
                      final time = lastMsg != null
                          ? DateFormat('hh:mm a').format(lastMsg.timestamp)
                          : DateFormat('dd MMM').format(chat.updatedAt);

                      //  Find matching message snippet (if searching)
                      final snippet = _searchQuery.isNotEmpty
                          ? (searchResults.isNotEmpty
                                ? searchResults.firstWhere(
                                        (r) => r['chat'] == chat,
                                        orElse: () => {'snippet': null},
                                      )['snippet']
                                      as String?
                                : null)
                          : null;

                      return Dismissible(
                        key: Key(chat.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          color: Colors.redAccent,
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        confirmDismiss: (_) async {
                          final res = await showDialog<bool>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('Delete note?'),
                              content: Text(
                                'Delete "${chat.title}" permanently?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Delete'),
                                ),
                              ],
                            ),
                          );
                          if (res == true) provider.deleteChat(chat.id);
                          return res ?? false;
                        },
                        child: ListTile(
                          onTap: () async {
                            if (chat.locked) {
                              final ok = await _unlockDialog(context, chat);
                              if (!ok) return;
                            }
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChatPage(chatId: chat.id),
                              ),
                            );
                          },
                          onLongPress: () => _showChatActions(context, chat),
                          leading: CircleAvatar(
                            radius: 25,
                            backgroundColor: Colors.indigo.shade700,
                            child: Text(
                              chat.title.isNotEmpty
                                  ? chat.title[0].toUpperCase()
                                  : "?",
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  chat.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              if (chat.pinned)
                                const Icon(Icons.push_pin, size: 16),
                              if (chat.locked) const Icon(Icons.lock, size: 16),
                            ],
                          ),

                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                snippet ??
                                    (lastMsg != null
                                        ? lastMsg.content
                                        : 'No messages yet'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: snippet != null
                                      ? Colors.indigo.shade700
                                      : Colors.grey,
                                  fontStyle: snippet != null
                                      ? FontStyle.italic
                                      : FontStyle.normal,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade200,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      chat.category,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    DateFormat(
                                      'MMM d, hh:mm a',
                                    ).format(chat.updatedAt),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: Text(
                            time,
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.green.shade600,
        foregroundColor: Colors.white,
        elevation: 6,
        child: const Icon(Icons.add_comment, size: 28),
        onPressed: () => _createChatDialog(context),
      ),
    );
  }

  Widget _buildCategorySelector(ChatProvider provider) {
    final cats = provider.categories;
    return Column(
      children: [
        SizedBox(
          height: 64,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            itemCount: cats.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final c = cats[index];
              final selected = c == _selectedCategory;
              return GestureDetector(
                onTap: () => setState(() => _selectedCategory = c),
                child: Chip(
                  label: Text(c),
                  backgroundColor: selected ? Colors.indigo.shade100 : null,
                ),
              );
            },
          ),
        ),
        TextButton.icon(
          onPressed: () => _createCategoryDialog(context),
          icon: const Icon(Icons.add),
          label: const Text("Add Category"),
        ),
      ],
    );
  }

  void _createCategoryDialog(BuildContext context) {
    final provider = Provider.of<ChatProvider>(context, listen: false);
    final ctrl = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("New Category"),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: "Category name"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              final name = ctrl.text.trim();
              if (name.isNotEmpty) provider.addCategory(name);
              Navigator.pop(context);
            },
            child: const Text("Add"),
          ),
        ],
      ),
    );
  }

  void _createChatDialog(BuildContext context) {
    final provider = Provider.of<ChatProvider>(context, listen: false);
    final titleCtrl = TextEditingController();
    String category = provider.categories.isNotEmpty
        ? provider.categories.first
        : "Default";

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text("New Note"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: "Title"),
              ),
              const SizedBox(height: 12),
              DropdownButton<String>(
                value: category,
                isExpanded: true,
                items: provider.categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) =>
                    setStateDialog(() => category = v ?? category),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                final title = titleCtrl.text.trim();
                if (title.isNotEmpty) {
                  provider.createChat(title, category: category);
                  Navigator.pop(context);
                }
              },
              child: const Text("Create"),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _unlockDialog(BuildContext context, Chat chat) async {
    final provider = Provider.of<ChatProvider>(context, listen: false);
    final ctrl = TextEditingController();
    final res = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text("Unlock Note"),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          decoration: const InputDecoration(labelText: "Enter pattern"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              final ok = provider.unlockChat(chat.id, ctrl.text.trim());
              if (ok) Navigator.pop(context, true);
            },
            child: const Text("Unlock"),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  void _showChatActions(BuildContext context, Chat chat) {
    final provider = Provider.of<ChatProvider>(context, listen: false);
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text("Edit title"),
              onTap: () {
                Navigator.pop(context);
                _editTitleDialog(context, chat);
              },
            ),
            ListTile(
              leading: Icon(
                chat.pinned ? Icons.push_pin : Icons.push_pin_outlined,
              ),
              title: Text(chat.pinned ? "Unpin" : "Pin"),
              onTap: () {
                provider.togglePin(chat.id);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: Icon(chat.locked ? Icons.lock_open : Icons.lock),
              title: Text(chat.locked ? "Unlock" : "Lock"),
              onTap: () {
                Navigator.pop(context);
                if (chat.locked)
                  provider.removeLock(chat.id);
                else
                  _setLockDialog(context, chat);
              },
            ),
            ListTile(
              leading: const Icon(Icons.category_outlined),
              title: const Text("Change Category"),
              onTap: () {
                Navigator.pop(context);
                _changeCategoryDialog(context, chat);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text("Delete"),
              onTap: () {
                provider.deleteChat(chat.id);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _editTitleDialog(BuildContext context, Chat chat) {
    final provider = Provider.of<ChatProvider>(context, listen: false);
    final ctrl = TextEditingController(text: chat.title);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Edit Title"),
        content: TextField(controller: ctrl),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              provider.updateChatTitle(chat.id, ctrl.text.trim());
              Navigator.pop(context);
            },
            child: const Text("Update"),
          ),
        ],
      ),
    );
  }

  void _setLockDialog(BuildContext context, Chat chat) {
    final provider = Provider.of<ChatProvider>(context, listen: false);
    final ctrl = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Set Lock Pattern"),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          decoration: const InputDecoration(labelText: "Pattern"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              provider.setLock(chat.id, ctrl.text.trim());
              Navigator.pop(context);
            },
            child: const Text("Lock"),
          ),
        ],
      ),
    );
  }

  void _changeCategoryDialog(BuildContext context, Chat chat) {
    final provider = Provider.of<ChatProvider>(context, listen: false);
    String selected = chat.category;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text("Select Category"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: provider.categories
                .map(
                  (c) => RadioListTile<String>(
                    value: c,
                    groupValue: selected,
                    title: Text(c),
                    onChanged: (v) =>
                        setStateDialog(() => selected = v ?? selected),
                  ),
                )
                .toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                provider.assignCategory(chat.id, selected);
                Navigator.pop(context);
              },
              child: const Text("Update"),
            ),
          ],
        ),
      ),
    );
  }
}
