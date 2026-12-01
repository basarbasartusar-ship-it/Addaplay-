import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as sio;
import '../services/api_service.dart';

class VoiceRoomScreen extends StatefulWidget {
  const VoiceRoomScreen({super.key});

  @override
  State<VoiceRoomScreen> createState() => _VoiceRoomScreenState();
}

class _VoiceRoomScreenState extends State<VoiceRoomScreen> {
  static const List<Map<String, String>> _gifts = [
    {'id': 'rose', 'title': 'গোলাপ 🌹', 'price': '10 Coins'},
    {'id': 'crown', 'title': 'মুকুট 👑', 'price': '100 Coins'},
    {'id': 'car', 'title': 'স্পোর্টস কার 🏎️', 'price': '500 Coins'},
  ];

  // লবি
  List<dynamic> _rooms = [];
  bool _loading = true;
  String? _error;

  // রুমের ভেতরে
  Map<String, dynamic>? _room;
  String _roomPassword = '';
  sio.Socket? _socket;
  final List<Map<String, String>> _messages = [];
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _isMicOn = false;

  String get _myId => '${ApiService.user.value?['id'] ?? ''}';
  String get _roomId => '${_room?['_id'] ?? ''}';

  bool get _isHost {
    final h = _room?['hostId'];
    final hostId = h is Map ? h['_id'] : h;
    return '$hostId' == _myId;
  }

  @override
  void initState() {
    super.initState();
    _loadRooms();
  }

