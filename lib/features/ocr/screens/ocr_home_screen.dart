import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';

import '../providers/ocr_provider.dart';
import '../utils/ocr_theme.dart';
import '../utils/ocr_animations.dart';
import '../widgets/image_source_bottom_sheet.dart';
import 'ocr_processing_screen.dart';
import '../../../utils/app_logger.dart';

class OcrHomeScreen extends StatelessWidget {
  const OcrHomeScreen({Key? key}) : super(key: key);

  Future<void> _handleAddAction(BuildContext context, OcrProvider provider) async {
    final source = await ImageSourceBottomSheet.show(context);
    if (source == null) return;
    
    final ImagePicker picker = ImagePicker();
    
    try {
      if (source == 'camera') {
        final XFile? photo = await picker.pickImage(
          source: ImageSource.camera, 
          imageQuality: 90,
        );
        if (photo != null) {
          provider.addImages([File(photo.path)]);
        }
      } else if (source == 'gallery') {
        final List<XFile> images = await picker.pickMultiImage(imageQuality: 90);
        if (images.isNotEmpty) {
          provider.addImages(images.map((x) => File(x.path)).toList());
        }
      } else if (source == 'pdf') {
        FilePickerResult? result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['pdf'],
        );
        if (result != null && result.files.single.path != null) {
          await provider.addPdf(File(result.files.single.path!));
        }
      }
    } catch (e) {
      AppLogger.log("Error picking file: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not access media: $e'),
            backgroundColor: OcrTheme.accent(context),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _handleScan(BuildContext context, OcrProvider provider) {
    HapticFeedback.mediumImpact();
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => ChangeNotifierProvider.value(
          value: provider,
          child: const OcrProcessingScreen(),
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<OcrProvider>(
      builder: (context, provider, child) {
        return Scaffold(
          backgroundColor: OcrTheme.bgPrimary(context),
          appBar: AppBar(
            backgroundColor: OcrTheme.bgPrimary(context),
            elevation: 0,
            iconTheme: IconThemeData(color: OcrTheme.textPrimary(context)),
            centerTitle: true,
            title: Text('OCR Scanner', style: OcrTheme.headline(context).copyWith(fontSize: 18)),
            actions: [
              if (provider.hasImages) ...[
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    provider.clearImages();
                  },
                ),
                const SizedBox(width: 8),
              ]
            ],
          ),
          body: _buildBody(context, provider),
          floatingActionButton: provider.hasImages && provider.state != OcrState.converting
              ? _buildFabActions(context, provider)
              : null,
          floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, OcrProvider provider) {
    if (provider.state == OcrState.error && provider.error != null) {
      return Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: OcrTheme.accent(context),
            width: double.infinity,
            child: Row(
              children: [
                Icon(Icons.error_outline, color: OcrTheme.accentReversed(context)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    provider.error!,
                    style: OcrTheme.body(context).copyWith(color: OcrTheme.accentReversed(context)),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, color: OcrTheme.accentReversed(context)),
                  onPressed: () => provider.reset(),
                ),
              ],
            ),
          ),
          Expanded(child: _buildEmptyState(context, provider)),
        ],
      );
    }

    if (provider.state == OcrState.converting) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 60,
              height: 60,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation(OcrTheme.textPrimary(context)),
                backgroundColor: OcrTheme.border(context),
              ),
            ),
            const SizedBox(height: 24),
            Text('Converting PDF pages...', style: OcrTheme.body(context)),
            if (provider.totalPages > 0) ...[
              const SizedBox(height: 8),
              Text(
                '${provider.currentPage} / ${provider.totalPages}',
                style: OcrTheme.tag(context),
              ),
            ],
          ],
        ),
      );
    }

    if (!provider.hasImages) {
      return _buildEmptyState(context, provider);
    }

    return _buildImagesList(context, provider);
  }

  Widget _buildEmptyState(BuildContext context, OcrProvider provider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(),
          StaggeredFadeSlide(
            index: 0,
            child: FloatingWidget(
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: OcrTheme.border(context), width: 1),
                ),
                child: Center(
                  child: Icon(
                    Icons.document_scanner_outlined,
                    size: 40,
                    color: OcrTheme.textPrimary(context),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          StaggeredFadeSlide(
            index: 1,
            child: Text(
              'Add Pages to Scan',
              style: OcrTheme.headline(context),
            ),
          ),
          const SizedBox(height: 12),
          StaggeredFadeSlide(
            index: 2,
            child: Text(
              'Capture photos, select from gallery, or import a PDF document.',
              textAlign: TextAlign.center,
              style: OcrTheme.body(context),
            ),
          ),
          const SizedBox(height: 48),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              StaggeredFadeSlide(
                index: 3,
                child: _buildQuickAction(
                  context: context,
                  icon: Icons.camera_alt_outlined,
                  label: 'CAMERA',
                  onTap: () async {
                    final picker = ImagePicker();
                    final photo = await picker.pickImage(source: ImageSource.camera, imageQuality: 90);
                    if (photo != null) provider.addImages([File(photo.path)]);
                  },
                ),
              ),
              const SizedBox(width: 12),
              StaggeredFadeSlide(
                index: 4,
                child: _buildQuickAction(
                  context: context,
                  icon: Icons.photo_library_outlined,
                  label: 'GALLERY',
                  onTap: () async {
                    final picker = ImagePicker();
                    final images = await picker.pickMultiImage(imageQuality: 90);
                    if (images.isNotEmpty) provider.addImages(images.map((x) => File(x.path)).toList());
                  },
                ),
              ),
              const SizedBox(width: 12),
              StaggeredFadeSlide(
                index: 5,
                child: _buildQuickAction(
                  context: context,
                  icon: Icons.picture_as_pdf_outlined,
                  label: 'PDF',
                  onTap: () async {
                    final result = await FilePicker.platform.pickFiles(
                      type: FileType.custom,
                      allowedExtensions: ['pdf'],
                    );
                    if (result != null && result.files.single.path != null) {
                      await provider.addPdf(File(result.files.single.path!));
                    }
                  },
                ),
              ),
            ],
          ),
          const Spacer(),
          StaggeredFadeSlide(
            index: 6,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_outline, size: 14, color: OcrTheme.textTertiary(context)),
                const SizedBox(width: 6),
                Text(
                  'All processing happens on your device',
                  style: OcrTheme.body(context).copyWith(
                    fontSize: 12,
                    color: OcrTheme.textTertiary(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildQuickAction({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return TapScale(
      onTap: onTap,
      child: Container(
        width: 82,
        height: 82,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: OcrTheme.border(context), width: 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: OcrTheme.textSecondary(context)),
            const SizedBox(height: 8),
            Text(label, style: OcrTheme.tag(context).copyWith(fontSize: 10)),
          ],
        ),
      ),
    );
  }

  Widget _buildImagesList(BuildContext context, OcrProvider provider) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(
            'Long press to reorder · Swipe to remove',
            style: OcrTheme.body(context).copyWith(fontSize: 12),
          ),
        ),
        Expanded(
          child: ReorderableListView.builder(
            itemCount: provider.images.length,
            onReorder: provider.reorderImages,
            proxyDecorator: (widget, index, animation) {
              return ScaleTransition(
                scale: Tween<double>(begin: 1.0, end: 1.04).animate(animation),
                child: Material(
                  color: Colors.transparent,
                  child: widget,
                ),
              );
            },
            itemBuilder: (context, index) {
              final file = provider.images[index];
              return Dismissible(
                key: ValueKey(file.path),
                direction: DismissDirection.endToStart,
                onDismissed: (_) {
                  HapticFeedback.lightImpact();
                  provider.removeImage(index);
                },
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 24),
                  color: OcrTheme.textPrimary(context).withValues(alpha: 0.05),
                  child: Icon(Icons.delete_outline, color: OcrTheme.textPrimary(context)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ScaleIn(
                    child: Container(
                      decoration: OcrTheme.cardDecoration(context),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(12),
                        leading: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 24,
                              child: Text('${index + 1}', style: OcrTheme.tag(context)),
                            ),
                              Container(
                                width: 48,
                                height: 64,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: OcrTheme.border(context)),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Image.file(
                                  file,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Center(
                                      child: Icon(Icons.image_not_supported_outlined, 
                                        color: OcrTheme.textSecondary(context), size: 20),
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                        title: Text(
                          file.path.split('/').last,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: OcrTheme.body(context).copyWith(fontSize: 14),
                        ),
                        trailing: Icon(Icons.drag_handle_rounded, color: OcrTheme.border(context)),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFabActions(BuildContext context, OcrProvider provider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ScaleIn(
            delay: const Duration(milliseconds: 100),
            child: TapScale(
              onTap: () => _handleAddAction(context, provider),
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: OcrTheme.bgPrimary(context),
                  border: Border.all(color: OcrTheme.border(context)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(Icons.add, color: OcrTheme.textPrimary(context)),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ScaleIn(
              child: TapScale(
                onTap: () => _handleScan(context, provider),
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(
                    color: OcrTheme.accent(context),
                    borderRadius: BorderRadius.circular(100),
                    boxShadow: [
                      BoxShadow(
                        color: OcrTheme.accent(context).withValues(alpha: 0.2),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'SCAN ',
                        style: OcrTheme.tag(context).copyWith(
                          color: OcrTheme.accentReversed(context),
                          letterSpacing: 1.0,
                        ),
                      ),
                      AnimatedCounter(
                        value: provider.images.length,
                        style: OcrTheme.tag(context).copyWith(
                          color: OcrTheme.accentReversed(context),
                          letterSpacing: 1.0,
                        ),
                      ),
                      Text(
                        ' PAGE${provider.images.length == 1 ? '' : 'S'}',
                        style: OcrTheme.tag(context).copyWith(
                          color: OcrTheme.accentReversed(context),
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.arrow_forward, size: 16, color: OcrTheme.accentReversed(context)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
