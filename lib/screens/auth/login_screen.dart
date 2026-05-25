import '../../utils/responsive_utils.dart';
import 'package:flutter/material.dart';
import '../../config/app_config.dart';
import 'package:animate_do/animate_do.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart'; // Keep this as AuthService is used
import '../home_screen.dart'; // Keep this as HomeScreen is used
import 'onboarding_screen.dart';
import 'signup_screen.dart';
import 'forgot_password_screen.dart';
import 'verify_email_screen.dart';
import '../../utils/page_transitions.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../disclaimer_screen.dart';
import '../../widgets/app_logo.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../widgets/pwa_install_dialog.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isPasswordVisible = false;

  @override
  void initState() {
    super.initState();
    // Added PWA Install Prompt Logic so it shows before login
    if (kIsWeb) {
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) PwaInstallDialog.showIfNeeded(context);
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      return; 
    }

    final success = await authService.signInWithEmail(email, password);
    if (success && mounted) {
      bool isVerified = await authService.isEmailVerified();
      if (!isVerified) {
        Navigator.of(context).pushReplacement(SlideUpRoute(page: const VerifyEmailScreen()));
        return;
      }

      if (!authService.isActive) {
         // Account is deactivated - Ask to reactivate
         bool? reactivate = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => AlertDialog(
               title: const Text('Welcome Back!'),
               content: const Text(
                 'Your account is currently deactivated. Would you like to reactivate it and continue?'
               ),
               actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('No, keep deactivated', style: TextStyle(color: Colors.grey)),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Yes, Reactivate'),
                  ),
               ],
            ),
         );
         
         if (reactivate == true) {
            await authService.reactivateAccount();
            // Proceed to home...
         } else {
            // Sign out and stay here
            await authService.signOut();
            return;
         }
      }

      if (!authService.isOnboarded) {
        Navigator.of(context).pushReplacement(SlideUpRoute(page: const OnboardingScreen()));
      } else {
        final prefs = await SharedPreferences.getInstance();
        final disclaimerAccepted = prefs.getBool('disclaimer_accepted') ?? false;
        if (!disclaimerAccepted) {
           Navigator.of(context).pushReplacement(SlideUpRoute(page: const DisclaimerScreen()));
        } else {
           Navigator.of(context).pushReplacement(SlideUpRoute(page: const HomeScreen()));
        }
      }
    }
  }
  
  void _handleGoogleLogin() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final success = await authService.signInWithGoogle();
    
    if (success && mounted) {
      bool isVerified = await authService.isEmailVerified();
      if (!isVerified) {
        Navigator.of(context).pushReplacement(SlideUpRoute(page: const VerifyEmailScreen()));
        return;
      }

      if (!authService.isActive) {
         // Account is deactivated - Ask to reactivate
         bool? reactivate = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => AlertDialog(
               title: const Text('Welcome Back!'),
               content: const Text(
                 'Your account is currently deactivated. Would you like to reactivate it and continue?'
               ),
               actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('No, keep deactivated', style: TextStyle(color: Colors.grey)),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Yes, Reactivate'),
                  ),
               ],
            ),
         );
         
         if (reactivate == true) {
            await authService.reactivateAccount();
            // Proceed to home...
         } else {
            // Sign out and stay here
            await authService.signOut();
            return;
         }
      }

      if (!authService.isOnboarded) {
         Navigator.of(context).pushReplacement(SlideUpRoute(page: const OnboardingScreen()));
      } else {
        final prefs = await SharedPreferences.getInstance();
        final disclaimerAccepted = prefs.getBool('disclaimer_accepted') ?? false;
        if (!disclaimerAccepted) {
           Navigator.of(context).pushReplacement(SlideUpRoute(page: const DisclaimerScreen()));
        } else {
           Navigator.of(context).pushReplacement(SlideUpRoute(page: const HomeScreen()));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final size = MediaQuery.of(context).size;
    final authService = Provider.of<AuthService>(context);


    // Calculate header height - 35% of screen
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
                    height: headerHeight - 30, // Adjust for visual balance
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
                            child: const AppLogo(size: 56),
                          ),
                        ),
                        const SizedBox(height: 16),
                        FadeInDown(
                          delay: const Duration(milliseconds: 200),
                          duration: const Duration(milliseconds: 800),
                          child: const Text(
                            'MediPackages',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        FadeInDown(
                          delay: const Duration(milliseconds: 400),
                          duration: const Duration(milliseconds: 800),
                          child: Column(
                            children: [
                              Text(
                                'Browse & search government scheme packages',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white.withValues(alpha: 0.6),
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Developed by ${AppConfig.institutionName}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white.withValues(alpha: 0.4),
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                        ),

                      ],
                    ),
                  ),

                  // Card Content
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    child: FadeInUp(
                      duration: const Duration(milliseconds: 800),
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
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Welcome Back',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: theme.textTheme.bodyLarge?.color,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Sign in to continue',
                              style: TextStyle(
                                fontSize: 13,
                                color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Google Sign In (FIRST)
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton.icon(
                                onPressed: authService.isLoading ? null : _handleGoogleLogin,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                                  foregroundColor: theme.textTheme.bodyLarge?.color,
                                  side: BorderSide(color: theme.dividerColor),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  elevation: 1,
                                ),
                                icon: Image.network('https://upload.wikimedia.org/wikipedia/commons/thumb/c/c1/Google_%22G%22_logo.svg/1200px-Google_%22G%22_logo.svg.png', height: 24,
                                  errorBuilder: (context, error, stackTrace) => const Icon(Icons.g_mobiledata, size: 30, color: Colors.blue),
                                ), 
                                label: const Text('Continue with Google', style: TextStyle(fontWeight: FontWeight.w600)),
                              ),
                            ),

                            const SizedBox(height: 24),
                            
                            Row(
                              children: [
                                Expanded(child: Divider(color: theme.dividerColor)),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  child: Text('OR', style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.5), fontSize: 12)),
                                ),
                                Expanded(child: Divider(color: theme.dividerColor)),
                              ],
                            ),
                            
                            const SizedBox(height: 24),

                            // Email Field
                            TextField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                              decoration: InputDecoration(
                                prefixIcon: Icon(Icons.mail_outline, color: theme.iconTheme.color),
                                hintText: 'Email',
                                filled: true,
                                fillColor: theme.inputDecorationTheme.fillColor,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: theme.colorScheme.primary, width: 1.5),
                                ),
                                contentPadding: const EdgeInsets.symmetric(vertical: 16),
                                hintStyle: theme.inputDecorationTheme.hintStyle,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Password Field
                            TextField(
                              controller: _passwordController,
                              obscureText: !_isPasswordVisible,
                              style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                              decoration: InputDecoration(
                                prefixIcon: Icon(Icons.lock_outline, color: theme.iconTheme.color),
                                suffixIcon: IconButton(
                                  icon: Icon(_isPasswordVisible ? Icons.visibility : Icons.visibility_off, color: theme.iconTheme.color),
                                  onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
                                ),
                                hintText: 'Password',
                                filled: true,
                                fillColor: theme.inputDecorationTheme.fillColor,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: theme.colorScheme.primary, width: 1.5),
                                ),
                                contentPadding: const EdgeInsets.symmetric(vertical: 16),
                                hintStyle: theme.inputDecorationTheme.hintStyle,
                              ),
                            ),

                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () {
                                   Navigator.push(context, SlideUpRoute(page: const ForgotPasswordScreen()));
                                },
                                child: Text('Forgot Password?', style: TextStyle(color: theme.colorScheme.primary, fontSize: 12, fontWeight: FontWeight.bold)),
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Sign In Button
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                onPressed: authService.isLoading ? null : _handleLogin,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: theme.colorScheme.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  elevation: 2,
                                ),
                                child: authService.isLoading 
                                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                  : const Text('Sign In', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                              ),
                            ),

                            if (authService.error != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 16.0),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.error.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: theme.colorScheme.error.withValues(alpha: 0.3)),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.error_outline, size: 20, color: theme.colorScheme.error),
                                      const SizedBox(width: 8),
                                      Expanded(child: Text(authService.error!, style: TextStyle(color: theme.colorScheme.error, fontSize: 13))),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  
                  // Bottom Text
                  const SizedBox(height: 32),
                  FadeInUp(
                    delay: const Duration(milliseconds: 200),
                     child: Row(
                       mainAxisAlignment: MainAxisAlignment.center,
                       children: [
                         Text("Don't have an account?", style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7))),
                         TextButton(
                           onPressed: () {
                             Navigator.push(context, SlideUpRoute(page: const SignupScreen()));
                           },
                           child: Text('Sign Up', style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
                         ),
                       ],
                     ),
                  ),
                  const SizedBox(height: 30), // Padding for bottom safety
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
