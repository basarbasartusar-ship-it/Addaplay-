import 'dart:math';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class BingoScreen extends StatefulWidget {
  const BingoScreen({super.key});

  @override
  State<BingoScreen> createState() => _BingoScreenState();
}

class _BingoScreenState extends State<BingoScreen> {
  late List<int> _board;
  final Set<int> _marked = {};
  final Set<int> _called = {};
  late List<int> _remainingCalls;
  int? _lastCalled;
  int _completedLines = 0;

  @override
  void initState() {
    super.initState();
    _startNewGame();
  }

  void _startNewGame() {
    final nums = List.generate(25, (i) => i + 1)..shuffle(Random());
    final calls = List.generate(25, (i) => i + 1)..shuffle(Random());
    setState(() {
      _board = nums;
      _remainingCalls = calls;
      _marked.clear();
      _called.clear();
      _lastCalled = null;
      _completedLines = 0;
    });
  }

  void _callNextNumber() {
    if (_remainingCalls.isEmpty || _completedLines >= 5) return;
    setState(() {
      _lastCalled = _remainingCalls.removeLast();
      _called.add(_lastCalled!);
    });
  }

  void _tapCell(int num) {
    if (_completedLines >= 5) return;
    // শুধু যে নাম্বার ডাকা হয়েছে সেটাই মার্ক করা যাবে
    if (!_called.contains(num)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('এই নাম্বারটি এখনো ডাকা হয়নি!'), duration: Duration(seconds: 1)),
      );
      return;
    }
    setState(() {
      if (_marked.contains(num)) {
        _marked.remove(num);
      } else {
        _marked.add(num);
      }
      _completedLines = _countLines();
    });
    if (_completedLines >= 5) ApiService.reportLocalWin();
  }

  int _countLines() {
    int lines = 0;
    for (int r = 0; r < 5; r++) {
      if (List.generate(5, (c) => _board[r * 5 + c]).every(_marked.contains)) lines++;
    }
    for (int c = 0; c < 5; c++) {
      if (List.generate(5, (r) => _board[r * 5 + c]).every(_marked.contains)) lines++;
    }
    if (List.generate(5, (i) => _board[i * 5 + i]).every(_marked.contains)) lines++;
    if (List.generate(5, (i) => _board[i * 5 + (4 - i)]).every(_marked.contains)) lines++;
    return lines;
  }

  @override
  Widget build(BuildContext context) {
    const letters = ['B', 'I', 'N', 'G', 'O'];
    final won = _completedLines >= 5;

    return Scaffold(
      backgroundColor: const Color(0xFF311B92),
      appBar: AppBar(
        title: const Text('Bingo'),
        backgroundColor: const Color(0xFF512DA8),
        foregroundColor: Colors.white,
        actions: [
          IconButton(onPressed: _startNewGame, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(5, (i) {
                final active = i < _completedLines;
                return CircleAvatar(
                  radius: 22,
                  backgroundColor: active ? const Color(0xFFFFCA28) : const Color(0x33FFFFFF),
                  child: Text(
                    letters[i],
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: active ? Colors.black : Colors.white54,
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0x26FFFFFF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    won
                        ? '🎉 BINGO! আপনি জিতেছেন!'
                        : (_lastCalled == null ? 'শুরু করতে Call চাপুন' : 'ডাকা নাম্বার: $_lastCalled'),
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  ElevatedButton(
                    onPressed: won ? _startNewGame : _callNextNumber,
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFFCA28), foregroundColor: Colors.black),
                    child: Text(won ? 'আবার খেলুন' : 'Call'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: GridView.builder(
                itemCount: 25,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemBuilder: (_, i) {
                  final num = _board[i];
                  final isMarked = _marked.contains(num);
                  return GestureDetector(
                    onTap: () => _tapCell(num),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isMarked ? const Color(0xFFFF7043) : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: num == _lastCalled ? const Color(0xFFFFCA28) : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          '$num',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: isMarked ? Colors.white : const Color(0xFF311B92),
                          ),
                        ),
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
