import '../../utils/responsive_utils.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/auth_service.dart';
import 'package:intl/intl.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:share_plus/share_plus.dart';
import '../../utils/share_utils.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:universal_io/io.dart';
import 'package:path_provider/path_provider.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ScrollController _scrollController = ScrollController();
  bool _hasAttemptedAiUsageCleanup = false;

  // Search & Filter
  final TextEditingController _userSearchController = TextEditingController();
  final TextEditingController _feedbackSearchController = TextEditingController();
  String? _userDeptFilter;
  String? _userPosFilter;
  String? _feedbackDeptFilter;
  int? _feedbackRatingFilter;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _runOneTimeAiUsageCleanupIfNeeded();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _userSearchController.dispose();
    _feedbackSearchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _runOneTimeAiUsageCleanupIfNeeded() async {
    if (_hasAttemptedAiUsageCleanup) return;
    _hasAttemptedAiUsageCleanup = true;

    final auth = context.read<AuthService>();
    if (!auth.isAdmin) return;

    try {
      final settingsRef = FirebaseFirestore.instance.collection('settings').doc('aiUsageCleanup');
      final settingsSnap = await settingsRef.get();
      final settingsData = settingsSnap.data() ?? const <String, dynamic>{};
      final alreadyDone = settingsData['deleteAllUsersAiUsageV1Done'] == true;
      if (alreadyDone) return;

      final usersSnapshot = await FirebaseFirestore.instance.collection('users').get();
      final docs = usersSnapshot.docs;
      const chunkSize = 400;
      int updated = 0;

      for (int i = 0; i < docs.length; i += chunkSize) {
        final end = (i + chunkSize < docs.length) ? i + chunkSize : docs.length;
        final chunk = docs.sublist(i, end);
        final batch = FirebaseFirestore.instance.batch();

        for (final userDoc in chunk) {
          batch.update(userDoc.reference, {
            'aiUsage': FieldValue.delete(),
            'aiRequestCount': FieldValue.delete(),
            'aiTokensTotal': FieldValue.delete(),
            'aiCompletionTokens': FieldValue.delete(),
            'smartSearchCount': FieldValue.delete(),
            'aiSmartSearchCount': FieldValue.delete(),
            'aiOcrCount': FieldValue.delete(),
            'aiLastUsedAt': FieldValue.delete(),
            'aiResetCount': FieldValue.delete(),
            'ai_request_count': FieldValue.delete(),
            'ai_tokens_total': FieldValue.delete(),
            'ai_completion_tokens': FieldValue.delete(),
            'smart_search_count': FieldValue.delete(),
            'ai_smart_search_count': FieldValue.delete(),
            'ai_ocr_count': FieldValue.delete(),
            'ai_last_used_at': FieldValue.delete(),
            'ai_reset_count': FieldValue.delete(),
          });
        }

        await batch.commit();
        updated += chunk.length;
      }

      await settingsRef.set({
        'deleteAllUsersAiUsageV1Done': true,
        'deleteAllUsersAiUsageV1DoneAt': FieldValue.serverTimestamp(),
        'deleteAllUsersAiUsageV1DoneBy': auth.currentUser?.uid ?? '',
      }, SetOptions(merge: true));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Firebase AI usage data deleted for $updated user(s).')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete Firebase AI usage data: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = Provider.of<AuthService>(context);

    if (!auth.isAdmin) {
      return Scaffold(
        body: ResponsiveContent(child: Center(child: Text("Access Denied", style: TextStyle(color: theme.colorScheme.error)))),
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Admin Dashboard', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0080FF),
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withValues(alpha: 0.6),
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          tabs: const [
            Tab(text: 'USERS'),
            Tab(text: 'FEEDBACK'),
            Tab(text: 'NEWSLETTERS'),
          ],
        ),
      ),
      body: ResponsiveContent(
        child: Column(
          children: [
            _buildStatsSection(theme),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildUsersTab(theme),
                _buildFeedbackTab(theme),
                _buildNewslettersTab(theme),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

  // --- Stats Section ---

  Widget _buildStatsSection(ThemeData theme) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, userSnapshot) {
        final users = userSnapshot.data?.docs ?? [];
        final totalUsers = users.length;
        
        // Active Today logic
        final today = DateTime.now();
        final startOfDay = DateTime(today.year, today.month, today.day);
        
        final activeToday = users.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final lastLogin = (data['lastLogin'] as Timestamp?)?.toDate();
          return lastLogin != null && lastLogin.isAfter(startOfDay);
        }).length;

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('feedback').snapshots(),
          builder: (context, feedbackSnapshot) {
            final feedbacks = feedbackSnapshot.data?.docs ?? [];
            final totalFeedback = feedbacks.length;
            
            double avgRating = 0;
            if (totalFeedback > 0) {
              final totalStars = feedbacks.fold<int>(0, (sum, doc) => sum + ((doc.data() as Map<String, dynamic>)['rating'] as num? ?? 0).toInt());
              avgRating = totalStars / totalFeedback;
            }

            return Container(
              padding: const EdgeInsets.all(16),
              color: theme.cardTheme.color,
              child: Column(
                children: [
                   Row(
                     children: [
                       _buildStatCard('Registered Users', '$totalUsers', Icons.people, Colors.blue, theme),
                       const SizedBox(width: 8),
                       _buildStatCard('Active Today', '$activeToday', Icons.circle, Colors.green, theme),
                     ],
                   ),
                   const SizedBox(height: 8),
                   Row(
                     children: [
                        _buildStatCard('Avg Rating', avgRating.toStringAsFixed(1), Icons.star, Colors.orange, theme),
                        const SizedBox(width: 8),
                        _buildStatCard('Total Feedback', '$totalFeedback', Icons.chat, Colors.blue, theme),
                      ],
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color, ThemeData theme) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(color: Colors.grey.withValues(alpha: 0.1), blurRadius: 6, offset: const Offset(0, 2))
          ],
          border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface)),
                Text(label, style: TextStyle(fontSize: 10, color: theme.disabledColor, fontWeight: FontWeight.w500)),
              ],
            ),
          ],
        ),
      ),
    );
  }


  // --- Users Tab ---

  Widget _buildUsersTab(ThemeData theme) {
    return Column(
      children: [
        _buildUsersFilterBar(theme),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('users').orderBy('lastLogin', descending: true).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text("No users found"));
              }

              final users = snapshot.data!.docs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final name = (data['fullName'] as String?)?.toLowerCase() ?? '';
                final email = (data['email'] as String?)?.toLowerCase() ?? '';
                final dept = (data['department'] as String?) ?? '';
                final pos = (data['position'] as String?) ?? '';
                
                final search = _userSearchController.text.toLowerCase();
                final matchesSearch = name.contains(search) || email.contains(search) || dept.toLowerCase().contains(search);
                final matchesDept = _userDeptFilter == null || dept == _userDeptFilter;
                final matchesPos = _userPosFilter == null || pos == _userPosFilter;

                return matchesSearch && matchesDept && matchesPos;
              }).toList();

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final data = users[index].data() as Map<String, dynamic>;
                  return _buildUserCard(data, theme);
                },
              );
            },
          ),
        ),
        _buildExportButton('Export Users', () => _exportUsers(context), theme),
      ],
    );
  }

  Widget _buildUsersFilterBar(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: theme.scaffoldBackgroundColor,
      child: Column(
        children: [
          TextField(
            controller: _userSearchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search users...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: theme.cardColor,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
               Expanded(
                 child: _buildDropdown(
                   value: _userDeptFilter,
                   hint: 'Department',
                   items: ['Cardiology', 'Orthopaedics', 'Neurology', 'Oncology', 'General Surgery', 'Pediatrics'], // Example list
                   onChanged: (val) => setState(() => _userDeptFilter = val),
                   theme: theme
                 ),
               ),
               const SizedBox(width: 12),
               Expanded(
                 child: _buildDropdown(
                   value: _userPosFilter,
                   hint: 'Position',
                   items: ['Doctor', 'Nurse', 'Staff', 'Student'],
                   onChanged: (val) => setState(() => _userPosFilter = val),
                   theme: theme
                 ),
               ),
               if (_userDeptFilter != null || _userPosFilter != null)
                 IconButton(
                   icon: const Icon(Icons.clear),
                   onPressed: () => setState(() { _userDeptFilter = null; _userPosFilter = null; }),
                 )
            ],
          )
        ],
      ),
    );
  }

  Widget _buildUserCard(Map<String, dynamic> data, ThemeData theme) {
    final lastLogin = (data['lastLogin'] as Timestamp?)?.toDate();
    final formattedDate = lastLogin != null ? DateFormat('MMM d, h:mm a').format(lastLogin) : 'Never';
    final role = data['role'] ?? 'user';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Row(
             mainAxisAlignment: MainAxisAlignment.spaceBetween,
             children: [
               Expanded(
                 child: Row(
                   children: [
                     Flexible(
                       child: Text(
                         data['fullName'] ?? 'Unknown User',
                         style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                         overflow: TextOverflow.ellipsis,
                       ),
                     ),
                     const SizedBox(width: 8),
                     if (role == 'admin')
                       Container(
                         padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                         decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
                         child: const Text('ADMIN', style: TextStyle(color: Colors.red, fontSize: 10, fontWeight: FontWeight.bold)),
                       ),
                     if (data['position'] != null) ...[
                        const SizedBox(width: 8),
                         Container(
                           padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                           decoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
                           child: Text((data['position'] as String).toUpperCase(), style: const TextStyle(color: Colors.blue, fontSize: 10, fontWeight: FontWeight.bold)),
                         ),
                     ]
                   ],
                 ),
               ),
             ],
           ),
           const SizedBox(height: 8),
           Text('${data['department'] ?? 'No Dept'} | ${data['email'] ?? ''}', style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.7), fontSize: 13)),
           const SizedBox(height: 8),
           Row(
             mainAxisAlignment: MainAxisAlignment.spaceBetween,
             children: [
               Text('Exp: ${data['yearsOfExperience'] ?? '0'} years', style: TextStyle(fontSize: 12, color: theme.disabledColor)),
               Text('Last Login: $formattedDate', style: TextStyle(fontSize: 12, color: theme.disabledColor)),
             ],
           )
        ],
      ),
    );
  }

  // --- Feedback Tab ---

  Widget _buildFeedbackTab(ThemeData theme) {
    return Column(
      children: [
        _buildFeedbackFilterBar(theme),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('feedback').orderBy('timestamp', descending: true).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text("No feedback found"));
              }

              final feedbacks = snapshot.data!.docs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final name = (data['fullName'] as String?)?.toLowerCase() ?? '';
                final dept = (data['department'] as String?) ?? '';
                final search = _feedbackSearchController.text.toLowerCase();
                final rating = (data['rating'] as num? ?? 0).toInt();

                final matchesSearch = name.contains(search) || dept.toLowerCase().contains(search);
                final matchesDept = _feedbackDeptFilter == null || dept == _feedbackDeptFilter;
                final matchesRating = _feedbackRatingFilter == null || rating == _feedbackRatingFilter;

                return matchesSearch && matchesDept && matchesRating;
              }).toList();

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: feedbacks.length,
                itemBuilder: (context, index) {
                  final data = feedbacks[index].data() as Map<String, dynamic>;
                  return _buildFeedbackCard(data, theme);
                },
              );
            },
          ),
        ),
        _buildExportButton('Export Feedback', () => _exportFeedback(context), theme),
      ],
    );
  }

  Widget _buildFeedbackFilterBar(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: theme.scaffoldBackgroundColor,
      child: Column(
        children: [
          TextField(
            controller: _feedbackSearchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search feedback...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: theme.cardColor,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
               Expanded(
                 child: _buildDropdown(
                   value: _feedbackDeptFilter,
                   hint: 'Department',
                   items: ['Cardiology', 'Orthopaedics', 'Neurology', 'Oncology', 'General Surgery'], // Example
                   onChanged: (val) => setState(() => _feedbackDeptFilter = val),
                   theme: theme
                 ),
               ),
               const SizedBox(width: 12),
               Expanded(
                 child: _buildDropdown(
                   value: _feedbackRatingFilter?.toString(),
                   hint: 'Rating',
                   items: ['1', '2', '3', '4', '5'],
                   onChanged: (val) => setState(() => _feedbackRatingFilter = val != null ? int.parse(val) : null),
                   theme: theme
                 ),
               ),
               if (_feedbackDeptFilter != null || _feedbackRatingFilter != null)
                 IconButton(
                   icon: const Icon(Icons.clear),
                   onPressed: () => setState(() { _feedbackDeptFilter = null; _feedbackRatingFilter = null; }),
                 )
            ],
          )
        ],
      ),
    );
  }

  Widget _buildFeedbackCard(Map<String, dynamic> data, ThemeData theme) {
    final timestamp = (data['timestamp'] as Timestamp?)?.toDate();
    final formattedDate = timestamp != null ? DateFormat('MMM d, h:mm a').format(timestamp) : '';
    final rating = (data['rating'] as num? ?? 0).toInt();
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(data['fullName'] ?? 'Anonymous', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(width: 8),
                  Container(
                     padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                     decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
                     child: Text((data['department'] ?? 'Unknown').toUpperCase(), style: TextStyle(color: theme.disabledColor, fontSize: 10, fontWeight: FontWeight.bold)),
                   ),
                ],
              ),
              Row(
                children: List.generate(5, (index) => Icon(
                  index < rating ? Icons.star : Icons.star_border,
                  size: 16,
                  color: Colors.amber,
                )),
              )
            ],
          ),
          const SizedBox(height: 12),
          Container(
             padding: const EdgeInsets.all(12),
             width: double.infinity,
             decoration: BoxDecoration(
               color: theme.scaffoldBackgroundColor,
               borderRadius: BorderRadius.circular(8),
             ),
             child: Column(
               crossAxisAlignment: CrossAxisAlignment.start,
               children: [
                 Text('"${data['improvementText'] ?? ''}"', style: const TextStyle(fontStyle: FontStyle.italic)),
                 if ((data['additionalFeedback'] ?? '').isNotEmpty) ...[
                   const SizedBox(height: 8),
                   Divider(height: 1, color: theme.dividerColor),
                   const SizedBox(height: 8),
                   Text(data['additionalFeedback'], style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface.withValues(alpha: 0.8))),
                 ]
               ],
             ),
          ),
          const SizedBox(height: 8),
          Text(formattedDate, style: TextStyle(fontSize: 12, color: theme.disabledColor)),
        ],
      ),
    );
  }

  // --- Newsletters Tab ---
  Widget _buildNewslettersTab(ThemeData theme) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('newsletters').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text("No newsletters found"));
        }

        final newsletters = snapshot.data!.docs;
        newsletters.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;
          final aDate = (aData['createdAt'] as Timestamp?)?.toDate() ?? DateTime(2000);
          final bDate = (bData['createdAt'] as Timestamp?)?.toDate() ?? DateTime(2000);
          return bDate.compareTo(aDate);
        });

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: ElevatedButton.icon(
                onPressed: () => _showAddNewsletterDialog(context),
                icon: const Icon(Icons.add),
                label: const Text('Add Newsletter Manually'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  backgroundColor: const Color(0xFF0080FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: newsletters.length,
                separatorBuilder: (context, index) => const Divider(),
                itemBuilder: (context, index) {
                  final doc = newsletters[index];
                  final data = doc.data() as Map<String, dynamic>;
                  return _buildNewsletterAdminCard(doc.id, data, theme);
                },
              ),
            ),
          ],
        );
      },
    );
  }

  void _showAddNewsletterDialog(BuildContext context) {
    final titleController = TextEditingController();
    final summaryController = TextEditingController();
    final imageUrlController = TextEditingController();
    final readMoreLinkController = TextEditingController();
    bool isActive = true;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Add Newsletter Manually'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: titleController, decoration: const InputDecoration(labelText: 'Title')),
                    const SizedBox(height: 8),
                    TextField(controller: summaryController, decoration: const InputDecoration(labelText: 'Summary'), maxLines: 3),
                    const SizedBox(height: 8),
                    TextField(controller: imageUrlController, decoration: const InputDecoration(labelText: 'Image URL')),
                    const SizedBox(height: 8),
                    TextField(controller: readMoreLinkController, decoration: const InputDecoration(labelText: 'Read More Link (Optional)')),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      title: const Text('Active Immediately'),
                      value: isActive,
                      onChanged: (val) => setState(() => isActive = val),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0080FF), foregroundColor: Colors.white),
                  onPressed: () async {
                    if (titleController.text.isEmpty || summaryController.text.isEmpty) return;
                    await FirebaseFirestore.instance.collection('newsletters').add({
                      'title': titleController.text,
                      'summary': summaryController.text,
                      'imageUrl': imageUrlController.text,
                      'readMoreLink': readMoreLinkController.text,
                      'isActive': isActive,
                      'createdAt': FieldValue.serverTimestamp(),
                    });
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('Save Newsletter'),
                ),
              ],
            );
          }
        );
      }
    );
  }

  Widget _buildNewsletterAdminCard(String id, Map<String, dynamic> data, ThemeData theme) {
    final isActive = data['isActive'] == true;
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
    final formattedDate = createdAt != null ? DateFormat('MMM d, yyyy h:mm a').format(createdAt) : 'Unknown Date';

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: data['imageUrl'] != null && data['imageUrl'].toString().isNotEmpty
          ? ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: CachedNetworkImage(
                imageUrl: data['imageUrl'],
                width: 50,
                height: 50,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(width: 50, height: 50, color: Colors.grey.shade900, child: const Center(child: SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white30)))),
                errorWidget: (context, url, error) => Container(width: 50, height: 50, color: Colors.grey),
              ),
            )
          : Container(width: 50, height: 50, color: Colors.grey, child: const Icon(Icons.image, color: Colors.white)),
      title: Text(data['title'] ?? 'No Title', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(formattedDate, style: TextStyle(fontSize: 12, color: theme.disabledColor)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Switch(
            value: isActive,
            onChanged: (val) {
              FirebaseFirestore.instance.collection('newsletters').doc(id).update({'isActive': val});
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete Newsletter?'),
                  content: const Text('This cannot be undone.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                    TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                  ],
                ),
              );
              if (confirm == true) {
                FirebaseFirestore.instance.collection('newsletters').doc(id).delete();
              }
            },
          ),
        ],
      ),
    );
  }

  // --- Common ---

  Widget _buildDropdown({required String? value, required String hint, required List<String> items, required Function(String?) onChanged, required ThemeData theme}) {
    return Container(
       padding: const EdgeInsets.symmetric(horizontal: 12),
       decoration: BoxDecoration(
         color: theme.cardColor,
         borderRadius: BorderRadius.circular(12),
         border: Border.all(color: theme.dividerColor),
       ),
       child: DropdownButtonHideUnderline(
         child: DropdownButton<String>(
           value: items.contains(value) ? value : null,
           hint: Text(hint, style: TextStyle(color: theme.disabledColor, fontSize: 13)),
           isExpanded: true,
           icon: const Icon(Icons.arrow_drop_down),
           items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 13)))).toList(),
           onChanged: onChanged,
         ),
       ),
    );
  }

  Widget _buildExportButton(String label, VoidCallback onPressed, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: theme.scaffoldBackgroundColor,
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.download),
          label: Text(label),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0080FF),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
    );
  }

  // --- Export Logic ---

  Future<void> _exportUsers(BuildContext context) async {
    final snapshot = await FirebaseFirestore.instance.collection('users').get();
    var excel = Excel.createExcel();
    Sheet sheet = excel['Sheet1'];

    sheet.appendRow([
      TextCellValue('Full Name'), TextCellValue('Email'), TextCellValue('Department'), 
      TextCellValue('Position'), TextCellValue('Medical College'), TextCellValue('Speciality'), 
      TextCellValue('Role'), TextCellValue('Created At'), TextCellValue('Last Login'), TextCellValue('Login Count')
    ]);

    for (var doc in snapshot.docs) {
      final data = doc.data();
      sheet.appendRow([
        TextCellValue(data['fullName'] ?? ''),
        TextCellValue(data['email'] ?? ''),
        TextCellValue(data['department'] ?? ''),
        TextCellValue(data['position'] ?? ''),
        TextCellValue(data['medicalCollege'] ?? ''),
        TextCellValue(data['speciality'] ?? ''),
        TextCellValue(data['role'] ?? 'user'),
        TextCellValue((data['createdAt'] as Timestamp?)?.toDate().toString() ?? ''),
        TextCellValue((data['lastLogin'] as Timestamp?)?.toDate().toString() ?? ''),
        IntCellValue((data['loginCount'] as num? ?? 0).toInt()),
      ]);
    }

    final fileBytes = excel.save();
    if (fileBytes != null) {
      if (kIsWeb) {
        // On web, trigger download via anchor element
        // ignore: avoid_web_libraries_in_flutter
        // For now, show a snackbar; full web download would need dart:html
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Export is available on mobile app only.')),
          );
        }
      } else {
        final directory = await getApplicationDocumentsDirectory();
        final file = File('${directory.path}/users_export.xlsx');
        await file.writeAsBytes(fileBytes);
        await ShareUtils.shareFiles([XFile(file.path)], text: 'Users Export');
      }
    }
  }

  Future<void> _exportFeedback(BuildContext context) async {
    final snapshot = await FirebaseFirestore.instance.collection('feedback').get();
    var excel = Excel.createExcel();
    Sheet sheet = excel['Sheet1'];

    sheet.appendRow([
       TextCellValue('Full Name'), TextCellValue('Email'), TextCellValue('Department'), 
       TextCellValue('Rating'), TextCellValue('Improvement'), TextCellValue('Additional Feedback'), 
       TextCellValue('Timestamp'), TextCellValue('App Version')
    ]);

    for (var doc in snapshot.docs) {
      final data = doc.data();
      sheet.appendRow([
        TextCellValue(data['fullName'] ?? ''),
        TextCellValue(data['email'] ?? ''),
        TextCellValue(data['department'] ?? ''),
        IntCellValue((data['rating'] as num? ?? 0).toInt()),
        TextCellValue(data['improvementText'] ?? ''),
        TextCellValue(data['additionalFeedback'] ?? ''),
        TextCellValue((data['timestamp'] as Timestamp?)?.toDate().toString() ?? ''),
        TextCellValue(data['appVersion'] ?? ''),
      ]);
    }

    final fileBytes = excel.save();
    if (fileBytes != null) {
      if (kIsWeb) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Export is available on mobile app only.')),
          );
        }
      } else {
        final directory = await getApplicationDocumentsDirectory();
        final file = File('${directory.path}/feedback_export.xlsx');
        await file.writeAsBytes(fileBytes);
        await ShareUtils.shareFiles([XFile(file.path)], text: 'Feedback Export');
      }
    }
  }
}
