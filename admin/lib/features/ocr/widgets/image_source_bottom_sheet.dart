import 'package:flutter/material.dart';
import '../utils/ocr_theme.dart';
import '../utils/ocr_animations.dart';

class ImageSourceBottomSheet extends StatelessWidget {
  const ImageSourceBottomSheet({Key? key}) : super(key: key);

  static Future<String?> show(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: OcrTheme.bgPrimary(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const ImageSourceBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          // Handle bar
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: OcrTheme.border(context),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),
          // Title
          Text('Add Pages', style: OcrTheme.headline(context)),
          const SizedBox(height: 4),
          Text(
            'Choose image source',
            style: OcrTheme.body(context),
          ),
          const SizedBox(height: 24),
          // Options
          _buildOption(
            context: context,
            index: 1,
            icon: Icons.camera_alt_outlined,
            title: 'Camera',
            subtitle: 'Take a new photo',
            value: 'camera',
          ),
          _buildOption(
            context: context,
            index: 2,
            icon: Icons.photo_library_outlined,
            title: 'Gallery',
            subtitle: 'Select from photos',
            value: 'gallery',
          ),
          _buildOption(
            context: context,
            index: 3,
            icon: Icons.picture_as_pdf_outlined,
            title: 'PDF Document',
            subtitle: 'Extract pages from PDF',
            value: 'pdf',
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildOption({
    required BuildContext context,
    required int index,
    required IconData icon,
    required String title,
    required String subtitle,
    required String value,
  }) {
    return StaggeredFadeSlide(
      index: index,
      child: TapScale(
        onTap: () => Navigator.pop(context, value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: OcrTheme.subtleDecoration(context),
                child: Icon(icon, color: OcrTheme.textPrimary(context)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: OcrTheme.tag(context)),
                    Text(subtitle, style: OcrTheme.body(context).copyWith(fontSize: 14)),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: OcrTheme.textTertiary(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
