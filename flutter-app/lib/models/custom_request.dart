import 'package:intl/intl.dart';
import '../core/constants/api_endpoints.dart';

class CustomProductRequest {
  final String id;
  final String referenceCode;
  final String productName;
  final String category;
  final String subcategory;
  final String brand;
  final double expectedBudget;
  final int quantity;
  final String specifications;
  final List<String> images;
  final String status;
  final DateTime createdAt;
  final String dateDisplay;
  final String? accountId;
  final String? fullName;
  final String? email;
  final String? mobile;
  final String? location;
  final String? deliveryDate;
  final String? contactPreference;
  final String? notes;
  final double? quotation;

  const CustomProductRequest({
    required this.id,
    required this.referenceCode,
    required this.productName,
    required this.category,
    required this.subcategory,
    this.brand = '',
    required this.expectedBudget,
    required this.quantity,
    required this.specifications,
    required this.images,
    required this.status,
    required this.createdAt,
    this.dateDisplay = '',
    this.accountId,
    this.fullName,
    this.email,
    this.mobile,
    this.location,
    this.deliveryDate,
    this.contactPreference,
    this.notes,
    this.quotation,
  });

  static DateTime _parseDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return DateTime.now();

    final iso = DateTime.tryParse(trimmed);
    if (iso != null) return iso;

    for (final pattern in ['dd-MM-yyyy', 'MMM dd, yyyy', 'MMM d, yyyy']) {
      try {
        return DateFormat(pattern).parseStrict(trimmed);
      } catch (_) {}
    }
    return DateTime.now();
  }

  factory CustomProductRequest.fromJson(Map<String, dynamic> json) {
    final rawId =
        json['id']?.toString() ??
        'PRQ-${DateTime.now().millisecondsSinceEpoch % 10000}';
    final imagesList = <String>[];
    if (json['images'] is List) {
      for (final img in json['images'] as List) {
        if (img != null && img.toString().trim().isNotEmpty) {
          final resolved = ApiEndpoints.resolveImageUrl(img.toString());
          if (resolved.isNotEmpty) {
            imagesList.add(resolved);
          }
        }
      }
    }

    final dateStr =
        json['date']?.toString() ?? json['createdAt']?.toString() ?? '';
    final parsedDate = _parseDate(dateStr);

    final requirements = json['requirements']?.toString().trim() ?? '';
    final specs = json['specifications']?.toString().trim() ?? '';
    final notes = json['notes']?.toString().trim() ?? '';

    return CustomProductRequest(
      id: rawId,
      referenceCode: rawId,
      productName: json['productName']?.toString() ?? 'Custom Sourcing Request',
      category: json['category']?.toString() ?? 'General',
      subcategory: json['subcategory']?.toString() ?? '',
      brand: json['brand']?.toString() ?? '',
      expectedBudget:
          ((json['budget'] ?? json['expectedBudget']) as num?)?.toDouble() ??
          0.0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      specifications: requirements.isNotEmpty
          ? requirements
          : (specs.isNotEmpty ? specs : notes),
      images: imagesList,
      status: json['status']?.toString() ?? 'Under Review',
      createdAt: parsedDate,
      dateDisplay: dateStr,
      accountId: json['accountId']?.toString(),
      fullName: json['fullName']?.toString(),
      email: json['email']?.toString(),
      mobile: json['mobile']?.toString(),
      location: json['location']?.toString(),
      deliveryDate: json['deliveryDate']?.toString(),
      contactPreference: json['contactPreference']?.toString(),
      notes: notes.isNotEmpty ? notes : null,
      quotation: (json['quotation'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fullName': fullName ?? '',
      'email': email ?? '',
      'mobile': mobile ?? '',
      'accountId': accountId ?? '',
      'productName': productName,
      'category': category,
      'subcategory': subcategory,
      'brand': brand,
      'budget': expectedBudget,
      'quantity': quantity,
      'requirements': specifications,
      'location': location ?? '',
      'deliveryDate': deliveryDate ?? '',
      'contactPreference': contactPreference ?? '',
      'notes': notes ?? specifications,
      'images': images,
    };
  }
}
