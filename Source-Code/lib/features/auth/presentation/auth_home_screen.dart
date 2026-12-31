import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validation/auth_validators.dart';
import '../../../shared/widgets/nightcore_shield_logo.dart';
import '../../../shared/widgets/status_chip.dart';
import '../data/auth_repository.dart';
import '../domain/app_user.dart';
import 'auth_screen.dart';

/// Role-aware post-authentication home screen.
///
/// Full 5-tab Dashboard / Schedule / Attendance / Incidents / Analytics shell
/// will build on top of this in Milestones M2–M6.
class AuthHomeScreen extends StatefulWidget {
  const AuthHomeScreen({
    super.key,
    required this.user,
    required this.authRepository,
  });

  final AppUser user;
  final AuthRepository authRepository;

  @override
  State<AuthHomeScreen> createState() => _AuthHomeScreenState();
}

class _AuthHomeScreenState extends State<AuthHomeScreen> {
  late AppUser _user;
  bool _isOnline = true;
  int _pendingSyncCount = 0;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _refreshStatus();
  }

  Future<void> _refreshStatus() async {
    final online = await widget.authRepository.isOnline();
    final pending = await widget.authRepository.getPendingSyncCount();
    final current = await widget.authRepository.getCurrentUser();
    if (!mounted) return;
    setState(() {
      _isOnline = online;
      _pendingSyncCount = pending;
      if (current != null) _user = current;
    });
  }

  Future<void> _toggleOnline() async {
    final next = !_isOnline;
    await widget.authRepository.setOnline(next);
    int synced = 0;
    if (next) {
      synced = await widget.authRepository.syncPendingQueue();
    }
    await _refreshStatus();
    if (!mounted) return;
    if (synced > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Synced $synced queued operation(s) in SQLite.')),
      );
    }
  }

  Future<void> _syncNow() async {
    final synced = await widget.authRepository.syncPendingQueue();
    await _refreshStatus();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          synced == 0 ? 'All records are up to date.' : 'Synced $synced item(s).',
        ),
      ),
    );
  }

  Future<void> _logout() async {
    await widget.authRepository.logout();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => AuthScreen(authRepository: widget.authRepository),
      ),
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final formKey = GlobalKey<FormState>();
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? error;

    final updated = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.cardBlueGrey,
          title: const Text('Change Password'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (error != null) ...[
                    Text(error!, style: const TextStyle(color: AppTheme.dangerColor)),
                    const SizedBox(height: 8),
                  ],
                  TextFormField(
                    controller: currentCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Current Password'),
                    validator: (v) =>
                        (v ?? '').isEmpty ? 'Enter current password' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: newCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'New Password',
                      helperText: '8+ chars with 1 letter & 1 number',
                    ),
                    validator: AuthValidators.validatePassword,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: confirmCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Confirm Password'),
                    validator: (v) =>
                        AuthValidators.validateConfirmPassword(v, newCtrl.text),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                setDialogState(() => error = null);
                if (!(formKey.currentState?.validate() ?? false)) return;
                try {
                  await widget.authRepository.changePassword(
                    userId: _user.id,
                    currentPassword: currentCtrl.text,
                    newPassword: newCtrl.text,
                  );
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop(true);
                  }
                } on AuthException catch (e) {
                  setDialogState(() => error = e.message);
                }
              },
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );

    currentCtrl.dispose();
    newCtrl.dispose();
    confirmCtrl.dispose();

    if (updated == true && mounted) {
      await _refreshStatus();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password updated with a fresh random salt in SQLite.'),
        ),
      );
    }
  }

  List<String> _permissionsFor(UserRole role) {
    return switch (role) {
      UserRole.admin => const [
          'Manage users, roles, and patrol zones',
          'Schedule & assign shifts across all sectors',
          'Triage incidents, send broadcasts & inspect sync queue',
          'View full community SQL analytics',
        ],
      UserRole.leader => const [
          'Schedule & assign shifts within your zone',
          'Verify attendance check-in/out logs',
          'Triage & resolve reported incidents',
          'Send broadcast alerts & view zone analytics',
        ],
      UserRole.member => const [
          'View assigned patrol shifts',
          'Check in / check out shift attendance',
          'Report neighborhood incidents offline or online',
          'Receive alerts & view personal duty stats',
        ],
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final roleColor = switch (_user.role) {
      UserRole.admin => AppTheme.cyanSecondary,
      UserRole.leader => AppTheme.electricBlue,
      UserRole.member => AppTheme.onlineColor,
    };

    return Scaffold(
      backgroundColor: AppTheme.blackBackground,
      appBar: AppBar(
        title: const Text('Patrol Account'),
        actions: [
          IconButton(
            tooltip: _isOnline ? 'Switch to Offline' : 'Switch to Online',
            icon: Icon(
              _isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
              color: _isOnline ? AppTheme.onlineColor : AppTheme.offlineColor,
            ),
            onPressed: _toggleOnline,
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _logout,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const NightcoreShieldLogo(size: 72, glowIntensity: 0.65),
                  const SizedBox(height: 12),
                  Text(
                    _user.name,
                    style: textTheme.headlineSmall?.copyWith(
                      color: AppTheme.textWhite,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '@${_user.username} • ${_user.email}',
                    style: textTheme.bodySmall?.copyWith(color: AppTheme.textLightGrey),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      StatusChip(
                        label: _user.role.label,
                        color: roleColor,
                        icon: Icons.verified_user_outlined,
                      ),
                      StatusChip(
                        label: _user.syncState == SyncState.synced
                            ? 'Synced'
                            : 'Pending Sync',
                        color: _user.syncState == SyncState.synced
                            ? AppTheme.onlineColor
                            : AppTheme.offlineColor,
                        icon: _user.syncState == SyncState.synced
                            ? Icons.cloud_done_outlined
                            : Icons.sync_problem_rounded,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Role Permissions (${_user.role.label})',
                    style: textTheme.titleMedium?.copyWith(
                      color: AppTheme.textWhite,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final perm in _permissionsFor(_user.role))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_outline, size: 18, color: roleColor),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              perm,
                              style: textTheme.bodySmall?.copyWith(
                                color: AppTheme.textLightGrey,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.sync_rounded, color: AppTheme.cyanSecondary),
              title: Text('Pending Sync Queue: $_pendingSyncCount'),
              subtitle: Text(
                _isOnline
                    ? 'Online mode active — changes save directly as synced'
                    : 'Offline mode active — mutations queue in SQLite sync_queue',
              ),
              trailing: TextButton(
                onPressed: _syncNow,
                child: const Text('Sync Now'),
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _showChangePasswordDialog,
            icon: const Icon(Icons.lock_reset_rounded),
            label: const Text('Change Password'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}
