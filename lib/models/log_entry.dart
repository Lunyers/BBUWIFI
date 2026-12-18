/// 一次认证操作的日志条目。
class LogEntry {
  const LogEntry({
    required this.time,
    required this.device,
    required this.success,
    required this.message,
    this.detail = '',
  });

  final DateTime time;
  final String device;
  final bool success;
  final String message;

  /// 门户原始响应的诊断串（敏感字段已打码，生成规则在 common/formatting.dart）。
  final String detail;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'time': time.millisecondsSinceEpoch,
        'device': device,
        'success': success,
        'message': message,
        if (detail.isNotEmpty) 'detail': detail,
      };

  factory LogEntry.fromJson(Map<String, dynamic> json) => LogEntry(
        time: DateTime.fromMillisecondsSinceEpoch(json['time'] as int? ?? 0),
        device: json['device'] as String? ?? '',
        success: json['success'] as bool? ?? false,
        message: json['message'] as String? ?? '',
        detail: json['detail'] as String? ?? '',
      );
}
