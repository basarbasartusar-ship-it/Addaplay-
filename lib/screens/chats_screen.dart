import 'package:flutter/material.dart';

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});

  static const List<Map<String, dynamic>> _friends = [
    {'name': 'Jannat Farha', 'lastMsg': 'হ্যালো! গেম রুমে আসো।', 'time': '2m', 'online': true, 'unread': 2},
    {'name': 'Rakib Hasan', 'lastMsg': 'আজকে Who\'s the Spy খেলবো?', 'time': '15m', 'online': true, 'unread': 0},
    {'name': 'Siam Ahmed', 'lastMsg': 'ক্যারাম বোর্ডে জিতে গেছি! 😎', 'time': '1h', 'online': false, 'unread': 0},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chats & Friends', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.person_add_alt_1_outlined)),
        ],
      ),
      body: ListView.separated(
        itemCount: _friends.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final friend = _friends[index];
          return ListTile(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => _ChatDetailPage(friendName: friend['name'])),
              );
            },
            leading: Stack(
              children: [
                const CircleAvatar(
                  radius: 26,
                  backgroundColor: Color(0xFF7E57C2),
                  child: Icon(Icons.person, color: Colors.white),
                ),
                if (friend['online'])
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 13,
                      height: 13,
                      decoration: BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            title: Text(friend['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(friend['lastMsg'], maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(friend['time'], style: const TextStyle(color: Colors.grey, fontSize: 12)),
                if (friend['unread'] > 0) ...[
                  const SizedBox(height: 4),
                  CircleAvatar(
                    radius: 10,
                    backgroundColor: const Color(0xFF29D2F2),
                    child: Text('${friend['unread']}', style: const TextStyle(color: Colors.white, fontSize: 11)),
                  ),
                ]
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ChatDetailPage extends StatefulWidget {
  final String friendName;
  const _ChatDetailPage({required this.friendName});

  @override
  State<_ChatDetailPage> createState() => _ChatDetailPageState();
}

class _ChatDetailPageState extends State<_ChatDetailPage> {
  final _ctrl = TextEditingController();
  final List<Map<String, dynamic>> _msgs = [
    {'me': false, 'text': 'হ্যালো! AddaPlay-তে কেমন লাগছে?'},
    {'me': true, 'text': 'দারুণ! চলো ভয়েস রুমে যাই।'},
  ];

  void _send() {
    if (_ctrl.text.trim().isEmpty) return;
    setState(() {
      _msgs.add({'me': true, 'text': _ctrl.text.trim()});
      _ctrl.clear();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.friendName)),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _msgs.length,
              itemBuilder: (_, i) {
                final isMe = _msgs[i]['me'] as bool;
                return Align(
                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isMe ? const Color(0xFF29D2F2) : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      _msgs[i]['text'],
                      style: TextStyle(color: isMe ? Colors.white : Colors.black87),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    decoration: InputDecoration(
                      hintText: 'মেসেজ লিখুন...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(25)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _send,
                  style: IconButton.styleFrom(backgroundColor: const Color(0xFF29D2F2)),
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}
