import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'main_navigation.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isRegister = false;
  bool _isLoading = false;
  String _gender = 'male';

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final pass = _passwordController.text;

    if (phone.isEmpty || pass.isEmpty || (_isRegister && name.isEmpty)) {
      _snack(_isRegister ? 'নাম, ফোন নম্বর ও পাসওয়ার্ড দিন' : 'ফোন নম্বর ও পাসওয়ার্ড দিন');
      return;
    }
    if (_isRegister && pass.length < 6) {
      _snack('পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে');
      return;
    }

    setState(() => _isLoading = true);
    try {
      if (_isRegister) {
        await ApiService.register(name, phone, pass, _gender);
      } else {
        await ApiService.login(phone, pass);
      }
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainNavigation()));
    } on ApiException catch (e) {
      if (mounted) _snack(e.message);
    } catch (_) {
      if (mounted) _snack('কিছু একটা সমস্যা হয়েছে');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  InputDecoration _dec(String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF42B2FC), Color(0xFF7E57C2)],
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Center(
          child: SingleChildScrollView(
            child: Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              elevation: 8,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.sports_esports_rounded, size: 64, color: Color(0xFF29D2F2)),
                    const SizedBox(height: 8),
                    const Text('AddaPlay',
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF2B2D42))),
                    const Text('খেলুন, কথা বলুন, নতুন বন্ধু বানান', style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 24),
                    if (_isRegister) ...[
                      TextField(controller: _nameController, decoration: _dec('আপনার নাম', Icons.person_outline)),
                      const SizedBox(height: 16),
                    ],
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: _dec('ফোন নম্বর', Icons.phone_android),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: _dec('পাসওয়ার্ড', Icons.lock_outline),
                      onSubmitted: (_) => _isLoading ? null : _submit(),
                    ),
                    if (_isRegister) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Text('লিঙ্গ: '),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('ছেলে'),
                            selected: _gender == 'male',
                            onSelected: (_) => setState(() => _gender = 'male'),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('মেয়ে'),
                            selected: _gender == 'female',
                            onSelected: (_) => setState(() => _gender = 'female'),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('অন্যান্য'),
                            selected: _gender == 'other',
                            onSelected: (_) => setState(() => _gender = 'other'),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF29D2F2),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(color: Colors.white)
                            : Text(_isRegister ? 'অ্যাকাউন্ট খুলুন' : 'লগইন করুন',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _isLoading ? null : () => setState(() => _isRegister = !_isRegister),
                      child: Text(_isRegister ? 'আগে থেকেই অ্যাকাউন্ট আছে? লগইন করুন' : 'নতুন? অ্যাকাউন্ট খুলুন'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
