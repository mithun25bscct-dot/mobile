import '../../../core/constants/app_constants.dart';

/// Monthly patrol duty aggregation read directly from SQLite.
class MonthlyDutyStat {
  const MonthlyDutyStat({
    required this.monthKey,
    required this.monthLabel,
    required this.onlineCount,
    required this.offlineCount,
    required this.completedShifts,
    required this.scheduledShifts,
    required this.attendanceRate,
  });

  final String monthKey;
  final String monthLabel;
  final int onlineCount;
  final int offlineCount;
  final int completedShifts;
  final int scheduledShifts;
  final double attendanceRate;

  int get totalShifts => onlineCount + offlineCount;
}

/// Per-member duty & attendance summary aggregated via SQLite JOIN/GROUP BY.
class MemberDutySummary {
  const MemberDutySummary({
    required this.memberId,
    required this.name,
    required this.username,
    required this.role,
    required this.zoneName,
    required this.assignedShifts,
    required this.completedShifts,
    required this.presentCount,
    required this.attendanceRate,
  });

  final String memberId;
  final String name;
  final String username;
  final UserRole role;
  final String zoneName;
  final int assignedShifts;
  final int completedShifts;
  final int presentCount;
  final double attendanceRate;
}

/// Combined Online (synced) vs Offline (pending) totals across SQLite tables.
class SyncDistribution {
  const SyncDistribution({
    required this.onlineCount,
    required this.offlineCount,
    required this.pendingQueueCount,
  });

  final int onlineCount;
  final int offlineCount;
  final int pendingQueueCount;

  int get total => onlineCount + offlineCount;

  double get onlineRatio => total == 0 ? 1.0 : onlineCount / total;
  double get offlineRatio => total == 0 ? 0.0 : offlineCount / total;
}

/// Full snapshot powering the Admin Dashboard screen.
class AdminDashboardStats {
  const AdminDashboardStats({
    required this.isOnline,
    required this.totalMembers,
    required this.totalZones,
    required this.totalShifts,
    required this.completedShifts,
    required this.openIncidents,
    required this.overallAttendanceRate,
    required this.monthlyStats,
    required this.memberDuties,
    required this.syncDistribution,
  });

  final bool isOnline;
  final int totalMembers;
  final int totalZones;
  final int totalShifts;
  final int completedShifts;
  final int openIncidents;
  final double overallAttendanceRate;
  final List<MonthlyDutyStat> monthlyStats;
  final List<MemberDutySummary> memberDuties;
  final SyncDistribution syncDistribution;
}
