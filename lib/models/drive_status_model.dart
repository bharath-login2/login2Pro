class DriveStatusResponse {
  final bool status;
  final bool data;
  final String message;

  DriveStatusResponse({
    required this.status,
    required this.data,
    required this.message,
  });

  factory DriveStatusResponse.fromJson(Map<String, dynamic> json) {
    return DriveStatusResponse(
      status: json['status'] ?? false,
      data: json['data'] ?? false,
      message: json['message'] ?? '',
    );
  }
}
