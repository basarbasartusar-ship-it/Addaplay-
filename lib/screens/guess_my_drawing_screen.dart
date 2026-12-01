import 'dart:math';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class _StrokePoint {
  final Offset offset;
  final Color color;
  _StrokePoint(this.offset, this.color);
}

class GuessMyDrawingScreen extends StatefulWidget {
  const GuessMyDrawingScreen({super.key});

  @override
  State<GuessMyDrawingScreen> createState() => _GuessMyDrawingScreenState();
}

class _GuessMyDrawingScreenState extends State<GuessMyDrawingScreen> {
  final List<_StrokePoint?> _points = [];
  Color _selectedColor = Colors.black;
  final List<String> _words = ['বাড়ি', 'গাছ', 'নৌকা', 'চাঁদ', 'আপেল', 'ছাতা', 'মাছ'];
  late String _targetWord;
  final TextEditingController _guessCtrl = TextEditingController();
  String _feedback = '';
  bool _showWord = false;
  bool _solved = false;

  @override
  void initState() {
    super.initState();
    _newRound();
  }

  void _newRound() {
    setState(() {
      _points.clear();
      _targetWord = _words[Random().nextInt(_words.length)];
      _feedback = 'এক ফোনে দুজন খেলুন: একজন 👁 চেপে শব্দ দেখে আঁকুন, অন্যজন অনুমান করুন!';
      _showWord = false;
      _solved = false;
      _guessCtrl.clear();
    });
  }

  void _checkGuess() {
    // স্পেস বাদ দিয়ে তুলনা
    final guess = _guessCtrl.text.replaceAll(RegExp(r'\s+'), '');
    if (guess.isEmpty || _solved) return;
    setState(() {
      if (guess == _targetWord) {
        _solved = true;
        _feedback = '🎉 সঠিক উত্তর! শব্দটি ছিল "$_targetWord"';
        ApiService.reportLocalWin();
      } else {
        _feedback = '❌ "$guess" সঠিক নয়, আবার চেষ্টা করুন!';
      }
      _guessCtrl.clear();
    });
  }

  @override
  void dispose() {
    _guessCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Guess My Drawing'),
        backgroundColor: const Color(0xFF43A047),
        foregroundColor: Colors.white,
        actions: [
          IconButton(onPressed: _newRound, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            color: const Color(0xFFE8F5E9),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _showWord || _solved ? 'আঁকার শব্দ: $_targetWord' : 'আঁকার শব্দ: ••••••',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
                    ),
                    IconButton(
                      tooltip: 'শুধু যিনি আঁকবেন তিনি দেখুন',
                      onPressed: () => setState(() => _showWord = !_showWord),
                      icon: Icon(
                        _showWord ? Icons.visibility_off : Icons.visibility,
                        color: const Color(0xFF2E7D32),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(_feedback, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [Colors.black, Colors.red, Colors.blue, Colors.green, Colors.orange]
                      .map((c) => GestureDetector(
                            onTap: () => setState(() => _selectedColor = c),
                            child: Container(
                              margin: const EdgeInsets.only(right: 8),
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: c,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _selectedColor == c ? Colors.grey.shade400 : Colors.transparent,
                                  width: 3,
                                ),
                              ),
                            ),
                          ))
                      .toList(),
                ),
                TextButton.icon(
                  onPressed: () => setState(() => _points.clear()),
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  label: const Text('মুছুন', style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade300, width: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: GestureDetector(
                  onTapDown: (details) {
                    setState(() {
                      _points.add(_StrokePoint(details.localPosition, _selectedColor));
                      _points.add(null);
                    });
                  },
                  onPanStart: (details) {
                    setState(() {
                      _points.add(_StrokePoint(details.localPosition, _selectedColor));
                    });
                  },
                  onPanUpdate: (details) {
                    setState(() {
                      _points.add(_StrokePoint(details.localPosition, _selectedColor));
                    });
                  },
                  onPanEnd: (_) => setState(() => _points.add(null)),
                  child: CustomPaint(
                    painter: _DrawingPainter(List<_StrokePoint?>.of(_points)),
                    size: Size.infinite,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _guessCtrl,
                    decoration: InputDecoration(
                      hintText: 'ছবি দেখে উত্তর লিখুন...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    onSubmitted: (_) => _checkGuess(),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _checkGuess,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF43A047),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('চেক'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawingPainter extends CustomPainter {
  final List<_StrokePoint?> points;
  _DrawingPainter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < points.length; i++) {
      final p1 = points[i];
      if (p1 == null) continue;
      final paint = Paint()
        ..color = p1.color
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 5.0;
      final p2 = i + 1 < points.length ? points[i + 1] : null;
      final prev = i > 0 ? points[i - 1] : null;
      if (p2 != null) {
        canvas.drawLine(p1.offset, p2.offset, paint);
      } else if (prev == null) {
        // একটিমাত্র বিন্দু (ট্যাপ) হলে ফোঁটা আঁকা
        canvas.drawCircle(p1.offset, 2.5, paint..style = PaintingStyle.fill);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DrawingPainter oldDelegate) => true;
}
