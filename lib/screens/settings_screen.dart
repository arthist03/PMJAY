import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/data_service.dart';
import 'auth/login_screen.dart';
import '../utils/page_transitions.dart';
import 'edit_profile_screen.dart';
import '../widgets/custom_snackbar.dart';
import '../services/update_service.dart';
import 'package:package_info_plus/package_info_plus.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Settings', style: TextStyle(color: theme.appBarTheme.foregroundColor, fontWeight: FontWeight.bold)),
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        iconTheme: theme.appBarTheme.iconTheme,
      ),
      body: Consumer<AuthService>(
        builder: (context, auth, _) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // 1. Profile Card
              _buildProfileCard(context, auth, theme, isDark),
              const SizedBox(height: 24),

              // 2. Data Management
              _buildSectionHeader('Data Management', theme),
              Consumer<DataService>(
                builder: (context, dataService, _) => _buildListTile(
                  context,
                  icon: Icons.upload_file,
                  title: 'Manage Datasets',
                  subtitle: dataService.hasUploadedData 
                      ? '${dataService.uploadedFiles.length} file(s) loaded' 
                      : 'Upload up to 3 Excel files (.xlsx)',
                  theme: theme,
                  onTap: () => _showUploadManagementDialog(context, dataService, theme),
                  trailing: dataService.isLoading 
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) 
                    : null,
                ),
              ),
              const Divider(height: 32),

              // 3. Account
              _buildSectionHeader('Account', theme),
              _buildListTile(
                context,
                icon: Icons.lock_outline,
                title: 'Change Password',
                subtitle: 'Update your login password',
                theme: theme,
                onTap: () => _showChangePasswordDialog(context, auth),
              ),
              _buildListTile(
                context,
                icon: Icons.edit_outlined,
                title: 'Edit Profile',
                subtitle: 'Update name, role, etc.',
                theme: theme,
                onTap: () {
                   Navigator.push(context, SlideUpRoute(page: const EditProfileScreen()));
                },
              ),
              const Divider(height: 32),

              // 4. About
              _buildSectionHeader('About', theme),
                FutureBuilder<PackageInfo>(
                  future: PackageInfo.fromPlatform(),
                  builder: (context, snapshot) {
                    final version = snapshot.data?.version ?? '...';
                    return _buildListTile(
                      context,
                      icon: Icons.info_outline,
                      title: 'App Version',
                      subtitle: 'Find N Claim v$version (Tap to check)',
                      theme: theme,
                      onTap: () async {
                        CustomSnackBar.show(context, 'Checking for updates...', isError: false);
                        try {
                          final info = await UpdateService.checkForUpdate();
                          if (context.mounted) {
                            if (info != null) {
                              showDialog(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Update Available'),
                                  content: Text('Version ${info['latestVersion']} is available.\n\n${info['releaseNotes']}'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                                    ElevatedButton(
                                      onPressed: () {
                                        Navigator.pop(ctx);
                                        UpdateService.launchUpdateUrl(info['apkUrl']);
                                      },
                                      child: const Text('Update'),
                                    ),
                                  ],
                                ),
                              );
                            } else {
                              CustomSnackBar.show(context, 'App is up to date', isError: false);
                            }
                          }
                        } catch (e) {
                          if (context.mounted) {
                            CustomSnackBar.show(context, 'Update check failed: $e', isError: true);
                          }
                        }
                      },
                    );
                  }
                ),
               _buildListTile(
                context,
                icon: Icons.gavel_outlined,
                title: 'Disclaimer',
                subtitle: 'Read our disclaimer',
                theme: theme,
                onTap: () => _showDisclaimerDialog(context),
              ),
              _buildListTile(
                 context,
                 icon: Icons.no_accounts_outlined,
                 title: 'Deactivate Account',
                 subtitle: 'Temporarily disable your account',
                 theme: theme,
                 onTap: () => _showDeactivationDialog(context, auth),
              ),
              _buildListTile(
                context,
                icon: Icons.security,
                title: 'Security Info',
                subtitle: 'Data privacy details',
                theme: theme,
                onTap: () => _showSecurityDialog(context),
              ),
              const SizedBox(height: 32),

              // 5. Sign Out
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => _showLogoutDialog(context, auth),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: isDark ? Colors.red.withOpacity(0.1) : const Color(0xFFFEE2E2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Sign Out', style: TextStyle(color: Colors.red, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 40),
            ],
          );
        },
      ),
    );
  }

  // ... (keep existing methods up to _showDeactivationDialog) 

  Widget _buildProfileCard(BuildContext context, AuthService auth, ThemeData theme, bool isDark) {
    // ... (keep existing)
    final initials = (auth.userName?.isNotEmpty ?? false) ? auth.userName![0].toUpperCase() : 'U';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: isDark ? [] : [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
        border: Border(left: BorderSide(color: theme.colorScheme.primary, width: 4)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: theme.colorScheme.primary,
            child: Text(initials, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: theme.colorScheme.onPrimary)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(auth.userName ?? 'User', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: theme.textTheme.titleLarge?.color)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (auth.userDepartment != null && auth.userDepartment!.isNotEmpty)
                      _buildChip(auth.userDepartment!, theme, isDark),
                    if (auth.userPosition != null && auth.userPosition!.isNotEmpty)
                      _buildChip(auth.userPosition!, theme, isDark),
                  ],
                ),
                 const SizedBox(height: 4),
                 Text(auth.currentUser?.email ?? '', style: TextStyle(color: theme.textTheme.bodySmall?.color, fontSize: 13)),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.edit_outlined, color: theme.colorScheme.primary),
            onPressed: () {
               Navigator.push(context, SlideUpRoute(page: const EditProfileScreen()));
            },
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String label, ThemeData theme, bool isDark) {
    // ... (keep existing)
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isDark ? theme.colorScheme.primary.withOpacity(0.2) : const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: isDark ? theme.colorScheme.primary.withOpacity(0.5) : const Color(0xFFBFDBFE)),
      ),
      child: Text(
        label, 
        style: TextStyle(
          fontSize: 10, 
          color: isDark ? theme.colorScheme.primary : const Color(0xFF1E40AF), 
          fontWeight: FontWeight.w500
        )
      ),
    );
  }

  Widget _buildSectionHeader(String title, ThemeData theme) {
    // ... (keep existing)
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(title.toUpperCase(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: theme.disabledColor, letterSpacing: 1.0)),
    );
  }

  Widget _buildListTile(BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
    required ThemeData theme,
    Widget? trailing,
  }) {
    // ... (keep existing)
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tileColor: theme.cardTheme.color,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: theme.colorScheme.primary.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: theme.colorScheme.primary, size: 20),
      ),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: theme.textTheme.bodyLarge?.color)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color)),
      trailing: trailing ?? Icon(Icons.chevron_right, color: theme.disabledColor, size: 20),
    );
  }

  void _showUploadManagementDialog(BuildContext context, DataService ds, ThemeData theme) {
    showDialog(
      context: context,
      builder: (ctx) {
        // Use StatefulBuilder to refresh the dialog when files are added/removed
        return StatefulBuilder(
          builder: (context, setState) {
            final files = ds.uploadedFiles;
            final canAdd = files.length < 3;
            
            return AlertDialog(
              title: const Text('Manage Datasets'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (files.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20.0),
                        child: Text(
                          'No files uploaded yet.\nUpload Excel (.xlsx) files to add data.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: files.length,
                          separatorBuilder: (_, __) => const Divider(),
                          itemBuilder: (context, index) {
                            final file = files[index];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.description, color: Colors.green),
                              title: Text(
                                file.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w500),
                              ),
                              subtitle: Text('${file.data.length} records'),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.red),
                                tooltip: 'Remove file',
                                onPressed: () {
                                  ds.removeUploadedFile(file);
                                  setState(() {});
                                },
                              ),
                            );
                          },
                        ),
                      ),
                    
                    const SizedBox(height: 16),
                    
                    if (ds.isLoading)
                      const LinearProgressIndicator()
                    else
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: canAdd ? () async {
                              try {
                                await ds.uploadExcelFile();
                                if (context.mounted) {
                                  setState(() {});
                                  CustomSnackBar.show(context, 'File uploaded successfully!', isError: false);
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  CustomSnackBar.show(context, e.toString(), isError: true);
                                }
                              }
                          } : null,
                          icon: const Icon(Icons.add_circle_outline),
                          label: Text(canAdd ? 'Add New File (${files.length}/3)' : 'Limit Reached (3/3)'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Done'),
                ),
              ],
            );
          }
        );
      },
    );
  }

  void _showChangePasswordDialog(BuildContext context, AuthService auth) {
    // ... (keep existing)
    final currentPassController = TextEditingController();
    final newPassController = TextEditingController();
    final confirmPassController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Password'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
               const Text('In order to set a new password, you must verify your current one.'),
               const SizedBox(height: 16),
               TextField(
                 controller: currentPassController,
                 obscureText: true,
                 decoration: const InputDecoration(
                   labelText: 'Current Password',
                   border: OutlineInputBorder(),
                   contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                 ),
               ),
               const SizedBox(height: 12),
               TextField(
                 controller: newPassController,
                 obscureText: true,
                 decoration: const InputDecoration(
                   labelText: 'New Password',
                   border: OutlineInputBorder(),
                   contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                 ),
               ),
               const SizedBox(height: 12),
               TextField(
                 controller: confirmPassController,
                 obscureText: true,
                 decoration: const InputDecoration(
                   labelText: 'Confirm New Password',
                   border: OutlineInputBorder(),
                   contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                 ),
               ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
               final current = currentPassController.text;
               final newPass = newPassController.text;
               final confirm = confirmPassController.text;

               if (current.isEmpty) {
                 CustomSnackBar.show(context, 'Please enter your current password', isError: true);
                 return;
               }
               if (newPass.length < 6) {
                 CustomSnackBar.show(context, 'New password must be at least 6 characters', isError: true);
                 return;
               }
               if (newPass != confirm) {
                 CustomSnackBar.show(context, 'New passwords do not match', isError: true);
                 return;
               }
               
               Navigator.pop(ctx); // Close dialog

               // Call auth service
               final success = await auth.changePassword(current, newPass);
               if (success && context.mounted) {
                 CustomSnackBar.show(context, 'Password updated successfully', isError: false);
               }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  void _showDisclaimerDialog(BuildContext context) {
    // ... (keep existing)
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Disclaimer'),
         content: const SingleChildScrollView(
          child: Text(
            'This application is intended for reference and educational purposes only. '
            'It is designed to assist medical professionals in identifying potential PMJAY packages '
            'but does NOT guarantee pre-authorization or claim approval.\n\n'
            'The final decision regarding package eligibility, coding, and claims rests with the '
            'insurance provider and government authorities. Users are advised to verify all information '
            'against official guidelines.',
            style: TextStyle(fontSize: 14, height: 1.5),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  void _showSecurityDialog(BuildContext context) {
    // ... (keep existing)
     showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Security Info'),
        content: const Text(
          'Your data privacy is important to us.\n\n'
          '• Dataset uploads are processed locally on your device.\n'
          '• Profile information is stored securely in the cloud.\n'
          '• No patient data is collected or transmitted by this app.',
          style: TextStyle(fontSize: 14, height: 1.5),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
  }

  void _showLogoutDialog(BuildContext context, AuthService auth) {
    // ... (keep existing)
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx); // Close dialog
              auth.signOut();
              Navigator.of(context).pushAndRemoveUntil(
                SlideUpRoute(page: const LoginScreen()),
                (route) => false,
              );
            },
            child: const Text('Sign Out', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
  void _showDeactivationDialog(BuildContext context, AuthService auth) {
    // ... (keep existing)
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Deactivate Account?'),
        content: const Text(
          'Your account will be disabled but your data will be kept safe. '
          'You will be logged out immediately.\n\n'
          'To reactivate, simply log in again with your credentials.',
          style: TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await auth.deactivateAccount();
              if (success && context.mounted) {
                 Navigator.of(context).pushAndRemoveUntil(
                   SlideUpRoute(page: const LoginScreen()),
                   (route) => false,
                 );
                 CustomSnackBar.show(context, 'Account deactivated. See you soon!', isError: false);
              }
            },
            child: const Text('Deactivate', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
