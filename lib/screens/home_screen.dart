import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:async';
import '../services/data_service.dart';
import '../services/views_service.dart';
import '../models/medical_package.dart';
import '../utils/animations.dart';
import 'detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ViewsService _viewsService = ViewsService(); // Can also be provided

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ds = context.read<DataService>();
      if (ds.totalRows == 0) {
        ds.loadDataset('packages');
      }
    });
  }

  Timer? _debounce;

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  // --- Actions ---
  
  void _onSearchChanged(String query, DataService ds) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      ds.setSearch(query);
    });
  }

  Future<void> _exportCsv(DataService dataService) async {
    try {
      final csvData = await dataService.generateCsv();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/packages_export.csv');
      await file.writeAsString(csvData);
      await Share.shareXFiles([XFile(file.path)], text: 'MAA-YOJANA Packages Export (CSV)');
      showCustomSnackBar(context, 'Exported CSV');
    } catch (e) {
      showCustomSnackBar(context, 'Export failed: $e', isError: true);
    }
  }

  Future<void> _exportExcel(DataService dataService) async {
    try {
      final excelBytes = await dataService.generateExcelData();
      if (excelBytes == null) return;
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/packages_export.xlsx');
      await file.writeAsBytes(excelBytes);
      await Share.shareXFiles([XFile(file.path)], text: 'MAA-YOJANA Packages Export (XLSX)');
      showCustomSnackBar(context, 'Exported XLSX');
    } catch (e) {
      showCustomSnackBar(context, 'Export failed: $e', isError: true);
    }
  }

  void _showAboutDialog(DataService ds) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(children: [Icon(Icons.info_outline, color: Colors.indigo), SizedBox(width: 8), Text('About')]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('MAA-YOJANA Medical Package Tracker', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Version: 1.0.0'),
            const SizedBox(height: 16),
            Text('Data Loaded:'),
            Text('• ${ds.totalRows} packages in current view'),
            // Note: To show total across datasets we'd need to load both or store counts separately. 
            // For now showing current dataset stats.
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }


  void _saveCurrentView(DataService ds) {
    final TextEditingController nameCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save Current View'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(labelText: 'View Name', hintText: 'e.g. "Knee Implants"'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              final view = SavedView(
                name: nameCtrl.text.trim(),
                searchQuery: ds.currentPageData.isNotEmpty ? _searchController.text : '', // Use actual query text from state if possible, but _searchController is sync'd
                activeFilters: Map.from(ds.activeFilters.map((k, v) => MapEntry(k, v.toList()))),
                sortColumn: ds.sortColumn,
                sortAscending: ds.sortAscending,
              );
              await _viewsService.saveView(view);
              Navigator.pop(ctx);
              showCustomSnackBar(context, 'View saved');
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _loadSavedView(DataService ds) async {
    final views = await _viewsService.getAllViews();
    if (!mounted) return;
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Load Saved View'),
        content: SizedBox(
          width: double.maxFinite,
          child: views.isEmpty 
             ? const Text('No saved views found.')
             : ListView.builder(
              shrinkWrap: true,
              itemCount: views.length,
              itemBuilder: (ctx, i) {
                final v = views[i];
                return ListTile(
                  title: Text(v.name),
                  subtitle: Text(v.searchQuery.isNotEmpty ? 'Q: ${v.searchQuery}' : 'No search'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () async {
                      await _viewsService.deleteView(v.name);
                      Navigator.pop(ctx);
                      _loadSavedView(ds); // Reload dialog
                    },
                  ),
                  onTap: () {
                    ds.restoreView(v.searchQuery, v.activeFilters, v.sortColumn, v.sortAscending);
                    _searchController.text = v.searchQuery;
                    Navigator.pop(ctx);
                    _searchController.text = v.searchQuery;
                    Navigator.pop(ctx);
                    showCustomSnackBar(context, 'View loaded: ${v.name}');
                  },
                );
              },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  void _showHelp() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Search Help', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _helpRow('Word', 'Search all fields'),
            _helpRow('code:2847', 'Search by package code'),
            _helpRow('spec:Burns', 'Search by speciality'),
            _helpRow('cat:Tertiary', 'Search by category'),
            _helpRow('name:thermal', 'Search by package name'),
            _helpRow('reserve:yes', 'Filter by govt reserve'),
            _helpRow('implant:no', 'Filter by implant status'),
            _helpRow('burns electric', 'Finds rows with BOTH words'),
          ],
        ),
      ),
    );
  }

  Widget _helpRow(String syntax, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: Colors.black87),
          children: [
            TextSpan(text: syntax, style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'monospace', color: Colors.indigo)),
            const TextSpan(text: ' — '),
            TextSpan(text: desc),
          ],
        ),
      ),
    );
  }

  void _showSortSheet(DataService ds) {
    final cols = {
      'rate': 'Rate (Price)',
      'code': 'Package Code',
      'name': 'Package Name',
      'speciality': 'Speciality',
      'category': 'Category',
      'srNo': 'SR No'
    };
    
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
             padding: EdgeInsets.all(16),
             child: Text('Sort By', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          ...cols.entries.map((e) => ListTile(
            title: Text(e.value),
            trailing: ds.sortColumn == e.key 
                ? Icon(ds.sortAscending ? Icons.arrow_upward : Icons.arrow_downward, color: Colors.indigo)
                : null,
            onTap: () {
              ds.setSort(e.key);
              Navigator.pop(ctx);
            },
          )),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // Replaced by showCustomSnackBar from utils
  // void _showSnack(String msg) { ... }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Consumer<DataService>(
        builder: (context, dataService, child) {
          return RefreshIndicator(
            onRefresh: () async {
              await dataService.loadDataset(dataService.currentDataset);
            },
            color: const Color(0xFF0D9488),
            child: CustomScrollView(
              slivers: [
                _buildAppBar(context, dataService),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDatasetToggle(context, dataService),
                      const SizedBox(height: 16),
                      _buildStatsRow(context, dataService),
                      const SizedBox(height: 16),
                      _buildFilterChipsRow(context, dataService),
                      _buildActiveFilters(context, dataService),
                    ],
                  ),
                ),
              ),
              if (dataService.isLoading)
                // ... loading
                const SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Loading packages...'),
                      ],
                    ),
                  ),
                )
              else if (dataService.filteredData.isEmpty)
                const SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No packages found',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey),
                        ),
                        Text('Try a different search or filter', style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final pkg = dataService.currentPageData[index];
                        // Animate mainly the visible ones for performance
                        if (index < 10) {
                           return StaggeredSlideFade(
                             key: ValueKey('${pkg.packageCode}_$index'), // Unique key triggers animation on change
                             index: index,
                             child: _buildPackageCard(context, pkg, dataService),
                           );
                        }
                        return _buildPackageCard(context, pkg, dataService);
                      },
                      childCount: dataService.currentPageData.length,
                    ),
                  ),
                ),
              // Bottom padding for pagination bar
              const SliverToBoxAdapter(child: SizedBox(height: 80)),
            ],
          ), // CustomScrollView
          ); // RefreshIndicator
        },
      ),
      bottomNavigationBar: Consumer<DataService>(
        builder: (context, dataService, _) => _buildPaginationBar(context, dataService),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, DataService dataService) {
    return SliverAppBar(
      pinned: true,
      floating: true,
      expandedHeight: 180, // Increased height
      backgroundColor: const Color(0xFF0D9488),
      flexibleSpace: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0D9488), Color(0xFF14B8A6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: FlexibleSpaceBar(
          title: RichText(
            text: const TextSpan(
              children: [
                TextSpan(
                  text: 'Find MY\n',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, letterSpacing: 1.1),
                ),
                TextSpan(
                  text: 'Medical Packages • Yojana',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.normal, letterSpacing: 0.5),
                ),
              ],
            ),
          ),
          centerTitle: false,
          titlePadding: const EdgeInsets.only(left: 16, bottom: 70),
        ),
      ),
      actions: [
         PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: Colors.white),
          onSelected: (val) {
             switch(val) {
               case 'csv': _exportCsv(dataService); break;
               case 'xlsx': _exportExcel(dataService); break;
               case 'save': _saveCurrentView(dataService); break;
               case 'load': _loadSavedView(dataService); break;
               case 'help': _showHelp(); break;
               case 'about': _showAboutDialog(dataService); break;
             }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(value: 'csv', child: Row(children: [Icon(Icons.file_download, color: Colors.green), SizedBox(width:8), Text('Export CSV')])),
            const PopupMenuItem(value: 'xlsx', child: Row(children: [Icon(Icons.table_chart, color: Colors.green), SizedBox(width:8), Text('Export Excel')])),
            const PopupMenuItem(value: 'save', child: Row(children: [Icon(Icons.save, color: Colors.blue), SizedBox(width:8), Text('Save View')])),
            const PopupMenuItem(value: 'load', child: Row(children: [Icon(Icons.folder_open, color: Colors.orange), SizedBox(width:8), Text('Load View')])),
            const PopupMenuItem(value: 'help', child: Row(children: [Icon(Icons.help_outline, color: Colors.grey), SizedBox(width:8), Text('Help')])),
            const PopupMenuItem(value: 'about', child: Row(children: [Icon(Icons.info_outline, color: Colors.indigo), SizedBox(width:8), Text('About')])),
          ],
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(80),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: AnimatedBuilder(
             animation: _searchController, // Just to trigger rebuild if needed, or use FocusNode
             builder: (context, _) {
               return AnimatedContainer(
                 duration: const Duration(milliseconds: 200),
                 height: 54, // Slight expansion effect could be done with FocusNode, keeping simple for now
                 decoration: BoxDecoration(
                   borderRadius: BorderRadius.circular(30),
                   boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                 ),
                 child: TextField(
                    controller: _searchController,
                    onChanged: (val) => _onSearchChanged(val, dataService),
                    style: const TextStyle(color: Colors.black87),
                    decoration: InputDecoration(
                      hintText: 'Search procedures, codes, rates...',
                      hintStyle: TextStyle(color: Colors.grey.shade500),
                      fillColor: Colors.white,
                      filled: true,
                      prefixIcon: const Icon(Icons.search, color: Color(0xFF0D9488)),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, color: Colors.grey),
                              onPressed: () {
                                _searchController.clear();
                                dataService.setSearch('');
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: const BorderSide(color: Color(0xFF0D9488), width: 2),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    ),
                  ),
               );
             }
          ),
        ),
      ),
    );
  }

  // ... (Previous methods like _buildDatasetToggle, _buildToggleButton, _buildStatsRow, _buildStatCard remain same)
  // ... (I will re-include them to ensure file integrity)

  Widget _buildDatasetToggle(BuildContext context, DataService dataService) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedSwitcher(
           duration: const Duration(milliseconds: 300),
           transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: SizeTransition(sizeFactor: animation, axis: Axis.horizontal, child: child)),
           child: Row(
             key: ValueKey(dataService.currentDataset),
             mainAxisSize: MainAxisSize.min,
             children: [
                _buildToggleButton(
                  context,
                  '📦 Packages',
                  dataService.currentDataset == 'packages',
                  dataService.currentDataset == 'packages' ? dataService.totalRows : null,
                  () => dataService.loadDataset('packages'),
                ),
                const SizedBox(width: 12),
                _buildToggleButton(
                  context,
                  '🤖 Robotic',
                  dataService.currentDataset == 'robotic',
                  dataService.currentDataset == 'robotic' ? dataService.totalRows : null,
                  () => dataService.loadDataset('robotic'),
                ),
             ],
           ),
        ),
      ],
    );
  }

  Widget _buildToggleButton(BuildContext context, String label, bool isActive, int? count, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF0D9488) : Colors.transparent,
          border: Border.all(color: isActive ? const Color(0xFF0D9488) : Colors.grey.shade400),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          count != null ? '$label ($count)' : label,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.grey.shade700,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context, DataService dataService) {
    if (dataService.allData.isEmpty) return const SizedBox.shrink();
    
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _buildStatCard('ROWS', '${dataService.totalRows}'),
          _buildStatCard('CODES', '${dataService.uniqueCodes.length}'),
          _buildStatCard('SPECIALITIES', '${dataService.uniqueSpecialities.length}'),
          _buildStatCard('CATEGORIES', '${dataService.uniqueCategories.length}'),
          _buildStatCard('DUPLICATES', '${dataService.duplicateCount}'),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value) {
    // Try parse int for animation, else plain text
    int? intVal = int.tryParse(value);

    return Container(
      key: ValueKey('$label$value'), // Rebuild triggers animation? No, simple Text change doesn't.
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey.shade600)),
          const SizedBox(height: 4),
          intVal != null 
             ? AnimatedCount(count: intVal, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'monospace'))
             : Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
        ],
      ),
    );
  }

  Widget _buildFilterChipsRow(BuildContext context, DataService dataService) {
    if (dataService.isLoading) return const SizedBox.shrink();
    
    // Sort logic handled in popup now, but keeping quick sort chip
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          // Sort Chip
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: SpringScale(
              onTap: () => _showSortSheet(dataService), // Pass null if SpringScale handles tap, or wrap InkWell
              // SpringScale handles tap but ActionChip also has onPressed. 
              // Better to wrap ActionChip in SpringScale and let ActionChip handle tap? 
              // SpringScale wraps GestureDetector. ActionChip also has one.
              // Let's use SpringScale just for the effect and let ActionChip handle the tap? 
              // Actually SpringScale consumes tap.
              // So: SpringScale(child: Chip(...), onTap: ...)
              child: ActionChip(
                avatar: const Icon(Icons.sort, size: 16, color: Colors.black87),
                label: const Text('Sort'),
                onPressed: () => _showSortSheet(dataService), // Duplicate? No, if SpringScale wraps it, it might intercept.
                // ActionChip swallows taps.
                // If I wrap ActionChip in SpringScale, SpringScale's GestureDetector might not get the tap if ActionChip gets it.
                // Standard way: Wrap the whole thing in SpringScale and use a non-interactive Chip or ignore pointer?
                // Or just use SpringScale with Container/InkWell instead of Chip widget.
                // But replacing Chip is much code.
                // Let's try wrapping. If ActionChip captures gesture, SpringScale won't trigger.
                // User requirement: "When filter chip becomes active... scale up".
                // I'll stick to wrapping it. If it doesn't work perfectly I'll stick to standard behavior.
                // For now, let's wrap it.
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(side: BorderSide(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(20)),
              ),
            ),
          ),
          
          if (dataService.activeFilters.isNotEmpty)
             Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ActionChip(
                  avatar: const Icon(Icons.highlight_off, size: 16, color: Colors.red),
                  label: const Text('Clear All', style: TextStyle(color: Colors.red)),
                  onPressed: () => dataService.clearFilters(),
                  backgroundColor: Colors.red.withOpacity(0.1),
                  shape: RoundedRectangleBorder(side: BorderSide.none, borderRadius: BorderRadius.circular(20)),
                ),
             ),

          // Dynamic Filters
          ...['category', 'speciality', 'implant', 'govtReserve', 'packageStratification'].map((field) {
             final isActive = dataService.activeFilters.containsKey(field);
             String label = field;
             if (field == 'govtReserve') label = 'Reserve';
             if (field == 'packageStratification') label = 'Stratification';
             
             return Padding(
               padding: const EdgeInsets.only(right: 8.0),
               child: SpringScale(
                 child: FilterChip(
                   label: Text(label[0].toUpperCase() + label.substring(1)),
                     selected: isActive,
                   onSelected: (_) => _showFilterBottomSheet(context, dataService, field, label.toUpperCase()),
                   backgroundColor: Colors.white,
                   selectedColor: const Color(0xFF0D9488).withOpacity(0.1),
                   labelStyle: TextStyle(color: isActive ? const Color(0xFF0D9488) : Colors.black87, fontWeight: isActive ? FontWeight.bold : FontWeight.normal),
                   checkmarkColor: const Color(0xFF0D9488),
                   shape: RoundedRectangleBorder(
                     borderRadius: BorderRadius.circular(20),
                     side: BorderSide(color: isActive ? const Color(0xFF0D9488) : Colors.grey.shade300),
                   ),
                 ),
               ),
             );
          }).toList(),
        ],
      ),
    );
  }
  
  Widget _buildActiveFilters(BuildContext context, DataService dataService) {
     if (dataService.activeFilters.isEmpty) return const SizedBox.shrink();
     
     List<Widget> chips = [];
     dataService.activeFilters.forEach((field, values) {
       for (var val in values) {
         chips.add(
           InputChip(
             label: Text(val),
             onDeleted: () => dataService.toggleFilter(field, val),
             deleteIconColor: Colors.red,
             backgroundColor: const Color(0xFF0D9488).withOpacity(0.1),
             labelStyle: const TextStyle(color: Color(0xFF0D9488), fontSize: 12),
           )
         );
       }
     });

     return Padding(
       padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
       child: Wrap(spacing: 8, children: chips),
     );
  }

  void _showFilterBottomSheet(BuildContext context, DataService dataService, String field, String label) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            final uniqueValues = dataService.getUniqueValues(field);
            return StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text('Filter by $label', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                    Expanded(
                      child: ListView.builder(
                        controller: scrollController,
                        itemCount: uniqueValues.length,
                        itemBuilder: (context, index) {
                           final val = uniqueValues[index];
                           final isSelected = dataService.activeFilters[field]?.contains(val) ?? false;
                           return CheckboxListTile(
                             title: Text(val),
                             value: isSelected,
                             onChanged: (bool? v) {
                               dataService.toggleFilter(field, val);
                               setState(() {}); 
                             },
                             activeColor: const Color(0xFF0D9488),
                           );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                // dataService.activeFilters.remove(field); 
                                Navigator.pop(context);
                              },
                              child: const Text('Close'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildPackageCard(BuildContext context, MedicalPackage pkg, DataService ds) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(context, SlideUpRoute(page: DetailScreen(package: pkg)));
        },
        child: Container(
          decoration: const BoxDecoration(
            border: Border(left: BorderSide(color: Color(0xFF0D9488), width: 4)),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Expanded(
                     child: Text(
                       pkg.packageName,
                       style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, height: 1.3),
                       maxLines: 2,
                       overflow: TextOverflow.ellipsis,
                     ),
                   ),
                   const SizedBox(width: 8),
                   // Rate Badge
                   InkWell(
                     onTap: () => ds.setSort('rate'),
                     child: Container(
                       padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                       decoration: BoxDecoration(
                         color: Colors.green.shade50,
                         borderRadius: BorderRadius.circular(12),
                         border: Border.all(color: Colors.green.shade200),
                       ),
                       child: Row(
                         mainAxisSize: MainAxisSize.min,
                         children: [
                           Text(
                             '₹${pkg.rate}',
                             style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFF97316)), // Coral
                           ),
                           if (ds.sortColumn == 'rate')
                              Icon(ds.sortAscending ? Icons.arrow_upward : Icons.arrow_downward, size: 14, color: Color(0xFFF97316)),
                         ],
                       ),
                     ),
                   ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildTag(Icons.category, pkg.packageCategory, Colors.blue),
                  const SizedBox(width: 8),
                  // Code Tag
                  InkWell(
                    onTap: () => ds.setSort('code'),
                    child: Container(
                       padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                       decoration: BoxDecoration(
                         color: const Color(0xFF0D9488).withOpacity(0.1), // Teal focus
                         borderRadius: BorderRadius.circular(6),
                       ),
                       child: Row(
                         mainAxisSize: MainAxisSize.min,
                         children: [
                           const Icon(Icons.code, size: 12, color: Color(0xFF0D9488)),
                           const SizedBox(width: 4),
                           Text(
                             pkg.packageCode,
                             style: const TextStyle(color: Color(0xFF0D9488), fontSize: 12, fontWeight: FontWeight.w500, fontFamily: 'monospace'),
                           ),
                            if (ds.sortColumn == 'code')
                               Icon(ds.sortAscending ? Icons.arrow_upward : Icons.arrow_downward, size: 12, color: Color(0xFF0D9488)),
                         ],
                       ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Reserve & Implant Row
              if (pkg.govtReserve == 'YES' || (pkg.implant.isNotEmpty && pkg.implant.toLowerCase() != 'no'))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    children: [
                      if (pkg.govtReserve == 'YES') ...[
                         _buildTag(Icons.lock, 'RESERVED', const Color(0xFF10B981)), // Emerald
                         const SizedBox(width: 8),
                      ],
                      if (pkg.implant.isNotEmpty && pkg.implant.toLowerCase() != 'no') 
                         _buildTag(Icons.medical_services, 'IMPLANT', const Color(0xFFF97316)), // Coral for implant highlight
                    ],
                  ),
                ),
              
             Text(
                pkg.speciality,
                style: const TextStyle(color: Colors.grey, fontSize: 13, fontStyle: FontStyle.italic),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTag(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label, 
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildPaginationBar(BuildContext context, DataService dataService) {
    return Container(
       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
       decoration: BoxDecoration(
         color: Colors.white,
         border: Border(top: BorderSide(color: Colors.grey.shade200)),
       ),
       child: Row(
         mainAxisAlignment: MainAxisAlignment.spaceBetween,
         children: [
           Text(
             dataService.pageInfo,
             style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
           ),
           Row(
             children: [
               IconButton(
                 icon: const Icon(Icons.chevron_left),
                 onPressed: dataService.currentPage > 1 
                   ? () => dataService.setPage(dataService.currentPage - 1) 
                   : null,
               ),
               Text('${dataService.currentPage}/${dataService.totalPages}'),
               IconButton(
                 icon: const Icon(Icons.chevron_right),
                 onPressed: dataService.currentPage < dataService.totalPages
                   ? () => dataService.setPage(dataService.currentPage + 1)
                   : null,
               ),
             ],
           ),
           DropdownButton<int>(
             value: dataService.pageSize,
             items: [10, 25, 50, 100].map((s) => DropdownMenuItem(value: s, child: Text('$s'))).toList(),
             onChanged: (val) {
               if (val != null) dataService.setPageSize(val);
             },
             underline: Container(),
             style: const TextStyle(fontSize: 12, color: Colors.black),
           ),
         ],
       ),
    );
  }
}
