class RentWorkTypeModel {
  final List<WorkType> data;
  final bool status;
  final String message;

  RentWorkTypeModel({
    required this.data,
    required this.status,
    required this.message,
  });

  factory RentWorkTypeModel.fromJson(Map<String, dynamic> json) =>
      RentWorkTypeModel(
        data: (json['data'] as List? ?? [])
            .map((e) => WorkType.fromJson(e))
            .toList(),
        status: json['status'] == true,
        message: (json['message'] ?? '').toString(),
      );
}

class WorkType {
  final String id;
  final String workTypeName;
  final String createdAt;

  WorkType({
    required this.id,
    required this.workTypeName,
    required this.createdAt,
  });

  factory WorkType.fromJson(Map<String, dynamic> json) => WorkType(
        id: (json['id'] ?? '').toString(),
        workTypeName: (json['work_type_name'] ?? '').toString(),
        createdAt: (json['created_at'] ?? '').toString(),
      );
}
