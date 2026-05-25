import '../utils/responsive_utils.dart';
import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import 'package:provider/provider.dart';
import '../../services/feedback_service.dart';
import '../../widgets/scale_button.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  double _easeOfUse = 0;
  double _dataAccuracy = 0;
  double _appSpeed = 0;

  final TextEditingController _improvementController = TextEditingController();
  final TextEditingController _otherController = TextEditingController();

  bool _isSubmitting = false;
  bool _showSuccess = false;

  bool get _isValid =>
      _easeOfUse > 0 &&
      _dataAccuracy > 0 &&
      _appSpeed > 0 &&
      _improvementController.text.trim().length >= 10;

  @override
  void dispose() {
    _improvementController.dispose();
    _otherController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_isValid) return;

    setState(() => _isSubmitting = true);

    try {
      final service = context.read<FeedbackService>();
      await service.submitFeedback(
        context: context,
        easeOfUseRating: _easeOfUse,
        dataAccuracyRating: _dataAccuracy,
        appSpeedRating: _appSpeed,
        improvement: _improvementController.text.trim(),
        other: _otherController.text.trim(),
      );

      // Show Success Animation
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _showSuccess = true;
        });

        // Auto-close after delay
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) {
            Navigator.of(context).pop();
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_showSuccess) return _buildSuccessView();

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // PopScope ensures user cannot go back without submitting
    return PopScope(
      canPop: false, 
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text('Your Feedback Matters', style: TextStyle(color: theme.colorScheme.onSurface)),
          centerTitle: true,
          backgroundColor: theme.scaffoldBackgroundColor,
          elevation: 0,
          automaticallyImplyLeading: false, // Hides back button
        ),
        body: ResponsiveContent(
          child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              Text(
                'Help us improve your experience.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6)
                ),
              ),
              const SizedBox(height: 32),

              _buildRatingSection(
                '1. How easy is the app to use?',
                _easeOfUse,
                (val) => setState(() => _easeOfUse = val),
                 theme,
              ),
              const SizedBox(height: 24),

              _buildRatingSection(
                '2. How accurate is the data?',
                _dataAccuracy,
                (val) => setState(() => _dataAccuracy = val),
                theme,
              ),
              const SizedBox(height: 24),

              _buildRatingSection(
                '3. How fast is the app speed?',
                _appSpeed,
                (val) => setState(() => _appSpeed = val),
                theme,
              ),
              const SizedBox(height: 32),

              Text(
                'What should we improve? *',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _improvementController,
                maxLines: 3,
                style: TextStyle(color: theme.colorScheme.onSurface),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Tell us specifically what can be better...',
                  hintStyle: TextStyle(color: theme.hintColor),
                  filled: true,
                  fillColor: theme.cardColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: theme.dividerColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: theme.dividerColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: theme.colorScheme.primary),
                  ),
                  errorText: (_improvementController.text.isNotEmpty &&
                          _improvementController.text.trim().length < 10)
                      ? 'Please enter at least 10 characters'
                      : null,
                ),
              ),
              const SizedBox(height: 24),

              Text(
                'Any other feedback? (Optional)',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _otherController,
                maxLines: 2,
                style: TextStyle(color: theme.colorScheme.onSurface),
                decoration: InputDecoration(
                  hintText: 'Anything else on your mind?',
                  hintStyle: TextStyle(color: theme.hintColor),
                  filled: true,
                  fillColor: theme.cardColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: theme.dividerColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: theme.dividerColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: theme.colorScheme.primary),
                  ),
                ),
              ),

              const SizedBox(height: 40),

              Center(
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ScaleButton(
                    onTap: () {
                      if (_isValid && !_isSubmitting) _submit();
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: _isValid ? theme.colorScheme.primary : theme.disabledColor,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: _isValid
                            ? [
                                BoxShadow(
                                  color: theme.colorScheme.primary.withValues(alpha: 0.3),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                )
                              ]
                            : [],
                      ),
                      alignment: Alignment.center,
                      child: _isSubmitting
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(
                              'Submit Feedback',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: _isValid ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface.withValues(alpha: 0.5),
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
      ),
    );
  }

  Widget _buildRatingSection(String question, double currentRating, Function(double) onChanged, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(question, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(5, (index) {
            final starValue = index + 1.0;
            final isSelected = starValue <= currentRating;
            return GestureDetector(
              onTap: () => onChanged(starValue),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(8),
                child: Icon(
                  isSelected ? Icons.star : Icons.star_border,
                  size: 36,
                  color: isSelected ? const Color(0xFFFFA600) : theme.disabledColor,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildSuccessView() {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElasticIn(child: const Icon(Icons.check_circle, color: Colors.green, size: 100)),
            const SizedBox(height: 24),
            FadeInUp(
              child: Text('Thank You!', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 12),
            FadeInUp(
              delay: const Duration(milliseconds: 200),
              child: Text(
                'Your feedback helps us grow.', 
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).hintColor)
              ),
            ),
          ],
        ),
      ),
    );
  }
}
