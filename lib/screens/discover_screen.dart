import 'package:flutter/material.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final List<Map<String, dynamic>> _posts = [
    {
      'name': 'Jannat Farha',
      'time': '১০ মিনিট আগে',
      'text': 'আজকে Space Werewolf-এ টানা ৩ ম্যাচ জিতেছি! কেউ চ্যালেঞ্জ নিবে? 🚀',
      'likes': 24,
      'liked': false,
    },
    {
      'name': 'Rakib Hasan',
      'time': '১ ঘণ্টা আগে',
      'text': 'রাতে আমাদের ভয়েস রুমে গানের আড্ডা হবে, সবাই চলে এসো 🎤🎶',
      'likes': 41,
      'liked': true,
    },
  ];

  void _addNewPost() {
    final postCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('নতুন পোস্ট লিখুন'),
        content: TextField(
          controller: postCtrl,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'আপনার মনের কথা লিখুন...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('বাতিল')),
          ElevatedButton(
            onPressed: () {
              if (postCtrl.text.trim().isNotEmpty) {
                setState(() {
                  _posts.insert(0, {
                    'name': 'আপনি',
                    'time': 'এইমাত্র',
                    'text': postCtrl.text.trim(),
                    'likes': 0,
                    'liked': false,
                  });
                });
              }
              Navigator.pop(context);
            },
            child: const Text('পোস্ট করুন'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Discover', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        actions: [
          IconButton(onPressed: _addNewPost, icon: const Icon(Icons.add_box_outlined, color: Color(0xFF29D2F2))),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _posts.length,
        itemBuilder: (_, index) {
          final post = _posts[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(backgroundColor: Color(0xFF42B2FC), child: Icon(Icons.person, color: Colors.white)),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(post['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text(post['time'], style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(post['text'], style: const TextStyle(fontSize: 15)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            post['liked'] = !post['liked'];
                            post['likes'] += post['liked'] ? 1 : -1;
                          });
                        },
                        child: Row(
                          children: [
                            Icon(
                              post['liked'] ? Icons.favorite : Icons.favorite_border,
                              color: post['liked'] ? Colors.red : Colors.grey,
                              size: 20,
                            ),
                            const SizedBox(width: 4),
                            Text('${post['likes']}'),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      const Row(
                        children: [
                          Icon(Icons.comment_outlined, color: Colors.grey, size: 20),
                          SizedBox(width: 4),
                          Text('কমেন্ট'),
                        ],
                      ),
                    ],
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