  @override
  void dispose() {
    if (_room != null) {
      ApiService.leaveVoiceRoom(_roomId);
    }
    _socket?.disconnect();
    _msgController.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 2)));
  }

  // ---------- লবি ----------
  Future<void> _loadRooms() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rooms = await ApiService.voiceRooms();
      if (!mounted) return;
      setState(() {
        _rooms = rooms;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'রুম লোড করা যায়নি';
          _loading = false;
        });
      }
    }
  }

  Future<String?> _askText(String title, String hint, {bool obscure = false}) {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          obscureText: obscure,
          autofocus: true,
          decoration: InputDecoration(hintText: hint),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('ঠিক আছে')),
        ],
      ),
    );
  }

  Future<void> _createRoom() async {
    final title = await _askText('রুমের নাম', 'যেমন: আড্ডা ও গানের আসর');
    if (title == null) return;
    try {
      final room = await ApiService.createVoiceRoom(title.isEmpty ? 'AddaPlay Voice Room' : title);
      await _enter(room, '');
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _openRoom(Map<String, dynamic> r) async {
    String pass = '';
    if (r['hasPassword'] == true) {
      final p = await _askText('রুমের পাসওয়ার্ড', 'পাসওয়ার্ড দিন', obscure: true);
      if (p == null) return;
      pass = p;
    }
    try {
      final room = await ApiService.joinVoiceRoom('${r['_id']}', password: pass);
      await _enter(room, pass);
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  // ---------- রুমের ভেতরে ----------
  Future<void> _enter(Map<String, dynamic> room, String password) async {
    setState(() {
      _room = room;
      _roomPassword = password;
      _messages.clear();
    });
    try {
      final socket = await ApiService.connectSocket();
      _socket = socket;
      socket.onConnect((_) => socket.emit('join_room', {'roomId': _roomId}));
      socket.on('room_notice', (d) => _addMsg('System', '${d['message']}'));
      socket.on('receive_room_message', (d) => _addMsg('${d['senderName']}', '${d['text']}'));
      socket.on('room_gift', (d) => _addMsg('Gift 🎁', '${d['senderName']} → ${d['giftName']} (${d['price']} Coins)'));
      socket.on('room_seats_changed', (_) => _reloadRoom());
      socket.on('room_closed', (_) {
        _snack('হোস্ট রুম বন্ধ করেছেন');
        _leave();
      });
      if (socket.connected) socket.emit('join_room', {'roomId': _roomId});
    } catch (_) {
      _snack('লাইভ চ্যাটে সংযোগ হয়নি');
    }
  }

  Future<void> _reloadRoom() async {
    if (_room == null) return;
    try {
      final r = await ApiService.joinVoiceRoom(_roomId, password: _roomPassword);
      if (mounted && _room != null) setState(() => _room = r);
    } catch (_) {}
  }

  void _addMsg(String sender, String text) {
    if (!mounted) return;
    setState(() => _messages.add({'sender': sender, 'text': text}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _leave() async {
    if (_room == null) return;
    final id = _roomId;
    _socket?.emit('leave_room', {'roomId': id});
    _socket?.disconnect();
    _socket = null;
    await ApiService.leaveVoiceRoom(id);
    if (!mounted) return;
    setState(() {
      _room = null;
      _isMicOn = false;
    });
    _loadRooms();
  }

  Future<void> _closeRoom() async {
    try {
      await ApiService.closeVoiceRoom(_roomId);
      await _leave();
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _tapSeat(int index, Map seat) async {
    if (seat['isLocked'] == true) {
      _snack('এই সিটটি হোস্ট লক করে রেখেছেন!');
      return;
    }
    final u = seat['userId'];
    if (u != null) {
      _snack(u is Map && '${u['_id']}' == _myId ? 'আপনি এই সিটে আছেন' : 'সিটটি খালি নেই');
      return;
    }
    try {
      await ApiService.takeSeat(_roomId, index);
      await _reloadRoom();
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  void _sendMessage() {
    final text = _msgController.text.trim();
    if (text.isEmpty || _socket == null) return;
    _socket!.emit('send_room_message', {'roomId': _roomId, 'text': text});
    _msgController.clear();
  }

  void _toggleMic() {
    setState(() => _isMicOn = !_isMicOn);
    if (_isMicOn) {
      _snack('ভয়েস অডিও স্ট্রিমিং এখনো যুক্ত হয়নি (শীঘ্রই আসছে)');
    }
  }

  void _openGiftSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1F1D36),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('ভার্চুয়াল গিফট পাঠান',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: _gifts.map((g) => _giftItem(g['id']!, g['title']!, g['price']!)).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _giftItem(String id, String title, String price) {
    return GestureDetector(
      onTap: () async {
        Navigator.pop(context);
        try {
          final msg = await ApiService.sendGift(_roomId, id);
          _snack(msg);
        } on ApiException catch (e) {
          _snack(e.message);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFF2D2B4E), borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(price, style: const TextStyle(color: Color(0xFFFFCA28), fontSize: 12)),
          ],
        ),
      ),
    );
  }

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2C1E4A), Color(0xFF161329)],
          ),
        ),
        child: SafeArea(child: _room == null ? _buildLobby() : _buildRoom()),
      ),
    );
  }

  Widget _buildLobby() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('ভয়েস রুম', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              ElevatedButton.icon(
                onPressed: _createRoom,
                icon: const Icon(Icons.add),
                label: const Text('নতুন রুম'),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF29D2F2), foregroundColor: Colors.white),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!, style: const TextStyle(color: Colors.white70)),
                          TextButton(onPressed: _loadRooms, child: const Text('আবার চেষ্টা করুন')),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadRooms,
                      child: _rooms.isEmpty
                          ? ListView(children: const [
                              SizedBox(height: 120),
                              Center(
                                child: Text('এখন কোনো রুম চালু নেই। নতুন রুম খুলুন!',
                                    style: TextStyle(color: Colors.white70)),
                              ),
                            ])
                          : ListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: _rooms.length,
                              itemBuilder: (_, i) {
                                final r = Map<String, dynamic>.from(_rooms[i] as Map);
                                final host = r['hostId'] is Map ? '${r['hostId']['name']}' : '';
                                final seats = (r['seats'] as List?) ?? [];
                                final taken = seats.where((s) => s['userId'] != null).length;
                                return Card(
                                  color: const Color(0x22FFFFFF),
                                  child: ListTile(
                                    onTap: () => _openRoom(r),
                                    leading: const CircleAvatar(
                                      backgroundColor: Color(0xFF7E57C2),
                                      child: Icon(Icons.mic, color: Colors.white),
                                    ),
                                    title: Text('${r['title']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                    subtitle: Text('হোস্ট: $host • ${r['roomCode']}',
                                        style: const TextStyle(color: Colors.white60, fontSize: 12)),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (r['hasPassword'] == true) const Icon(Icons.lock, color: Colors.white54, size: 16),
                                        const SizedBox(width: 6),
                                        Text('$taken/${r['maxSeats']}', style: const TextStyle(color: Color(0xFF29D2F2))),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
        ),
      ],
    );
  }

  Widget _buildRoom() {
    final seats = (_room!['seats'] as List?) ?? [];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${_room!['title']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    Text('Room ID: ${_room!['roomCode']}', style: const TextStyle(color: Colors.white60, fontSize: 12)),
                  ],
                ),
              ),
              if (_isHost)
                IconButton(
                  tooltip: 'রুম বন্ধ করুন',
                  onPressed: _closeRoom,
                  icon: const Icon(Icons.power_settings_new, color: Colors.redAccent),
                ),
              TextButton(
                onPressed: _leave,
                child: const Text('বের হোন', style: TextStyle(color: Color(0xFF29D2F2))),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: seats.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 14,
              crossAxisSpacing: 10,
              childAspectRatio: 0.85,
            ),
            itemBuilder: (context, index) {
              final seat = seats[index] as Map;
              final u = seat['userId'];
              final occupied = u != null;
              final locked = seat['isLocked'] == true;
              final muted = seat['isMuted'] == true;
              final name = occupied ? (u is Map ? '${u['name']}' : '...') : 'Empty';
              return GestureDetector(
                onTap: () => _tapSeat(index, seat),
                child: Column(
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: occupied ? const Color(0xFF7E57C2) : const Color(0x26FFFFFF),
                          child: locked
                              ? const Icon(Icons.lock, color: Colors.white54)
                              : occupied
                                  ? const Icon(Icons.person, color: Colors.white, size: 30)
                                  : const Icon(Icons.mic_none, color: Colors.white54),
                        ),
                        if (occupied && muted)
                          const Positioned(
                            right: 0,
                            bottom: 0,
                            child: CircleAvatar(
                              radius: 10,
                              backgroundColor: Colors.red,
                              child: Icon(Icons.mic_off, size: 12, color: Colors.white),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(name,
                        style: const TextStyle(color: Colors.white70, fontSize: 11), overflow: TextOverflow.ellipsis),
                  ],
                ),
              );
            },
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: _messages.length,
            itemBuilder: (context, index) {
              final msg = _messages[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: const Color(0x22FFFFFF), borderRadius: BorderRadius.circular(12)),
                child: RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: '${msg['sender']}: ',
                        style: const TextStyle(color: Color(0xFF29D2F2), fontWeight: FontWeight.bold),
                      ),
                      TextSpan(text: msg['text'], style: const TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _msgController,
                  style: const TextStyle(color: Colors.white),
                  maxLength: 300,
                  buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                  decoration: InputDecoration(
                    hintText: 'কিছু লিখুন...',
                    hintStyle: const TextStyle(color: Colors.white54),
                    filled: true,
                    fillColor: const Color(0x26FFFFFF),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none),
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(onPressed: _sendMessage, icon: const Icon(Icons.send, color: Color(0xFF29D2F2))),
              IconButton(
                onPressed: _toggleMic,
                style: IconButton.styleFrom(
                  backgroundColor: _isMicOn ? const Color(0xFF29D2F2) : const Color(0x33FFFFFF),
                ),
                icon: Icon(_isMicOn ? Icons.mic : Icons.mic_off, color: Colors.white),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: _openGiftSheet,
                style: IconButton.styleFrom(backgroundColor: const Color(0xFFFF7043)),
                icon: const Icon(Icons.card_giftcard, color: Colors.white),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
