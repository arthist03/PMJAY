import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:animate_do/animate_do.dart';
import '../utils/page_transitions.dart';
import '../widgets/scale_button.dart';
import 'home_screen.dart';

class DisclaimerScreen extends StatefulWidget {
  const DisclaimerScreen({super.key});

  @override
  State<DisclaimerScreen> createState() => _DisclaimerScreenState();
}

class _DisclaimerScreenState extends State<DisclaimerScreen> {
  bool _isAccepted = false;

  Future<void> _completeDisclaimer() async {
    if (!_isAccepted) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('disclaimer_accepted', true);

    if (mounted) {
      // Clear all previous routes and go to Home
      Navigator.of(context).pushAndRemoveUntil(
        SlideUpRoute(page: const HomeScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FadeInDown(
                duration: const Duration(milliseconds: 600),
                child: Container(
                  height: 120,
                  width: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/aiims_logo.png',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.verified_user_rounded,
                        size: 64,
                        color: Color(0xFF0080FF),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              
              FadeInDown(
                delay: const Duration(milliseconds: 200),
                duration: const Duration(milliseconds: 600),
                child: const Text(
                  'Important Notice',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              const SizedBox(height: 32),

              FadeInUp(
                duration: const Duration(milliseconds: 800),
                child: Card(
                  elevation: 0,
                  color: const Color(0xFFF0F7FF), // Blue tint
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: const Color(0xFF0080FF).withOpacity(0.1)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: const Text(
                      "This application has not yet been officially released. All searched data remains strictly confidential within your system and is not shared externally. All information is securely stored within the institute. The app is developed exclusively to streamline clinical workflows. No data leaves the institution’s servers. In particular, we do not collect, store, or share any type of patient data.",
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.5,
                        color: Color(0xFF334155),
                      ),
                      textAlign: TextAlign.justify,
                    ),
                  ),
                ),
              ),
              
              const Spacer(),

              FadeInUp(
                delay: const Duration(milliseconds: 400),
                duration: const Duration(milliseconds: 600),
                child: Column(
                  children: [
                    CheckboxListTile(
                      value: _isAccepted,
                      onChanged: (val) => setState(() => _isAccepted = val ?? false),
                      activeColor: const Color(0xFF0080FF),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        "I have read and understood the above",
                        style: TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    ScaleButton(
                      onTap: _isAccepted ? () => _completeDisclaimer() : null,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: _isAccepted ? const Color(0xFF0080FF) : Colors.grey[400],
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: _isAccepted 
                              ? [BoxShadow(color: const Color(0xFF0080FF).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))]
                              : [],
                        ),
                        child: const Text(
                          'I Understand',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
