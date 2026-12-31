import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/patrol_charts.dart';
import '../../../shared/widgets/stat_card.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/domain/app_user.dart';
import '../../auth/presentation/auth_home_screen.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../members/presentation/members_screen.dart';
import '../../schedule/presentation/schedule_screen.dart';
import '../data/dashboard_repository.dart';
import '../domain/dashboard_stats.dart';

/// Admin Dashboard displaying live KPIs, **member duty roster**, **monthly stats**,
/// and **offline vs online Bar & Pie charts** read directly from SQLite.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({
    super.key,
    required this.user,
    required this.authRepository,
    this.dashboardRepository,
  });

  final AppUser user;
  final AuthRepository authRepository;
  final DashboardRepository? dashboardRepository;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late final DashboardRepository _repo;
  AdminDashboardStats? _stats;
  bool _loading = true;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _repo = widget.dashboardRepository ?? DashboardRepository();
    _load();
  }

  Future<void> _load() async {
    await widget.authRepository.seedDefaultsIfNeeded();
    await _repo.seedOperationalDataIfNeeded();
    final stats = await _repo.loadAdminStats();
    if (!mounted) return;
    setState(() {
      _stats = stats;
      _loading = false;
    });
  }

  Future<void> _toggleOnline() async {
    final current = _stats?.isOnline ?? true;
    final next = !current;
    await _repo.setOnline(next);
    int synced = 0;
    if (next) {
      synced = await _repo.syncAllPending();
    }
    await _load();
    if (!mounted) return;
    if (synced > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Synced $synced pending SQLite queue item(s).')),
      );
    }
  }

  Future<void> _syncNow() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    final synced = await _repo.syncAllPending();
    await _load();
    if (!mounted) return;
    setState(() => _syncing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          synced == 0 ? 'All SQLite records are already synced.' : 'Synced $synced item(s).',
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

  @override
  Widget build(BuildContext context) {
    final stats = _stats;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppTheme.blackBackground,
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            tooltip: (stats?.isOnline ?? true) ? 'Switch Offline' : 'Switch Online',
            icon: Icon(
              (stats?.isOnline ?? true) ? Icons.wifi_rounded : Icons.wifi_off_rounded,
              color: (stats?.isOnline ?? true)
                  ? AppTheme.onlineColor
                  : AppTheme.offlineColor,
            ),
            onPressed: stats == null ? null : _toggleOnline,
          ),
          IconButton(
            tooltip: 'Schedule & Balance',
            icon: const Icon(Icons.calendar_month_rounded),
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ScheduleScreen(currentUserId: widget.user.id),
                ),
              );
              if (mounted) _load();
            },
          ),
          IconButton(
            tooltip: 'Manage Members',
            icon: const Icon(Icons.groups_rounded),
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const MembersScreen()),
              );
              if (mounted) _load();
            },
          ),
          IconButton(
            tooltip: 'Account & Password',
            icon: const Icon(Icons.manage_accounts_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AuthHomeScreen(
                    user: widget.user,
                    authRepository: widget.authRepository,
                  ),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _logout,
          ),
        ],
      ),
      body: _loading || stats == null
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.cyanSecondary),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Header banner with Sync Now action
                  Card(
                    color: AppTheme.navyPrimary,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Welcome, ${widget.user.name}',
                                  style: textTheme.titleMedium?.copyWith(
                                    color: AppTheme.textWhite,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    StatusChip(
                                      label: widget.user.role.label,
                                      color: AppTheme.cyanSecondary,
                                      icon: Icons.admin_panel_settings_outlined,
                                    ),
                                    StatusChip(
                                      label: stats.isOnline ? 'Online' : 'Offline Mode',
                                      color: stats.isOnline
                                          ? AppTheme.onlineColor
                                          : AppTheme.offlineColor,
                                      icon: stats.isOnline
                                          ? Icons.cloud_done_outlined
                                          : Icons.wifi_off_rounded,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          FilledButton.icon(
                            onPressed: _syncing ? null : _syncNow,
                            icon: const Icon(Icons.sync_rounded, size: 18),
                            label: Text(
                              stats.syncDistribution.pendingQueueCount > 0
                                  ? 'Sync (${stats.syncDistribution.pendingQueueCount})'
                                  : 'Synced',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2x2 KPI Grid
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          label: 'Active Members',
                          value: '${stats.totalMembers}',
                          icon: Icons.groups_rounded,
                          color: AppTheme.cyanSecondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          label: 'Shifts Completed',
                          value: '${stats.completedShifts}/${stats.totalShifts}',
                          icon: Icons.task_alt_rounded,
                          color: AppTheme.electricBlue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          label: 'Attendance Rate',
                          value: '${stats.overallAttendanceRate.toStringAsFixed(0)}%',
                          icon: Icons.fact_check_outlined,
                          color: AppTheme.onlineColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          label: 'Open Incidents',
                          value: '${stats.openIncidents}',
                          icon: Icons.warning_amber_rounded,
                          color: AppTheme.warningColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Offline vs Online Bar Chart (monthly SQLite stats)
                  OfflineOnlineBarChart(monthlyStats: stats.monthlyStats),
                  const SizedBox(height: 16),

                  // Offline vs Online Pie Chart (global SQLite sync ratio)
                  OfflineOnlinePieChart(distribution: stats.syncDistribution),
                  const SizedBox(height: 16),

                  // Monthly Duty Stats List
                  Text(
                    'Monthly Duty Stats (SQLite)',
                    style: textTheme.titleMedium?.copyWith(
                      color: AppTheme.textWhite,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Column(
                      children: [
                        for (var i = 0; i < stats.monthlyStats.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          _MonthlyStatTile(stat: stats.monthlyStats[i]),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Member Duty Roster
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Member Duty Roster (${stats.memberDuties.length})',
                          style: textTheme.titleMedium?.copyWith(
                            color: AppTheme.textWhite,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const MembersScreen(),
                            ),
                          );
                          if (mounted) _load();
                        },
                        icon: const Icon(Icons.manage_accounts_outlined, size: 18),
                        label: const Text('Manage'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Column(
                      children: [
                        for (var i = 0; i < stats.memberDuties.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          _MemberDutyTile(member: stats.memberDuties[i]),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }
}

class _MonthlyStatTile extends StatelessWidget {
  const _MonthlyStatTile({required this.stat});

  final MonthlyDutyStat stat;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppTheme.navyPrimary,
        foregroundColor: AppTheme.cyanSecondary,
        child: Text(
          stat.monthLabel,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
        ),
      ),
      title: Text(
        '${stat.monthKey}  •  ${stat.totalShifts} shifts',
        style: const TextStyle(color: AppTheme.textWhite, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        'Completed: ${stat.completedShifts}  •  Online: ${stat.onlineCount}  •  Offline: ${stat.offlineCount}',
        style: const TextStyle(color: AppTheme.textLightGrey, fontSize: 12),
      ),
      trailing: StatusChip(
        label: '${stat.attendanceRate.toStringAsFixed(0)}%',
        color: stat.attendanceRate >= 85
            ? AppTheme.onlineColor
            : AppTheme.warningColor,
      ),
    );
  }
}

class _MemberDutyTile extends StatelessWidget {
  const _MemberDutyTile({required this.member});

  final MemberDutySummary member;

  @override
  Widget build(BuildContext context) {
    final roleColor = switch (member.role) {
      UserRole.admin => AppTheme.cyanSecondary,
      UserRole.leader => AppTheme.electricBlue,
      UserRole.member => AppTheme.onlineColor,
    };

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: roleColor.withValues(alpha: 0.18),
        foregroundColor: roleColor,
        child: Text(
          member.name.isNotEmpty ? member.name[0].toUpperCase() : '?',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      title: Text(
        member.name,
        style: const TextStyle(color: AppTheme.textWhite, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${member.role.label} • ${member.zoneName}\nAssigned: ${member.assignedShifts}  •  Completed: ${member.completedShifts}',
        style: const TextStyle(color: AppTheme.textLightGrey, fontSize: 12),
      ),
      isThreeLine: true,
      trailing: StatusChip(
        label: member.assignedShifts == 0
            ? 'N/A'
            : '${member.attendanceRate.toStringAsFixed(0)}%',
        color: member.assignedShifts == 0
            ? AppTheme.textLightGrey
            : (member.attendanceRate >= 85
                ? AppTheme.onlineColor
                : AppTheme.warningColor),
      ),
    );
  }
}
