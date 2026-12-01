import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'login_screen.dart';
import 'wallet_recharge_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      await ApiService.refreshMe();
    } catch (_) {}
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              ValueListenableBuilder<Map<String, dynamic>?>(
                valueListenable: ApiService.user,
                builder: (context, u, _) {
                  final friends = (u?['friends'] is List) ? (u!['friends'] as List).length : 0;
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [Color(0xFF42B2FC), Color(0xFF7E57C2)]),
                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
                    ),
                    child: Column(
                      children: [
                        const CircleAvatar(
                          radius: 42,
                          backgroundColor: Colors.white,
                          child: Icon(Icons.person, size: 48, color: Color(0xFF7E57C2)),
                        ),
                        const SizedBox(height: 10),
                        Text('${u?['name'] ?? '...'}',
                            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                        Text('UID: ${u?['uid'] ?? '-'} • VIP ${u?['vipLevel'] ?? 0}',
                            style: const TextStyle(color: Colors.white70)),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _walletBox('Coins 🪙', '${u?['coins'] ?? 0}'),
                            _walletBox('Diamonds 💎', '${u?['diamonds'] ?? 0}'),
                            _walletBox('Friends 👥', '$friends'),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.account_balance_wallet, color: Color(0xFFFFB300)),
                title: const Text('কয়েন রিচার্জ করুন (bKash / Nagad)'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletRechargeScreen()));
                  _refresh();
                },
              ),
              const Divider(height: 1),
              const ListTile(
                leading: Icon(Icons.favorite, color: Colors.pink),
                title: Text('CP / Bestie কানেকশন'),
                subtitle: Text('শীঘ্রই আসছে'),
              ),
              const Divider(height: 1),
              const ListTile(
                leading: Icon(Icons.language, color: Color(0xFF29D2F2)),
                title: Text('অ্যাপের ভাষা'),
                subtitle: Text('বর্তমান: বাংলা (English শীঘ্রই আসছে)'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text('লগআউট করুন', style: TextStyle(color: Colors.red)),
                onTap: _logout,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _walletBox(String title, String value) {
    return Column(
      children: [
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        Text(title, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }
}
