import 'dart:convert';

class CustomerSiteItem {
  final String id;
  final String name;
  final String address;

  const CustomerSiteItem({
    required this.id,
    required this.name,
    this.address = '',
  });

  String get value => id;

  factory CustomerSiteItem.fromJson(Map<String, dynamic> json) {
    final rawId = (json['id'] ??
            json['site_id'] ??
            json['customer_site_id'] ??
            json['SiteID'] ??
            '')
        .toString()
        .trim();
    final rawName = (json['branch_name'] ??
            json['site_name'] ??
            json['name'] ??
            json['site'] ??
            json['title'] ??
            json['location'] ??
            '')
        .toString()
        .trim();
    final rawAddress = (json['address'] ??
            json['site_address'] ??
            json['location'] ??
            '')
        .toString()
        .trim();

    return CustomerSiteItem(
      id: rawId,
      name: rawName.isNotEmpty ? rawName : rawId,
      address: rawAddress,
    );
  }
}

class CustomerStaffItem {
  final String id;
  final String name;
  final String phone;
  final String designation;

  const CustomerStaffItem({
    required this.id,
    required this.name,
    this.phone = '',
    this.designation = '',
  });

  String get value => id;

  factory CustomerStaffItem.fromJson(Map<String, dynamic> json) {
    final rawId = (json['id'] ??
            json['staff_id'] ??
            json['contact_id'] ??
            json['customer_staff_id'] ??
            json['contact_person_id'] ??
            '')
        .toString()
        .trim();
    final rawName = (json['customer_staff'] ??
            json['staff_name'] ??
            json['contact_person'] ??
            json['contact_name'] ??
            json['name'] ??
            json['full_name'] ??
            json['title'] ??
            '')
        .toString()
        .trim();
    final rawPhone = (json['phone'] ??
            json['mobile'] ??
            json['contact_no'] ??
            json['MobileNumber'] ??
            '')
        .toString()
        .trim();
    final rawDesignation =
        (json['designation'] ?? json['role'] ?? '').toString().trim();

    return CustomerStaffItem(
      id: rawId,
      name: rawName.isNotEmpty ? rawName : rawId,
      phone: rawPhone,
      designation: rawDesignation,
    );
  }
}

class CustomerSitesResponse {
  final bool status;
  final List<CustomerSiteItem> data;
  final String message;
  final String? error;

  const CustomerSitesResponse({
    required this.status,
    required this.data,
    this.message = '',
    this.error,
  });

  factory CustomerSitesResponse.fromDynamic(dynamic raw) {
    final rawList = _parseApiList(raw);
    if (rawList != null) {
      final items = rawList
          .whereType<Map>()
          .map((e) => CustomerSiteItem.fromJson(Map<String, dynamic>.from(e)))
          .where((item) => item.id.isNotEmpty || item.name.isNotEmpty)
          .toList();
      return CustomerSitesResponse(status: true, data: items);
    }

    final parsed = _parseApiMap(raw);
    if (parsed == null) {
      return const CustomerSitesResponse(
        status: false,
        data: [],
        error: 'Invalid response format',
      );
    }

    final bool ok = _isSuccessStatus(parsed['status']);
    final String msg = (parsed['message'] ?? '').toString().trim();
    final dynamic listRaw = parsed['data'] ??
        parsed['sites'] ??
        parsed['customer_sites'] ??
        parsed['result'];

    final List<CustomerSiteItem> items = [];
    if (listRaw is List) {
      for (final entry in listRaw) {
        if (entry is Map) {
          final item =
              CustomerSiteItem.fromJson(Map<String, dynamic>.from(entry));
          if (item.name.isNotEmpty || item.id.isNotEmpty) {
            items.add(item);
          }
        }
      }
    }

    final bool hasError = !ok &&
        items.isEmpty &&
        msg.isNotEmpty &&
        !msg.toLowerCase().contains('no ');

    return CustomerSitesResponse(
      status: ok,
      data: items,
      message: msg,
      error: hasError ? msg : null,
    );
  }
}

class CustomerStaffResponse {
  final bool status;
  final List<CustomerStaffItem> data;
  final String message;
  final String? error;

  const CustomerStaffResponse({
    required this.status,
    required this.data,
    this.message = '',
    this.error,
  });

  factory CustomerStaffResponse.fromDynamic(dynamic raw) {
    final rawList = _parseApiList(raw);
    if (rawList != null) {
      final items = rawList
          .whereType<Map>()
          .map((e) => CustomerStaffItem.fromJson(Map<String, dynamic>.from(e)))
          .where((item) => item.id.isNotEmpty || item.name.isNotEmpty)
          .toList();
      return CustomerStaffResponse(status: true, data: items);
    }

    final parsed = _parseApiMap(raw);
    if (parsed == null) {
      return const CustomerStaffResponse(
        status: false,
        data: [],
        error: 'Invalid response format',
      );
    }

    final bool ok = _isSuccessStatus(parsed['status']);
    final String msg = (parsed['message'] ?? '').toString().trim();
    final dynamic listRaw = parsed['data'] ??
        parsed['staff'] ??
        parsed['customer_staff'] ??
        parsed['contacts'] ??
        parsed['result'];

    final List<CustomerStaffItem> items = [];
    if (listRaw is List) {
      for (final entry in listRaw) {
        if (entry is Map) {
          final item =
              CustomerStaffItem.fromJson(Map<String, dynamic>.from(entry));
          if (item.name.isNotEmpty || item.id.isNotEmpty) {
            items.add(item);
          }
        }
      }
    }

    final bool hasError = !ok &&
        items.isEmpty &&
        msg.isNotEmpty &&
        !msg.toLowerCase().contains('no ');

    return CustomerStaffResponse(
      status: ok,
      data: items,
      message: msg,
      error: hasError ? msg : null,
    );
  }
}

List<dynamic>? _parseApiList(dynamic raw) {
  if (raw == null) return null;
  if (raw is List) return raw;
  if (raw is String) {
    final trimmed = raw.trim();
    if (trimmed.startsWith('[')) {
      final decoded = jsonDecode(trimmed);
      if (decoded is List) return decoded;
    }
  }
  return null;
}

Map<String, dynamic>? _parseApiMap(dynamic raw) {
  if (raw == null) return null;
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) return Map<String, dynamic>.from(raw);
  if (raw is String) {
    final trimmed = raw.trim();
    final startIdx = trimmed.indexOf('{');
    final endIdx = trimmed.lastIndexOf('}');
    final jsonStr = (startIdx != -1 && endIdx != -1 && endIdx >= startIdx)
        ? trimmed.substring(startIdx, endIdx + 1)
        : trimmed;
    final decoded = jsonDecode(jsonStr);
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
  }
  return null;
}

bool _isSuccessStatus(dynamic rawStatus) {
  if (rawStatus == null) return false;
  if (rawStatus == true || rawStatus == 1) return true;
  final s = rawStatus.toString().trim().toLowerCase();
  return s == 'true' || s == '1' || s == 'success';
}
