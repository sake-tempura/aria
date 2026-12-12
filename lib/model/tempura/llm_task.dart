// ignore_for_file: unnecessary_type_name_in_constructor

enum TempuraLlmTaskStatus { running, succeeded, failed, canceled }

class TempuraLlmTask {
  const TempuraLlmTask({
    required this.id,
    required this.purpose,
    required this.mode,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.inputPreview = '',
    this.result,
    this.error,
  });

  final String id;
  final String purpose;
  final String mode;
  final TempuraLlmTaskStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String inputPreview;
  final String? result;
  final String? error;

  Map<String, dynamic> toJson() => {
    'id': id,
    'purpose': purpose,
    'mode': mode,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'inputPreview': inputPreview,
    if (result != null) 'result': result,
    if (error != null) 'error': error,
  };

  factory TempuraLlmTask.fromJson(Map<String, dynamic> json) {
    return TempuraLlmTask(
      id: json['id'] as String? ?? '',
      purpose: json['purpose'] as String? ?? '',
      mode: json['mode'] as String? ?? '',
      status:
          TempuraLlmTaskStatus.values.asNameMap()[json['status']] ??
          TempuraLlmTaskStatus.failed,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
      inputPreview: json['inputPreview'] as String? ?? '',
      result: json['result'] as String?,
      error: json['error'] as String?,
    );
  }
}
