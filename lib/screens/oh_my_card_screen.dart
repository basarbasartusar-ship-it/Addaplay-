import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class GameCard {
  final Color color;
  final String label;
  GameCard(this.color, this.label);
}

class OhMyCardScreen extends StatefulWidget {
  const OhMyCardScreen({super.key});

  @override
  State<OhMyCardScreen> createState() => _OhMyCardScreenState();
}

class _OhMyCardScreenState extends State<OhMyCardScreen> {
  final List<Color> _colors = [
    const Color(0xFFE53935),
    const Color(0xFF1E88E5),
    const Color(0xFF43A047),
    const Color(0xFFFBC02D),
  ];
  final List<String> _labels = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '+2', 'SKIP'];

  final Random _rand = Random();
  List<GameCard> _playerHand = [];
  List<GameCard> _botHand = [];
  late GameCard _topCard;
  bool _isPlayerTurn = true;
  bool _gameOver = false;
  Timer? _botTimer;
  String _statusText = 'আপনার চাল! রঙ বা সংখ্যা মিলিয়ে কার্ড দিন।';

  @override
  void initState() {
    super.initState();
    _startNewGame();
  }

  GameCard _randomCard() {
    return GameCard(_colors[_rand.nextInt(_colors.length)], _labels[_rand.nextInt(_labels.length)]);
  }

  void _scheduleBot() {
    _botTimer?.cancel();
    _botTimer = Timer(const Duration(milliseconds: 900), _botTurn);
  }

  void _startNewGame() {
    _botTimer?.cancel(); // আগের গেমের বটের চাল বাতিল
    setState(() {
      _playerHand = List.generate(7, (_) => _randomCard());
      _botHand = List.generate(7, (_) => _randomCard());
      _topCard = GameCard(_colors[_rand.nextInt(_colors.length)], '${_rand.nextInt(9) + 1}');
      _isPlayerTurn = true;
      _gameOver = false;
      _statusText = 'আপনার চাল! রঙ বা সংখ্যা মিলিয়ে কার্ড দিন।';
    });
  }

  bool _canPlay(GameCard card) {
    return card.color == _topCard.color || card.label == _topCard.label;
  }

  void _playCard(int index) {
    if (!_isPlayerTurn || _gameOver) return;
    final card = _playerHand[index];
    if (!_canPlay(card)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('রঙ অথবা সংখ্যা/সিম্বল মিলতে হবে!'), duration: Duration(seconds: 1)),
      );
      return;
    }

    var scheduleBot = false;
    setState(() {
      _playerHand.removeAt(index);
      _topCard = card;

      if (_playerHand.isEmpty) {
        _gameOver = true;
        _statusText = '🎉 অভিনন্দন! আপনি Oh My Card জিতে গেছেন!';
        return;
      }

      if (card.label == '+2') {
        _botHand.addAll([_randomCard(), _randomCard()]);
        _statusText = '+2! বট ২টি কার্ড নিয়েছে, আবার আপনার চাল!';
      } else if (card.label == 'SKIP') {
        _statusText = '⚡ SKIP! আবার আপনার চাল!';
      } else {
        _isPlayerTurn = false;
        _statusText = 'বট (Bot) চাল দিচ্ছে...';
        scheduleBot = true;
      }
    });
    if (_gameOver) ApiService.reportLocalWin();
    if (scheduleBot) _scheduleBot();
  }

  void _drawCard() {
    if (!_isPlayerTurn || _gameOver) return;
    setState(() {
      _playerHand.add(_randomCard());
      _isPlayerTurn = false;
      _statusText = 'নতুন কার্ড নেওয়া হয়েছে। বটের চাল...';
    });
    _scheduleBot();
  }

  void _botTurn() {
    if (!mounted || _gameOver) return;

    var botAgain = false;
    final playableIndex = _botHand.indexWhere(_canPlay);
    setState(() {
      if (playableIndex != -1) {
        final botCard = _botHand.removeAt(playableIndex);
        _topCard = botCard;
        if (_botHand.isEmpty) {
          _gameOver = true;
          _isPlayerTurn = false;
          _statusText = '😢 বট জিতে গেছে! আবার চেষ্টা করুন।';
          return;
        }
        if (botCard.label == '+2') {
          _playerHand.addAll([_randomCard(), _randomCard()]);
          _statusText = 'বট +2 দিয়েছে! আপনি ২টি কার্ড পেয়েছেন, বট আবার চাল দিচ্ছে...';
          botAgain = true;
          return;
        }
        if (botCard.label == 'SKIP') {
          _statusText = 'বট SKIP দিয়েছে! আবার বটের চাল...';
          botAgain = true;
          return;
        }
      } else {
        _botHand.add(_randomCard());
      }
      _isPlayerTurn = true;
      _statusText = 'আপনার চাল! (${_playerHand.length}টি কার্ড বাকি)';
    });
    if (botAgain) _scheduleBot();
  }

  @override
  void dispose() {
    _botTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1B4332),
      appBar: AppBar(
        title: const Text('Oh My Card'),
        backgroundColor: const Color(0xFF2D6A4F),
        foregroundColor: Colors.white,
        actions: [
          IconButton(onPressed: _startNewGame, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(color: const Color(0x33000000), borderRadius: BorderRadius.circular(14)),
              child: Text(
                '🤖 প্রতিপক্ষ (Bot): ${_botHand.length} টি কার্ড',
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),

          Column(
            children: [
              Text(_statusText, style: const TextStyle(color: Colors.amberAccent, fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: _drawCard,
                    child: Container(
                      width: 82,
                      height: 118,
                      decoration: BoxDecoration(
                        color: const Color(0xFF212529),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_circle_outline, color: Colors.white, size: 30),
                          SizedBox(height: 4),
                          Text('DRAW', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Container(
                    width: 88,
                    height: 124,
                    decoration: BoxDecoration(
                      color: _topCard.color,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 8)],
                    ),
                    child: Center(
                      child: Text(
                        _topCard.label,
                        style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          Container(
            height: 145,
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: _playerHand.length,
              itemBuilder: (_, i) {
                final c = _playerHand[i];
                final playable = _isPlayerTurn && _canPlay(c);
                return GestureDetector(
                  onTap: () => _playCard(i),
                  child: Container(
                    width: 72,
                    margin: const EdgeInsets.only(right: 10),
                    decoration: BoxDecoration(
                      color: c.color,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: playable ? Colors.white : const Color(0x55FFFFFF),
                        width: playable ? 3 : 1.5,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        c.label,
                        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
