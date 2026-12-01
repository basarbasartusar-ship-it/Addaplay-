import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'whos_the_spy_screen.dart';
import 'oh_my_card_screen.dart';
import 'guess_my_drawing_screen.dart';
import 'bingo_screen.dart';
import 'wallet_recharge_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<dynamic>> _exploreFuture;

  @override
  void initState() {
    super.initState();
    _exploreFuture = ApiService.explore();
    ApiService.refreshMe().catchError((_) {});
  }

  Future<void> _onGiftTap() async {
    if (!ApiService.hasWon.value) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('প্রথম জয়ের গিফট প্যাক: প্রথম গেম জিতলেই ৫০০ কয়েন ফ্রি! আগে একটা গেম জিতুন।')),
      );
      return;
    }
    try {
      final msg = await ApiService.claimFirstWinGift();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  String _statusLabel(String? s) {
    switch (s) {
      case 'in_voice':
        return 'In Voice';
      case 'in_game':
        return 'In Game Room';
      case 'online':
        return 'Online';
      default:
        return 'Offline';
    }
  }

  Widget _exploreSection() {
    return FutureBuilder<List<dynamic>>(
      future: _exploreFuture,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
        }
        if (snap.hasError) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('ইউজার লিস্ট লোড করা যায়নি'),
          );
        }
        final users = snap.data ?? [];
        if (users.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('কাছাকাছি এখনো কেউ নেই। বন্ধুদের ইনভাইট করুন!'),
          );
        }
        return Column(
          children: users.map((u) {
            return _exploreUserTile(
              '${u['name']}',
              '${u['bio'] ?? ''}',
              _statusLabel(u['liveStatus'] as String?),
              u['gender'] == 'female',
            );
          }).toList(),
        );
      },
    );
  }

  void _openGame(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  void _comingSoon(String name) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$name গেমটি পরের আপডেটে যুক্ত হবে!'), duration: const Duration(seconds: 1)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        CustomScrollView(
          slivers: [
            // ১. টপ হেডার + কয়েন + ইভেন্টস + Ranking/Tasks/Friends
            SliverToBoxAdapter(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFDDE3FF), Colors.white],
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(16, 48, 16, 16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const CircleAvatar(
                              radius: 22,
                              backgroundColor: Color(0xFF5C6BC0),
                              child: Icon(Icons.person, color: Colors.white),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6)],
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.monetization_on, color: Color(0xFFFFB300), size: 20),
                                  const SizedBox(width: 6),
                                  ValueListenableBuilder<Map<String, dynamic>?>(
                                    valueListenable: ApiService.user,
                                    builder: (_, u, __) => Text(
                                      '${u?['coins'] ?? 0}',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  GestureDetector(
                                    onTap: () => _openGame(const WalletRechargeScreen()),
                                    child: const Icon(Icons.add_circle, color: Color(0xFFFF7043), size: 20),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Column(
                          children: [
                            const Icon(Icons.star_rounded, color: Color(0xFF29D2F2), size: 30),
                            Text('Events', style: TextStyle(fontSize: 11, color: Colors.grey.shade700)),
                          ],
                        )
                      ],
                    ),
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _quickActionItem('Ranking', Icons.emoji_events, const Color(0xFFAB47BC), hasCrown: true),
                        _quickActionItem('Tasks', Icons.assignment_turned_in, const Color(0xFF29B6F6)),
                        _quickActionItem('Friends', Icons.group, const Color(0xFF26A69A)),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // ২. Games সেকশন ও Recently Played
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Games', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.meeting_room_outlined, size: 18),
                              SizedBox(width: 5),
                              Text('Game Room', style: TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Recently played
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          Text('Recently played :  ', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                          _recentChip("Liar's Party", Icons.style, Colors.brown, () => _comingSoon("Liar's Party")),
                          _recentChip('Bingo', Icons.grid_on, Colors.deepPurple, () => _openGame(const BingoScreen())),
                          _recentChip('Oh My Card', Icons.view_carousel, Colors.lightGreen, () => _openGame(const OhMyCardScreen())),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ৩. বড় ব্যানার গেম
                    _wideGameBanner(
                      title: "Who's the Spy",
                      colors: const [Color(0xFF42B2FC), Color(0xFF1E88E5)],
                      icon: Icons.visibility_off_rounded,
                      isHot: true,
                      onTap: () => _openGame(const WhosTheSpyScreen()),
                    ),
                    const SizedBox(height: 12),
                    _wideGameBanner(
                      title: 'Space Werewolf',
                      colors: const [Color(0xFF7E57C2), Color(0xFF512DA8)],
                      icon: Icons.rocket_launch_rounded,
                      isHot: true,
                      onTap: () => _comingSoon('Space Werewolf'),
                    ),
                    const SizedBox(height: 12),

                    // ৪. ২-কলাম গেম কার্ড গ্রিড
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.85,
                      children: [
                        _smallGameCard("Trickster's\nCafe", const [Color(0xFF8D5524), Color(0xFF5D3A1A)], Icons.style, false, () => _comingSoon("Trickster's Cafe")),
                        _smallGameCard('Mic Grab', const [Color(0xFFF06292), Color(0xFFD81B60)], Icons.mic, true, () => _comingSoon('Mic Grab')),
                        _smallGameCard('Hide And\nSeek', const [Color(0xFF26C6DA), Color(0xFF0097A7)], Icons.directions_run, false, () => _comingSoon('Hide And Seek')),
                        _smallGameCard('Oh My\nCard', const [Color(0xFF9CCC65), Color(0xFF689F38)], Icons.filter_none, false, () => _openGame(const OhMyCardScreen())),
                        _smallGameCard('Jackaroo', const [Color(0xFFFFCA28), Color(0xFFF57F17)], Icons.casino, false, () => _comingSoon('Jackaroo')),
                        _smallGameCard('Guess My\nDrawing', const [Color(0xFF66BB6A), Color(0xFF2E7D32)], Icons.brush, false, () => _openGame(const GuessMyDrawingScreen())),
                        _smallGameCard('Carrom', const [Color(0xFF64B5F6), Color(0xFF1976D2)], Icons.album, false, () => _comingSoon('Carrom')),
                        _smallGameCard('Bingo', const [Color(0xFF9575CD), Color(0xFF5E35B1)], Icons.grid_view_rounded, true, () => _openGame(const BingoScreen())),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // ৫. Explore সেকশন
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Explore', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                        Text('Enable GPS to explore more >', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _exploreSection(),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
          ],
        ),

        // ৬. ডান পাশে নিচে ভাসমান "প্রথম জয়ের গিফট প্যাক" (একবার ক্লেইম করলে আর দেখা যায় না)
        Positioned(
          right: 12,
          bottom: 16,
          child: ValueListenableBuilder<Map<String, dynamic>?>(
            valueListenable: ApiService.user,
            builder: (context, u, _) {
              if (u == null || u['firstWinGiftClaimed'] == true) return const SizedBox.shrink();
              return GestureDetector(
                onTap: _onGiftTap,
                child: Column(
                  children: [
                    const Icon(Icons.card_giftcard_rounded, color: Color(0xFFFF7043), size: 42),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE53935),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'প্রথম জয়ের\nগিফট প্যাক',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _quickActionItem(String label, IconData icon, Color borderColor, {bool hasCrown = false}) {
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: borderColor, width: 3),
                boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6)],
              ),
              child: Icon(icon, color: borderColor, size: 28),
            ),
            if (hasCrown)
              const Positioned(
                top: -10,
                left: 0,
                child: Icon(Icons.workspace_premium, color: Color(0xFFFFB300), size: 24),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _recentChip(String title, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _wideGameBanner({
    required String title,
    required List<Color> colors,
    required IconData icon,
    required VoidCallback onTap,
    bool isHot = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: 82,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: colors),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE6C27A), width: 2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                Icon(icon, color: const Color(0xCCFFFFFF), size: 46),
              ],
            ),
          ),
          if (isHot) _hotBadge(),
        ],
      ),
    );
  }

  Widget _smallGameCard(String title, List<Color> colors, IconData icon, bool isHot, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: colors),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE6C27A), width: 2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold, height: 1.2),
                  ),
                ),
                Icon(icon, color: const Color(0xCCFFFFFF), size: 36),
              ],
            ),
          ),
          if (isHot) _hotBadge(),
        ],
      ),
    );
  }

  Widget _hotBadge() {
    return Positioned(
      top: -6,
      left: 8,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: const Color(0xFFFBC02D),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Text('HOT', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF5D4037))),
      ),
    );
  }

  Widget _exploreUserTile(String name, String bio, String status, bool isFemale) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const CircleAvatar(radius: 26, backgroundColor: Color(0xFFCFD8DC), child: Icon(Icons.person)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(width: 4),
                    Icon(isFemale ? Icons.female : Icons.male,
                        size: 16, color: isFemale ? Colors.pink : Colors.blue),
                  ],
                ),
                Text(bio, style: TextStyle(color: Colors.grey.shade600, fontSize: 12), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F8F5),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(Icons.graphic_eq, size: 16, color: Color(0xFF1ABC9C)),
                const SizedBox(width: 4),
                Text(status, style: const TextStyle(color: Color(0xFF1ABC9C), fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
