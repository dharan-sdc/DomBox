import 'package:flutter/material.dart';
import 'package:notebox/ui/chat/chat_list_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const String repeatedLine =
      "Your brain is easy to hack. DomBox helps you do it.";

  List<String> codeOfHonor = [
    "Tiredness does not exist",
    "I will protect myself, my friends, loved ones and family",
    "I never give up",
    "I am disciplined, physically and mentally tough",
    "I am an expert and a professional",
    "I will keep my mind and body clean, alert and strong",
    "I win or I learn",
    "My hardest times will be my most valuable lessons",
    "I enjoy the process",
  ];

  void _showEditDialog({String? currentText, int? index}) {
    final controller = TextEditingController(text: currentText ?? '');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(index == null ? 'Add New Code' : 'Edit Code'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: null,
          decoration: const InputDecoration(
            labelText: 'Enter text',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isEmpty) return;
              setState(() {
                if (index == null) {
                  codeOfHonor.add(controller.text.trim());
                } else {
                  codeOfHonor[index] = controller.text.trim();
                }
              });
              Navigator.pop(context);
            },
            child: Text(index == null ? 'Add' : 'Update'),
          ),
        ],
      ),
    );
  }

  void _deleteItem(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Confirmation'),
        content: const Text('Are you sure you want to delete this line?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              setState(() {
                codeOfHonor.removeAt(index);
              });
              Navigator.pop(context);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repeatStyle = const TextStyle(
      fontSize: 18,
      fontStyle: FontStyle.italic,
      color: Colors.grey,
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.indigo.shade700,
        title: const Text(
          "DomNote Storage",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Header line
            Text(repeatedLine, textAlign: TextAlign.center, style: repeatStyle),

            const SizedBox(height: 20),

            // CODE OF HONOR card with fixed height + inner scroll
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              color: Colors.indigo.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // Title + Add Button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "CODE OF HONOR",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.indigo,
                          ),
                        ),
                        IconButton(
                          onPressed: () => _showEditDialog(),
                          icon: const Icon(Icons.add_circle_outline),
                          color: Colors.indigo,
                          tooltip: "Add new",
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Fixed-height scrollable box
                    SizedBox(
                      height: 400, //  scroll box height (adjust as needed)
                      child: Scrollbar(
                        thumbVisibility: true,
                        radius: const Radius.circular(8),
                        child: ListView.builder(
                          itemCount: codeOfHonor.length,
                          itemBuilder: (context, i) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 4.0,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "• ",
                                    style: TextStyle(
                                      fontSize: 18,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      codeOfHonor[i],
                                      style: const TextStyle(
                                        fontSize: 16,
                                        color: Colors.black87,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        _showEditDialog(
                                          currentText: codeOfHonor[i],
                                          index: i,
                                        );
                                      } else if (value == 'delete') {
                                        _deleteItem(i);
                                      }
                                    },
                                    itemBuilder: (context) => const [
                                      PopupMenuItem(
                                        value: 'edit',
                                        child: Text('Edit'),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Text('Delete'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      // Notes button (always visible)
      floatingActionButton: SizedBox(
        width: MediaQuery.of(context).size.width - 32,
        height: 50,
        child: FloatingActionButton.extended(
          backgroundColor: const Color.fromARGB(255, 21, 172, 232),
          elevation: 6,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChatListPage()),
            );
          },
          icon: const Icon(Icons.chat_bubble_outline, size: 28),
          label: const Text(
            "Notes",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}
