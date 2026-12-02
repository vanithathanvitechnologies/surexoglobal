import 'package:intl/intl.dart';
import '../core/constants/api_endpoints.dart';
import 'cart_item.dart';
import 'product.dart';

enum OrderStatus { placed, processing, shipped, delivered, cancelled }

class TrackingStep {
  final String title;
  final String timestamp;
  final bool isCompleted;
  final bool isCurrent;

  const TrackingStep({
    required this.title,
    required this.timestamp,
    this.isCompleted = false,
    this.isCurrent = false,
  });
}

class OrderModel {
  final String id;
  final String orderNumber;
  final DateTime date;
  final String dateDisplay;
  final double totalAmount;
  final double subtotal;
  final double discountAmount;
  final double shippingCost;
  final double taxAmount;
  final OrderStatus status;
  final String? orderStatusRaw;
  final String? paymentStatus;
  final List<CartItem> items;
  final String deliveryAddress;
  final String deliveryMethod;
  final String paymentMethod;
  final String? customerName;
  final String? customerEmail;
  final String? customerPhone;
  final String? couponCode;
  final String? orderNotes;
  final String? adminNotes;
  final int trackingStep;
  final List<TrackingStep> trackingTimeline;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.date,
    this.dateDisplay = '',
    required this.totalAmount,
    this.subtotal = 0.0,
    this.discountAmount = 0.0,
    this.shippingCost = 0.0,
    this.taxAmount = 0.0,
    required this.status,
    this.orderStatusRaw,
    this.paymentStatus,
    required this.items,
    required this.deliveryAddress,
    required this.deliveryMethod,
    required this.paymentMethod,
    this.customerName,
    this.customerEmail,
    this.customerPhone,
    this.couponCode,
    this.orderNotes,
    this.adminNotes,
    this.trackingStep = 1,
    required this.trackingTimeline,
  });

  String get statusDisplay {
    if (orderStatusRaw != null && orderStatusRaw!.isNotEmpty) {
      return orderStatusRaw!;
    }
    switch (status) {
      case OrderStatus.placed:
        return 'Order Placed';
      case OrderStatus.processing:
        return 'Processing';
      case OrderStatus.shipped:
        return 'Shipped';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  static DateTime _parseDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return DateTime.now();

    final iso = DateTime.tryParse(trimmed);
    if (iso != null) return iso;

    for (final pattern in ['MMM dd, yyyy', 'MMM d, yyyy', 'dd-MM-yyyy']) {
      try {
        return DateFormat(pattern).parseStrict(trimmed);
      } catch (_) {}
    }
    return DateTime.now();
  }

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final rawId =
        json['id']?.toString() ??
        '#${DateTime.now().millisecondsSinceEpoch % 10000}';
    final idFormatted = rawId.startsWith('#') ? rawId : '#$rawId';
    final total =
        ((json['total'] ?? json['totalPayable'] ?? json['totalAmount']) as num?)
            ?.toDouble() ??
        0.0;
    final subtotal = (json['subtotal'] as num?)?.toDouble() ?? total;
    final discountAmount = (json['discountAmount'] as num?)?.toDouble() ?? 0.0;
    final shippingCost = (json['shippingCost'] as num?)?.toDouble() ?? 0.0;
    final taxAmount = (json['taxAmount'] as num?)?.toDouble() ?? 0.0;

    final rawStatus = json['orderStatus']?.toString() ?? 'Processing';
    OrderStatus statusEnum = OrderStatus.processing;
    final lowerStatus = rawStatus.toLowerCase();
    if (lowerStatus.contains('place') || lowerStatus.contains('pending')) {
      statusEnum = OrderStatus.placed;
    } else if (lowerStatus.contains('process')) {
      statusEnum = OrderStatus.processing;
    } else if (lowerStatus.contains('ship') ||
        lowerStatus.contains('transit') ||
        lowerStatus.contains('out for')) {
      statusEnum = OrderStatus.shipped;
    } else if (lowerStatus.contains('deliver')) {
      statusEnum = OrderStatus.delivered;
    } else if (lowerStatus.contains('cancel')) {
      statusEnum = OrderStatus.cancelled;
    }

    // Step calculation (1: Placed, 2: Processing, 3: Shipped, 4: Out for Delivery, 5: Delivered)
    final stepNum =
        (json['trackingStep'] as num?)?.toInt() ??
        (statusEnum == OrderStatus.delivered
            ? 5
            : (statusEnum == OrderStatus.shipped ? 3 : 2));

    final fallbackOrderImage = ApiEndpoints.resolveImageUrl(
      json['image']?.toString(),
      fallback:
          'https://images.unsplash.com/photo-1555041469-a586c61ea9bc?w=800&q=80',
    );

    final itemsList = <CartItem>[];
    if (json['items'] is List) {
      for (final itemJson in json['items'] as List) {
        if (itemJson is Map<String, dynamic>) {
          final normalized = Map<String, dynamic>.from(itemJson);
          if ((normalized['image'] == null ||
                  normalized['image'].toString().trim().isEmpty) &&
              normalized['images'] == null) {
            normalized['image'] = fallbackOrderImage;
          }
          itemsList.add(CartItem.fromJson(normalized));
        }
      }
    }
    if (itemsList.isEmpty) {
      final qty = (json['quantity'] as num?)?.toInt() ?? 1;
      final unitPrice = qty > 0 ? (subtotal / qty) : total;
      itemsList.add(
        CartItem(
          product: Product(
            id: json['productId']?.toString() ?? 'prod-item',
            title: json['productName']?.toString() ?? 'Ordered Item',
            category: json['category']?.toString() ?? 'General',
            subcategory: '',
            price: unitPrice > 0 ? unitPrice : total,
            rating: 4.5,
            reviewCount: 0,
            images: [fallbackOrderImage],
            description: '',
          ),
          quantity: qty,
        ),
      );
    }

    final dateStr = json['date']?.toString() ?? '';
    final parsedDate = _parseDate(dateStr);

    final timeline = statusEnum == OrderStatus.cancelled
        ? [
            TrackingStep(
              title: 'Order Placed',
              timestamp: dateStr.isNotEmpty ? dateStr : 'Confirmed',
              isCompleted: true,
            ),
            const TrackingStep(
              title: 'Order Cancelled',
              timestamp: 'Cancelled',
              isCompleted: true,
              isCurrent: true,
            ),
          ]
        : [
            TrackingStep(
              title: 'Order Placed',
              timestamp: dateStr.isNotEmpty ? dateStr : 'Confirmed',
              isCompleted: stepNum >= 1,
              isCurrent: stepNum == 1,
            ),
            TrackingStep(
              title: 'Processing',
              timestamp: stepNum >= 2 ? 'In Warehouse' : 'Pending',
              isCompleted: stepNum >= 2,
              isCurrent: stepNum == 2,
            ),
            TrackingStep(
              title: 'Shipped',
              timestamp: stepNum >= 3 ? 'In Transit' : 'Pending',
              isCompleted: stepNum >= 3,
              isCurrent: stepNum == 3,
            ),
            TrackingStep(
              title: 'Out for Delivery',
              timestamp: stepNum >= 4 ? 'With Courier' : 'Pending',
              isCompleted: stepNum >= 4,
              isCurrent: stepNum == 4,
            ),
            TrackingStep(
              title: 'Delivered',
              timestamp: stepNum >= 5 ? 'Delivered' : 'Expected soon',
              isCompleted: stepNum >= 5,
              isCurrent: stepNum >= 5,
            ),
          ];

    return OrderModel(
      id: rawId,
      orderNumber: idFormatted,
      date: parsedDate,
      dateDisplay: dateStr,
      totalAmount: total,
      subtotal: subtotal,
      discountAmount: discountAmount,
      shippingCost: shippingCost,
      taxAmount: taxAmount,
      status: statusEnum,
      orderStatusRaw: rawStatus,
      paymentStatus: json['paymentStatus']?.toString(),
      items: itemsList,
      deliveryAddress:
          json['deliveryAddress']?.toString() ??
          json['address']?.toString() ??
          'Address on file',
      deliveryMethod: json['deliveryType']?.toString() ?? 'Standard Delivery',
      paymentMethod: json['paymentMethod']?.toString() ?? 'UPI',
      customerName: json['customerName']?.toString(),
      customerEmail: json['customerEmail']?.toString(),
      customerPhone: json['customerPhone']?.toString(),
      couponCode: json['couponCode']?.toString(),
      orderNotes: json['orderNotes']?.toString(),
      adminNotes: json['adminNotes']?.toString(),
      trackingStep: stepNum,
      trackingTimeline: timeline,
    );
  }
}
