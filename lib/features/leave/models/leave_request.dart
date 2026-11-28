import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

enum LeaveStatus {
  pending('pending', 'Pending', AppColors.warning),
  approved('approved', 'Approved', AppColors.success),
  rejected('rejected', 'Not approved', AppColors.danger),
  cancelled('cancelled', 'Cancelled', AppColors.muted);

  final String dbValue;
  final String label;
  final Color color;
  const LeaveStatus(this.dbValue, this.label, this.color);

  static LeaveStatus from(String v) => values.firstWhere((s) => s.dbValue == v, orElse: () => pending);
}

/// A staff member's leave request (a row of the `leave_requests` table).
class LeaveRequest {
  final String id;
  final String staffId;
  final String staffName;
  final DateTime start;
  final DateTime end;
  final String reason;
  final LeaveStatus status;
  final String ownerNote;

  const LeaveRequest({
    required this.id,
    required this.staffId,
    required this.staffName,
    required this.start,
    required this.end,
    required this.reason,
    required this.status,
    required this.ownerNote,
  });

  factory LeaveRequest.fromMap(Map<String, dynamic> m) => LeaveRequest(
        id: m['id'] as String,
        staffId: m['staff_id'] as String,
        staffName: ((m['staff_members'] as Map?)?['name'] as String?) ?? '',
        start: DateTime.parse(m['start_date'] as String),
        end: DateTime.parse(m['end_date'] as String),
        reason: (m['reason'] as String?) ?? '',
        status: LeaveStatus.from(m['status'] as String),
        ownerNote: (m['owner_note'] as String?) ?? '',
      );

  int get days => end.difference(start).inDays + 1;

  String get range {
    final f = DateFormat('d MMM');
    return start == end ? f.format(start) : '${f.format(start)} – ${f.format(end)}';
  }

  /// Can the staff member still withdraw it?
  bool get canCancel {
    if (status == LeaveStatus.pending) return true;
    final today = DateTime.now();
    return status == LeaveStatus.approved && start.isAfter(DateTime(today.year, today.month, today.day));
  }
}
