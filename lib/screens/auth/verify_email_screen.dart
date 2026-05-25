import '../../utils/responsive_utils.dart';
import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../../services/auth_service.dart';
import 'onboarding_screen.dart';
import '../../utils/page_transitions.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _isVerified = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _checkVerification();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _checkVerification() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    
    // Check periodically
    _timer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      bool verified = await authService.isEmailVerified();
      if (verified && mounted) {
        timer.cancel();
        setState(() => _isVerified = true);
        
        // Navigate after a short delay to show success
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) {
            Navigator.of(context).pushReplacement(SlideUpRoute(page: const OnboardingScreen()));
          }
        });
      }
    });
  }
  
  void _resendEmail() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    await authService.resendVerificationEmail();
    
    if (mounted) {
      if (authService.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(authService.error!)));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Verification email resent! Check your inbox.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;

    final headerHeight = size.height * 0.35;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Fixed Blue Header Background
          Container(
            height: headerHeight,
            width: double.infinity,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
            ),
          ),

          // Scrollable Content
          SafeArea(
            child: ResponsiveContent(
              child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                children: [
                  // Top Header Content (Icons & Text)
                  SizedBox(
                    height: headerHeight - 30,
                    width: double.infinity,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        FadeInDown(
                          duration: const Duration(milliseconds: 800),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.mark_email_unread_outlined, size: 48, color: Colors.white),
                          ),
                        ),
                        const SizedBox(height: 16),
                        FadeInDown(
                          delay: const Duration(milliseconds: 200),
                          duration: const Duration(milliseconds: 800),
                          child: const Text(
                            'Verify Email',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Card Content
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    child: FadeInUp(
                      duration: const Duration(milliseconds: 1000), // Smoother animation
                      delay: const Duration(milliseconds: 300),
                      child: Container(
                        decoration: BoxDecoration(
                          color: theme.cardTheme.color,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(32), // Increased padding
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            if (_isVerified)
                               Column(
                                 children: [
                                   ZoomIn(
                                     duration: const Duration(milliseconds: 600),
                                     child: Icon(Icons.check_circle, size: 80, color: theme.colorScheme.primary),
                                   ),
                                   const SizedBox(height: 24),
                                   Text(
                                    'Email Verified! 🎉',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: theme.textTheme.bodyLarge?.color,
                                    ),
                                  ),
                                  const SizedBox(height: 32),
                                  const CircularProgressIndicator(),
                                 ]
                               )
                            else
                               Column(
                                 children: [
                                   Text(
                                    'Check your inbox',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: theme.textTheme.bodyLarge?.color,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'We have sent a verification email to your address. Please click the link to verify your account.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 15,
                                      height: 1.5,
                                      color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
                                    ),
                                  ),
                                  
                                  const SizedBox(height: 24),
                                  
                                  // Highlighted Spam Folder Instruction
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.orange.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.info_outline, color: Colors.orange),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            "Don't see it? Please check your spam or junk folder.",
                                            style: TextStyle(
                                              color: Colors.orange.shade800,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  const SizedBox(height: 32),
                                  const CircularProgressIndicator(),
                                  const SizedBox(height: 32),
                                  
                                  OutlinedButton.icon(
                                    onPressed: _resendEmail,
                                    icon: const Icon(Icons.refresh),
                                    label: const Text("Resend Email"),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                                    ),
                                  ),
                                 ]
                               )
                          ],
                        ),
                      ),
                    ),
                  ),
                  
                  // Bottom options
                  const SizedBox(height: 32),
                  FadeInUp(
                    delay: const Duration(milliseconds: 200),
                     child: TextButton(
                       onPressed: () async {
                         final authService = Provider.of<AuthService>(context, listen: false);
                         await authService.signOut();
                         if (mounted) {
                           Navigator.pop(context); // Go back to Signup/Login
                         }
                       },
                       child: Text('Cancel', style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7))),
                     ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
