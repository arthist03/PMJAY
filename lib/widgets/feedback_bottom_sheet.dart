import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';

class FeedbackBottomSheet extends StatefulWidget {
  final Function(int rating, String improvement, String? other) onSubmitted;
  final VoidCallback onDismissed;

  const FeedbackBottomSheet({
    super.key,
    required this.onSubmitted,
    required this.onDismissed,
  });

  @override
  State<FeedbackBottomSheet> createState() => _FeedbackBottomSheetState();
}

class _FeedbackBottomSheetState extends State<FeedbackBottomSheet> {
  int _rating = 0;
  final TextEditingController _improvementController = TextEditingController();
  final TextEditingController _otherController = TextEditingController();
  bool _isSubmitting = false;
  bool _showSuccess = false;

  bool get _isValid => _rating > 0 && _improvementController.text.trim().length >= 10;

  @override
  void dispose() {
    _improvementController.dispose();
    _otherController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_showSuccess) {
      return _buildSuccessView();
    }

    return Container(
      padding: EdgeInsets.only(
        left: 20, 
        right: 20, 
        top: 12, 
        bottom: MediaQuery.of(context).viewInsets.bottom + 20
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildDragHandle(),
          const SizedBox(height: 20),
          const Text(
            "How's your experience?",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          _buildStarRating(),
          const SizedBox(height: 10),
          _buildEmojiReaction(),
          const SizedBox(height: 24),
          _buildImprovementField(),
          const SizedBox(height: 16),
          _buildOptionalField(),
          const SizedBox(height: 24),
          _buildSubmitButton(),
          const SizedBox(height: 12),
          _buildMaybeLaterButton(),
        ],
      ),
    );
  }

  Widget _buildDragHandle() {
    return Container(
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _buildStarRating() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (index) {
        final starIndex = index + 1;
        final isSelected = starIndex <= _rating;
        
        return GestureDetector(
          onTap: () {
            setState(() {
              _rating = starIndex;
            });
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: isSelected 
              ? Pulse(
                  duration: const Duration(milliseconds: 300),
                  child: const Icon(Icons.star, color: Color(0xFFFFA600), size: 40),
                )
              : const Icon(Icons.star_border, color: Colors.grey, size: 40),
          ),
        );
      }),
    );
  }

  Widget _buildEmojiReaction() {
    String emoji = '';
    if (_rating >= 1 && _rating <= 2) {
      emoji = '😟';
    } else if (_rating == 3) emoji = '😐';
    else if (_rating >= 4) emoji = '😊';

    if (emoji.isEmpty) return const SizedBox(height: 24); // Placeholder height

    return FadeIn(
      duration: const Duration(milliseconds: 300),
      child: Text(emoji, style: const TextStyle(fontSize: 24)),
    );
  }

  Widget _buildImprovementField() {
    return TextField(
      controller: _improvementController,
      maxLines: 3,
      onChanged: (_) => setState(() {}), // Refresh UI for validation
      decoration: InputDecoration(
        labelText: 'What would you like to improve? *',
        hintText: 'Tell us what can be better...',
        alignLabelWithHint: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        errorText: (_improvementController.text.isNotEmpty && _improvementController.text.trim().length < 10) 
            ? 'Please enter at least 10 characters' 
            : null,
      ),
    );
  }

  Widget _buildOptionalField() {
    return TextField(
      controller: _otherController,
      maxLines: 2,
      decoration: InputDecoration(
        labelText: 'Any other feedback? (Optional)',
        alignLabelWithHint: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: (_isValid && !_isSubmitting) ? _handleSubmit : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue,
          disabledBackgroundColor: Colors.grey[300],
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: _isSubmitting 
           ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
           : const Text('Submit', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildMaybeLaterButton() {
    return TextButton(
      onPressed: () {
        Navigator.pop(context);
        widget.onDismissed();
      },
      child: const Text('Maybe Later', style: TextStyle(color: Colors.grey)),
    );
  }

  Widget _buildSuccessView() {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ElasticIn(child: const Icon(Icons.check_circle, color: Colors.green, size: 80)),
          const SizedBox(height: 20),
          FadeIn(
            delay: const Duration(milliseconds: 300),
            child: const Text('Thank you!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 10),
          const Text('Your feedback helps us improve.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (!_isValid) return;

    setState(() => _isSubmitting = true);
    
    // Simulate/Call API
    try {
       await widget.onSubmitted(_rating, _improvementController.text, _otherController.text);
       
       if (mounted) {
         setState(() {
           _isSubmitting = false;
           _showSuccess = true;
         });
         
         // Auto close
         Future.delayed(const Duration(milliseconds: 1500), () {
           if (mounted) Navigator.pop(context);
         });
       }
    } catch (e) {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}
