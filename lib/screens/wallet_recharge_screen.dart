import 'package:flutter/material.dart';
import '../config.dart';
import '../services/api_service.dart';

class WalletRechargeScreen extends StatefulWidget {
  const WalletRechargeScreen({super.key});

  @override
  State<WalletRechargeScreen> createState() => _WalletRechargeScreenState();
}

class _WalletRechargeScreenState extends State<WalletRechargeScreen> {
  String _selectedMethod = 'bKash';
  String _selectedPackage = 'p50';
  final _trxController = TextEditingController();
  bool _submitting = false;

  // প্যাকেজ আইডি সার্ভারের সাথে মিলতে হবে; দাম/কয়েন সার্ভার নিজে ঠিক করে
  final List<Map<String, dynamic>> _packages = const [
    {'id': 'p50', 'coins': 500, 'bdt': 50},
    {'id': 'p100', 'coins': 1200, 'bdt': 100},
    {'id': 'p250', 'coins': 3500, 'bdt': 250},
    {'id': 'p500', 'coins': 8000, 'bdt': 500},
  ];

  Map<String, dynamic> get _selected => _packages.firstWhere((p) => p['id'] == _selectedPackage);

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _submitRecharge() async {
    final trx = _trxController.text.trim();
    if (trx.isEmpty) {
      _snack('অনুগ্রহ করে TrxID (ট্রানজেকশন আইডি) লিখুন');
      return;
    }

    setState(() => _submitting = true);
    try {
      final msg = await ApiService.rechargeRequest(_selectedPackage, _selectedMethod, trx);
      if (!mounted) return;
      _trxController.clear();
      _snack(msg);
    } on ApiException catch (e) {
      if (mounted) _snack(e.message);
    } catch (_) {
      if (mounted) _snack('রিকোয়েস্ট পাঠানো যায়নি, আবার চেষ্টা করুন');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  void dispose() {
    _trxController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sel = _selected;
    return Scaffold(
      appBar: AppBar(title: const Text('কয়েন রিচার্জ (Wallet)')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('১. প্যাকেজ বেছে নিন:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _packages.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.1,
              ),
              itemBuilder: (_, i) {
                final pkg = _packages[i];
                final selected = _selectedPackage == pkg['id'];
                return GestureDetector(
                  onTap: () => setState(() => _selectedPackage = pkg['id'] as String),
                  child: Container(
                    decoration: BoxDecoration(
                      color: selected ? const Color(0xFFE0F7FA) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? const Color(0xFF29D2F2) : Colors.grey.shade300,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('🪙 ${pkg['coins']} Coins',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text('৳ ${pkg['bdt']} টাকা', style: TextStyle(color: Colors.grey.shade700)),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            const Text('২. পেমেন্ট মাধ্যম নির্বাচন করুন:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Row(
              children: [
                ChoiceChip(
                  label: const Text('bKash'),
                  selected: _selectedMethod == 'bKash',
                  onSelected: (_) => setState(() => _selectedMethod = 'bKash'),
                ),
                const SizedBox(width: 12),
                ChoiceChip(
                  label: const Text('Nagad'),
                  selected: _selectedMethod == 'Nagad',
                  onSelected: (_) => setState(() => _selectedMethod = 'Nagad'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '৩. $_selectedMethod অ্যাপ থেকে $kPayNumber নম্বরে ৳${sel['bdt']} Send Money করুন, '
                'তারপর নিচে TrxID লিখে সাবমিট করুন। যাচাই হলে ${sel['coins']} কয়েন যোগ হবে।',
                style: const TextStyle(fontSize: 13),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _trxController,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: '$_selectedMethod ট্রানজেকশন আইডি (TrxID)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submitRecharge,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF29D2F2),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: _submitting
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('রিচার্জ সাবমিট করুন', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
