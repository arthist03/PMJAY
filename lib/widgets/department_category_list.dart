import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/data_service.dart';
import 'package:animate_do/animate_do.dart';

class DepartmentCategoryList extends StatelessWidget {
  const DepartmentCategoryList({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Consumer<DataService>(
      builder: (context, dataService, child) {
        if (dataService.isLoading || dataService.specialityCounts.isEmpty) {
          return const SizedBox.shrink();
        }

        final specialities = dataService.specialityCounts.entries.toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   Text(
                    'Browse by Department',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      // Optional: Navigate to a full list or show filter sheet
                      // For now, maybe just show filter sheet for 'speciality'
                      // But since we can't easily access the internal method of HomeScreen,
                      // we'll leave this or maybe remove it if not needed.
                      // Let's just remove it for cleanliness as user asked "only show department related packages"
                    },
                    child: Text('See All', style: TextStyle(color: theme.colorScheme.primary)),
                  )
                ],
              ),
            ),
            SizedBox(
              height: 140, // Height for the cards
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: specialities.length,
                itemBuilder: (context, index) {
                  final entry = specialities[index];
                  final name = entry.key;
                  final count = entry.value;
                  final isSelected = dataService.activeFilters['speciality']?.contains(name) ?? false;

                  return FadeInRight(
                    duration: const Duration(milliseconds: 500),
                    delay: Duration(milliseconds: index * 50),
                    child: _buildDepartmentCard(context, name, count, isSelected, dataService, theme, isDark),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDepartmentCard(
    BuildContext context, 
    String name, 
    int count, 
    bool isSelected, 
    DataService dataService, 
    ThemeData theme,
    bool isDark,
  ) {
    return Container(
      width: 140,
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: isSelected ? theme.colorScheme.primary : theme.cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: isSelected ? theme.colorScheme.primary.withValues(alpha: 0.3) : theme.shadowColor.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: isSelected ? Colors.transparent : theme.dividerColor.withValues(alpha: 0.5),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
             // Toggle filter
             dataService.toggleFilter('speciality', name);
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isSelected 
                        ? Colors.white.withValues(alpha: 0.2) 
                        : theme.colorScheme.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _getIconForSpeciality(name), 
                    color: isSelected ? Colors.white : theme.colorScheme.primary,
                    size: 20,
                  ),
                ),
                const Spacer(),
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: isSelected ? Colors.white : theme.colorScheme.onSurface,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$count Packages',
                  style: TextStyle(
                    fontSize: 11,
                    color: isSelected ? Colors.white.withValues(alpha: 0.8) : theme.disabledColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _getIconForSpeciality(String name) {
    final n = name.toLowerCase();
    if (n.contains('heart') || n.contains('cardio')) return Icons.favorite;
    if (n.contains('neuro')) return Icons.psychology;
    if (n.contains('ortho')) return Icons.accessibility_new;
    if (n.contains('cancer') || n.contains('onco')) return Icons.medical_services;
    if (n.contains('kidney') || n.contains('renal') || n.contains('urology')) return Icons.water_drop;
    if (n.contains('eye') || n.contains('ophth')) return Icons.remove_red_eye;
    if (n.contains('dental')) return Icons.face;
    if (n.contains('burn')) return Icons.local_fire_department;
    if (n.contains('general')) return Icons.local_hospital;
    if (n.contains('obs') || n.contains('gyn')) return Icons.pregnant_woman;
    if (n.contains('child') || n.contains('ped')) return Icons.child_care;
    if (n.contains('ent')) return Icons.hearing;
    return Icons.medication; // Default
  }
}
