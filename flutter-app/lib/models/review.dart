import '../core/constants/api_endpoints.dart';

class ProductReview {
  final int id;
  final String productId;
  final String productName;
  final String name;
  final double rating;
  final String title;
  final String comment;
  final String avatar;
  final String date;
  final String status;

  const ProductReview({
    required this.id,
    required this.productId,
    required this.productName,
    required this.name,
    required this.rating,
    required this.title,
    required this.comment,
    required this.avatar,
    required this.date,
    required this.status,
  });

  factory ProductReview.fromJson(Map<String, dynamic> json) {
    return ProductReview(
      id: (json['id'] as num?)?.toInt() ?? 0,
      productId: json['productId']?.toString() ?? '',
      productName: json['productName']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Customer',
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      title: json['title']?.toString() ?? '',
      comment: json['comment']?.toString() ?? '',
      avatar: ApiEndpoints.resolveImageUrl(
        json['avatar']?.toString(),
        fallback:
            'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150&q=80',
      ),
      date: json['date']?.toString() ?? 'Recent',
      status: json['status']?.toString() ?? 'Approved',
    );
  }

  String get reviewerName => name;
  String get formattedDate => date;
}
