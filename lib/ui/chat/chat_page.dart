// lib/screens/chat/chat_page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/chat_provider.dart';
import '../../data/models/message.dart';
import 'widgets/date_divider.dart';

class ChatPage extends StatefulWidget {
  final String chatId;
  const ChatPage({super.key, required this.chatId});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final FocusNode _focusNode = FocusNode();

  bool _selectionMode = false;
  final Set<String> _selectedIds = {};
  bool _isEditing = false;
  Message? _editingMessage;

  //  Add these two helper getters here
  bool get _allSelectedStarred {
    final chat = Provider.of<ChatProvider>(
      context,
      listen: false,
    ).getChatById(widget.chatId);
    if (chat == null) return false;
    return chat.messages
        .where((m) => _selectedIds.contains(m.id))
        .every((m) => m.starred);
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ChatProvider>(context);
    final chat = provider.getChatById(widget.chatId);
    if (chat == null)
      return const Scaffold(body: Center(child: Text('Chat not found')));
    final messages = chat.messages.reversed.toList();

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.indigo.shade700,
        elevation: 3,
        centerTitle: true,
        title: _selectionMode
            ? Text(
                "${_selectedIds.length} selected",
                style: const TextStyle(color: Colors.white),
              )
            : Text(
                chat.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_selectionMode) ...[
            IconButton(
              icon: Icon(
                _allSelectedStarred
                    ? Icons
                          .star_border // show unstar icon if all selected are starred
                    : Icons.star, // show star icon otherwise
                color: Colors.white,
              ),
              onPressed: () {
                final shouldStar = !_allSelectedStarred;
                provider.toggleStarForMultipleMessages(
                  widget.chatId,
                  _selectedIds,
                  shouldStar,
                );
                _clearSelection();
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.white),
              onPressed: () {
                provider.deleteMessages(widget.chatId, _selectedIds);
                _clearSelection();
              },
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: _clearSelection,
            ),
          ] else ...[
            IconButton(
              icon: const Icon(Icons.search, color: Colors.white),
              onPressed: () => _showSearch(context, provider),
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              reverse: true,
              padding: const EdgeInsets.all(8),
              itemCount: messages.length,
              itemBuilder: (context, i) {
                final msg = messages[i];
                final prev = i < messages.length - 1 ? messages[i + 1] : null;
                final showDate =
                    prev == null || msg.timestamp.day != prev.timestamp.day;

                return Column(
                  children: [
                    if (showDate) DateDivider(date: msg.timestamp),
                    _MessageBubble(
                      key: ValueKey(msg.id),
                      message: msg,
                      selected: _selectedIds.contains(msg.id),
                      selectionMode: _selectionMode,
                      onLongPress: () => _toggleSelect(msg),
                      onTap: () => _onTapMessage(msg, provider),
                      onEdit: () => _startEdit(msg),
                      onToggleCheckbox: () => _toggleCheckbox(msg, provider),
                    ),
                  ],
                );
              },
            ),
          ),
          _buildInputArea(provider),
        ],
      ),
    );
  }

  Widget _buildInputArea(ChatProvider provider) {
    final FocusNode rawKeyboardFocus = FocusNode();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black12.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: RawKeyboardListener(
        focusNode: rawKeyboardFocus,
        onKey: (event) {
          if (event is RawKeyDownEvent) {
            if (event.logicalKey == LogicalKeyboardKey.enter &&
                event.isShiftPressed) {
              final cursorPos = _controller.selection.baseOffset;
              final safePos = cursorPos < 0
                  ? _controller.text.length
                  : cursorPos;
              final newText = _controller.text.replaceRange(
                safePos,
                safePos,
                '\n',
              );
              _controller.text = newText;
              _controller.selection = TextSelection.collapsed(
                offset: safePos + 1,
              );
            }
          }
        },

        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                minLines: 1,
                maxLines: 8,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  hintText: _isEditing
                      ? "Editing message..."
                      : "Type a message...",
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              backgroundColor: Colors.indigo.shade700,
              child: IconButton(
                icon: const Icon(Icons.upload_rounded, color: Colors.white),

                onPressed: () {
                  final text = _controller.text.trim();
                  if (text.isEmpty) return;

                  if (_isEditing && _editingMessage != null) {
                    provider.editMessage(
                      widget.chatId,
                      _editingMessage!.id,
                      text,
                    );
                    setState(() {
                      _isEditing = false;
                      _editingMessage = null;
                    });
                  } else {
                    provider.addMessage(widget.chatId, text, true);
                  }

                  _controller.clear();

                  Future.delayed(const Duration(milliseconds: 100), () {
                    if (_scrollCtrl.hasClients) {
                      _scrollCtrl.animateTo(
                        0.0,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                      );
                    }
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _toggleSelect(Message msg) {
    setState(() {
      if (_selectedIds.contains(msg.id)) {
        _selectedIds.remove(msg.id);
        if (_selectedIds.isEmpty) _selectionMode = false;
      } else {
        _selectedIds.add(msg.id);
        _selectionMode = true;
      }
    });
  }

  void _onTapMessage(Message msg, ChatProvider provider) {
    if (_selectionMode) {
      _toggleSelect(msg);
      return;
    }

    final trimmed = msg.content.trimLeft();
    if (trimmed.startsWith('☐') || trimmed.startsWith('☑')) {
      provider.toggleCheckbox(widget.chatId, msg.id);
      return;
    }
  }

  void _toggleCheckbox(Message msg, ChatProvider provider) {
    provider.toggleCheckbox(widget.chatId, msg.id);
  }

  void _clearSelection() {
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
  }

  void _startEdit(Message msg) {
    setState(() {
      _isEditing = true;
      _editingMessage = msg;
      _controller.text = msg.content;
      _focusNode.requestFocus();
    });
  }

  void _showSearch(BuildContext context, ChatProvider provider) {
    showSearch(
      context: context,
      delegate: ChatSearchDelegate(provider, widget.chatId),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }
}

class _MessageBubble extends StatelessWidget {
  final Message message;
  final bool selected;
  final bool selectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onEdit;
  final VoidCallback onToggleCheckbox;

  const _MessageBubble({
    super.key,
    required this.message,
    required this.selected,
    required this.selectionMode,
    required this.onTap,
    required this.onLongPress,
    required this.onEdit,
    required this.onToggleCheckbox,
  });

  @override
  Widget build(BuildContext context) {
    final bool isTask =
        message.content.trimLeft().startsWith('☐') ||
        message.content.trimLeft().startsWith('☑');

    Widget contentWidget;
    if (isTask) {
      contentWidget = InkWell(
        onTap: onToggleCheckbox,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Checkbox(
              value: message.isChecked,
              onChanged: (_) => onToggleCheckbox(),
            ),
            Flexible(
              child: Text(
                message.content.replaceFirst(RegExp(r'^[☐☑]\s*'), ''),
                style: TextStyle(
                  color: message.isSentByUser ? Colors.white : Colors.black87,
                  fontSize: 16,
                  decoration: message.isChecked
                      ? TextDecoration.lineThrough
                      : TextDecoration.none,
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      contentWidget = Text(
        message.content,
        style: TextStyle(
          color: message.isSentByUser ? Colors.white : Colors.black87,
          fontSize: 16,
        ),
      );
    }

    // Align starred messages to left
    final alignment = message.starred
        ? Alignment.centerLeft
        : (message.isSentByUser ? Alignment.centerRight : Alignment.centerLeft);

    return GestureDetector(
      onTap: onTap,
      onDoubleTap: onEdit,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        alignment: alignment,

        // 🔹 Dynamic margin — increases when selected
        margin: const EdgeInsets.symmetric(vertical: 6),

        // 🔹 Background highlight with rounded radius
        decoration: BoxDecoration(
          color: selected
              ? Colors.indigo.withOpacity(0.15) // subtle tinted bg
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),

        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.72,
          ),
          decoration: BoxDecoration(
            color: (message.isSentByUser && !message.starred)
                ? Colors.indigo.shade500
                : Colors.indigo.shade500,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              contentWidget,
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (message.edited)
                    Text(
                      '(edited)',
                      style: TextStyle(
                        fontSize: 10,
                        color: message.isSentByUser
                            ? Colors.white70
                            : Colors.black54,
                      ),
                    ),
                  const SizedBox(width: 6),

                  // 🕓 Time
                  Text(
                    DateFormat.Hm().format(message.timestamp),
                    style: TextStyle(
                      fontSize: 10,
                      color: message.isSentByUser
                          ? Colors.white70
                          : Colors.black54,
                    ),
                  ),

                  const SizedBox(width: 4),

                  // 🌟 Star icon (if starred)
                  if (message.starred)
                    Icon(
                      Icons.star,
                      size: 12,
                      color: message.isSentByUser
                          ? Colors.amberAccent
                          : Colors.amber,
                    ),

                  const SizedBox(width: 4),

                  //  Double-tick message status
                  if (message.isSentByUser)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(width: 2),
                        Icon(
                          Icons.cloud_done, // ☁️ symbol
                          size: 12,
                          color: Colors.white70,
                        ),
                        const SizedBox(width: 2),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Search delegate
class ChatSearchDelegate extends SearchDelegate {
  final ChatProvider provider;
  final String chatId;

  ChatSearchDelegate(this.provider, this.chatId);

  @override
  List<Widget>? buildActions(BuildContext context) => [
    IconButton(icon: const Icon(Icons.clear), onPressed: () => query = ''),
  ];

  @override
  Widget? buildLeading(BuildContext context) => IconButton(
    icon: const Icon(Icons.arrow_back),
    onPressed: () => close(context, null),
  );

  @override
  Widget buildResults(BuildContext context) {
    final results = provider.searchMessagesInChat(chatId, query);
    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, i) {
        final msg = results[i];
        final preview = msg.content.length > 100
            ? '${msg.content.substring(0, 100)}...'
            : msg.content;
        return ListTile(
          title: Text(preview),
          subtitle: Text(DateFormat('dd MMM, hh:mm a').format(msg.timestamp)),
          onTap: () => close(context, msg),
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) => buildResults(context);
}
