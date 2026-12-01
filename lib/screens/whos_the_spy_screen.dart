import 'dart:math';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class WhosTheSpyScreen extends StatefulWidget {
  const WhosTheSpyScreen({super.key});

  @override
  State<WhosTheSpyScreen> createState() => _WhosTheSpyScreenState();
}

class _WhosTheSpyScreenState extends State<WhosTheSpyScreen> {
  final _rand = Random();

  // প্রতিটি জোড়ায়: সাধারণ শব্দ, স্পাইয়ের শব্দ, এবং দুই দলের ইঙ্গিত
  final List<Map<String, dynamic>> _wordPairs = const [
    {
      'normal': 'চা (Tea)',
      'spy': 'কফি (Coffee)',
      'nHints': ['দুধ মেশানো যায়', 'পাতা থেকে তৈরি', 'বিকেলে খাওয়া হয়'],
      'sHints': ['বিন থেকে তৈরি', 'ঘুম তাড়ায়', 'ক্যাফেতে পাওয়া যায়'],
    },
    {
      'normal': 'ক্রিকেট (Cricket)',
      'spy': 'ফুটবল (Football)',
      'nHints': ['ব্যাট দিয়ে খেলা হয়', 'উইকেট আছে', 'ওভার গোনা হয়'],
      'sHints': ['গোলপোস্ট আছে', 'পায়ে খেলা হয়', 'ফিফা বিশ্বকাপ'],
    },
    {
      'normal': 'আম (Mango)',
      'spy': 'কাঁঠাল (Jackfruit)',
      'nHints': ['গ্রীষ্মের রাজা', 'মিষ্টি ও রসালো', 'আঁটি আছে'],
      'sHints': ['বিশাল আকারের', 'কাঁটাযুক্ত খোসা', 'গাছের কাণ্ডে ধরে'],
    },
  ];

  late List<Map<String, dynamic>> _players;
  bool _showWord = false;
  String _gameResult = '';
  bool _userWon = false;

  bool get _userIsSpy => _players[0]['isSpy'] == true;

  @override
  void initState() {
    super.initState();
    _startNewGame();
  }

  void _startNewGame() {
    final pair = _wordPairs[_rand.nextInt(_wordPairs.length)];
    final spyIndex = _rand.nextInt(4);
    final nHints = List<String>.from(pair['nHints'] as List)..shuffle(_rand);
    final sHints = List<String>.from(pair['sHints'] as List)..shuffle(_rand);

    setState(() {
      _players = List.generate(4, (i) {
        final isSpy = i == spyIndex;
        return {
          'name': i == 0 ? 'আপনি (Player 1)' : 'Player ${i + 1}',
          'isSpy': isSpy,
          'word': isSpy ? pair['spy'] as String : pair['normal'] as String,
          // বটরা নিজেদের শব্দ অনুযায়ী একটি ইঙ্গিত দেয়
          'hint': i == 0 ? '' : (isSpy ? sHints[0] : nHints[i % nHints.length]),
          'eliminated': false,
        };
      });
      _showWord = false;
      _gameResult = '';
      _userWon = false;
    });
  }

  void _votePlayer(int index) {
    if (_gameResult.isNotEmpty || _players[index]['eliminated'] == true || index == 0) return;

    setState(() {
      _players[index]['eliminated'] = true;
      final votedSpy = _players[index]['isSpy'] == true;
      if (votedSpy) {
        if (_userIsSpy) {
          _gameResult = '😢 আসল স্পাই (${_players[index]['name']}) ধরা পড়েছে!';
          _userWon = false;
        } else {
          _gameResult = '🎉 অভিনন্দন! আসল স্পাই (${_players[index]['name']}) ধরা পড়েছে!';
          _userWon = true;
        }
      } else {
        final aliveCount = _players.where((p) => p['eliminated'] != true).length;
        if (aliveCount <= 2) {
          final spy = _players.firstWhere((p) => p['isSpy'] == true);
          if (_userIsSpy) {
            _gameResult = '🕵️ আপনি (স্পাই) জিতেছেন! কেউ আপনাকে ধরতে পারেনি।';
            _userWon = true;
          } else {
            _gameResult = '🕵️ স্পাই জিতে গেছে! আসল স্পাই ছিল: ${spy['name']}';
            _userWon = false;
          }
        }
      }
    });
    if (_gameResult.isNotEmpty && _userWon) ApiService.reportLocalWin();
  }

  @override
  Widget build(BuildContext context) {
    final myWord = _players[0]['word'] as String;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Who's the Spy"),
        backgroundColor: const Color(0xFF1E88E5),
        foregroundColor: Colors.white,
        actions: [
          IconButton(onPressed: _startNewGame, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            GestureDetector(
              onTap: () => setState(() => _showWord = !_showWord),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF42B2FC), Color(0xFF1E88E5)]),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    const Text('আপনার গোপন শব্দ (ট্যাপ করে দেখুন/লুকান)', style: TextStyle(color: Colors.white70)),
                    const SizedBox(height: 8),
                    Text(
                      _showWord ? myWord : '•••••••',
                      style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (_gameResult.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: _userWon ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _userWon ? Colors.green : Colors.redAccent),
                ),
                child: Text(_gameResult, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('ইঙ্গিত শুনে কাকে স্পাই মনে হয়? ভোট দিন:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: _players.length,
                itemBuilder: (context, index) {
                  final p = _players[index];
                  final eliminated = p['eliminated'] == true;
                  final isMe = index == 0;
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: eliminated ? Colors.grey : const Color(0xFF1E88E5),
                        child: const Icon(Icons.person, color: Colors.white),
                      ),
                      title: Text(
                        '${p['name']}',
                        style: TextStyle(
                          decoration: eliminated ? TextDecoration.lineThrough : null,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: isMe ? const Text('আপনি ভোট দিতে পারবেন না নিজেকে') : Text('ইঙ্গিত: ${p['hint']}'),
                      trailing: isMe
                          ? null
                          : ElevatedButton(
                              onPressed: eliminated || _gameResult.isNotEmpty ? null : () => _votePlayer(index),
                              child: Text(eliminated ? 'বাদ' : 'ভোট দিন'),
                            ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
