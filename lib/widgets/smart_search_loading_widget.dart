import 'dart:async';
import 'package:flutter/material.dart';
import 'lottie_loader.dart';

class SmartSearchLoadingWidget extends StatefulWidget {
  final double size;
  final String? userQuery;
  const SmartSearchLoadingWidget({super.key, this.size = 150, this.userQuery});

  @override
  State<SmartSearchLoadingWidget> createState() => _SmartSearchLoadingWidgetState();
}

class _SmartSearchLoadingWidgetState extends State<SmartSearchLoadingWidget> {
  int _currentStepIndex = 0;
  late final List<String> _steps;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _initializeSteps();
    _startSequence();
  }

  void _initializeSteps() {
    String cleanTerm = (widget.userQuery ?? '').trim();
    
    // Remove age/gender/stay/hospital words from query for cleaner loading display
    cleanTerm = cleanTerm
        .replaceAll(RegExp(r'\b\d+\s*(?:yr|year|years|yo|yoa|yrs)\b', caseSensitive: false), '')
        .replaceAll(RegExp(r'\b(?:old|female|male|patient|icu|ward|stay|days|hospital|private|public|nabh|non-nabh|room|rent)\b', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+', caseSensitive: false), ' ')
        .trim();
        
    if (cleanTerm.isEmpty) {
      cleanTerm = 'clinical case';
    } else {
      // Capitalize words
      cleanTerm = cleanTerm.split(' ').map((word) {
        if (word.isEmpty) return '';
        return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
      }).join(' ');
    }

    _steps = [
      'Analyzing patient clinical history for $cleanTerm...',
      'Filtering package catalog for matches...',
      'Verifying age, gender & specialty criteria...',
      'Checking implant & stratification requirements...',
      'Applying clinical guidelines & validation rules...',
      'Optimizing final package recommendations...',
    ];
  }

  void _startSequence() {
    _timer = Timer.periodic(const Duration(milliseconds: 1400), (timer) {
      if (!mounted) return;
      setState(() {
        if (_currentStepIndex < _steps.length - 1) {
          _currentStepIndex++;
        } else {
          _timer?.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const accentColor = Color(0xFFF59E0B); // Premium Amber
    final cardBg = isDark ? const Color(0xFF0F172A) : Colors.white;
    final cardBorder = isDark 
        ? const Color(0xFFF59E0B).withValues(alpha: 0.15) 
        : const Color(0xFFF59E0B).withValues(alpha: 0.1);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Glowing pulsing outer ring around loader
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: widget.size + 40,
                  height: widget.size + 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accentColor.withValues(alpha: 0.04),
                  ),
                ),
                Container(
                  width: widget.size + 20,
                  height: widget.size + 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accentColor.withValues(alpha: 0.08),
                  ),
                ),
                LottieLoader(size: widget.size),
              ],
            ),
            const SizedBox(height: 24),
            
            // Neon pill badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.25),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    size: 12,
                    color: Color(0xFFF59E0B),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'AI CLINICAL ENGINE',
                    style: const TextStyle(
                      color: Color(0xFFF59E0B),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // Header Title
            Text(
              'Smart Scheme Selection',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
                letterSpacing: 0.2,
                fontSize: 22,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'AI is custom-building the best package combination',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: isDark ? Colors.white54 : const Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),

            // Step Checklist Timeline Card
            Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark 
                    ? const Color(0xFF0F172A).withValues(alpha: 0.7) 
                    : Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: cardBorder, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.04),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  )
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: List.generate(_steps.length, (index) {
                  final isDone = index < _currentStepIndex;
                  final isCurrent = index == _currentStepIndex;
                  final isPending = index > _currentStepIndex;
                  final isLast = index == _steps.length - 1;

                  Color itemColor;
                  Widget icon;
                  FontWeight weight;

                  if (isDone) {
                    itemColor = isDark ? Colors.white60 : const Color(0xFF475569);
                    icon = Container(
                      width: 22,
                      height: 22,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF10B981),
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                    );
                    weight = FontWeight.w500;
                  } else if (isCurrent) {
                    itemColor = accentColor;
                    icon = SizedBox(
                      width: 22,
                      height: 22,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                          ),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: accentColor,
                            ),
                          ),
                        ],
                      ),
                    );
                    weight = FontWeight.w700;
                  } else {
                    itemColor = isDark ? Colors.white24 : const Color(0xFFCBD5E1);
                    icon = Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                          width: 2,
                        ),
                      ),
                    );
                    weight = FontWeight.w400;
                  }

                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Left Connected Stepper Column
                        Column(
                          children: [
                            Container(
                              width: 2,
                              height: 6,
                              color: index == 0
                                  ? Colors.transparent
                                  : (index <= _currentStepIndex
                                      ? const Color(0xFF10B981)
                                      : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))),
                            ),
                            icon,
                            Expanded(
                              child: Container(
                                width: 2,
                                color: isLast
                                    ? Colors.transparent
                                    : (index < _currentStepIndex
                                        ? const Color(0xFF10B981)
                                        : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 16),
                        // Right Timeline Content Text
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 18.0),
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 300),
                              opacity: isPending ? 0.35 : 1.0,
                              child: AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 250),
                                style: TextStyle(
                                  color: itemColor,
                                  fontSize: 13.5,
                                  fontWeight: weight,
                                  fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
                                ),
                                child: Text(_steps[index]),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
