import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:surexoglobal/models/cart_item.dart';
import 'package:surexoglobal/models/custom_request.dart';
import 'package:surexoglobal/models/order.dart';
import 'package:surexoglobal/models/product.dart';
import 'package:surexoglobal/providers/custom_request_provider.dart';
import 'package:surexoglobal/providers/user_provider.dart';
import 'package:surexoglobal/screens/account/account_screen.dart';
import 'package:surexoglobal/screens/custom_request/custom_request_screen.dart';

class _OfflineUserProvider extends UserProvider {
  @override
  String get email => '';

  @override
  Future<void> fetchOrdersFromApi() async {}
}

class _OfflineCustomRequestProvider extends CustomRequestProvider {
  @override
  Future<void> syncWithApi(String email) async {}
}

void main() {
  testWidgets('opens the selected account order with full details', (
    tester,
  ) async {
    final userProvider = _OfflineUserProvider();
    final order = OrderModel(
      id: '42',
      orderNumber: 'ORD-42',
      date: DateTime(2026, 11, 26),
      totalAmount: 1000,
      subtotal: 1000,
      status: OrderStatus.shipped,
      orderStatusRaw: 'Shipped',
      items: [
        CartItem(
          product: const Product(
            id: 'product-1',
            title: 'Order Detail Item',
            category: 'Furniture',
            subcategory: 'Living Room',
            price: 500,
            rating: 4.5,
            reviewCount: 0,
            images: [],
            description: 'Solid timber dining chair',
            specifications: {'Material': 'Solid wood'},
          ),
          quantity: 2,
          selectedColor: 'Green',
          selectedConfiguration: 'Large',
        ),
      ],
      deliveryAddress: 'Test Delivery Address',
      deliveryMethod: 'Express Delivery',
      paymentMethod: 'Card',
      trackingTimeline: const [
        TrackingStep(
          title: 'Shipped',
          timestamp: 'In Transit',
          isCompleted: true,
        ),
      ],
    );
    userProvider.orders
      ..clear()
      ..add(order);

    await tester.pumpWidget(
      ChangeNotifierProvider<UserProvider>.value(
        value: userProvider,
        child: const MaterialApp(home: AccountScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('My Orders'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('ORD-42'));
    await tester.tap(find.text('ORD-42'));
    await tester.pumpAndSettle();
    expect(find.text('Shipped'), findsWidgets);

    expect(find.text('Order Details'), findsOneWidget);
    expect(find.text('View Order Details'), findsNothing);
    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Shipped'), findsWidgets);
    expect(find.textContaining('Test Delivery Address'), findsOneWidget);
    expect(find.text('Order Detail Item'), findsOneWidget);
    expect(find.textContaining('2 ×'), findsOneWidget);
    expect(find.text('Color: Green'), findsOneWidget);
    expect(find.text('Option: Large'), findsOneWidget);
    expect(find.text('Description: Solid timber dining chair'), findsOneWidget);
    expect(find.text('Material: Solid wood'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    userProvider.dispose();
  });

  testWidgets('opens a custom request with its details', (tester) async {
    final userProvider = _OfflineUserProvider();
    final requestProvider = _OfflineCustomRequestProvider();
    requestProvider.requests.add(
      CustomProductRequest(
        id: '77',
        referenceCode: 'PRQ-77',
        productName: 'Request Detail Item',
        category: 'Electronics',
        subcategory: 'Audio',
        expectedBudget: 250,
        quantity: 3,
        specifications: 'Wireless and rechargeable',
        images: const [],
        status: 'Under Review',
        createdAt: DateTime(2026, 11, 26),
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<CustomRequestProvider>.value(
            value: requestProvider,
          ),
          ChangeNotifierProvider<UserProvider>.value(value: userProvider),
        ],
        child: const MaterialApp(home: CustomRequestScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('PRQ-77'));
    await tester.tap(find.text('PRQ-77'));
    await tester.pumpAndSettle();

    final requestDetails = find.byType(AlertDialog);
    expect(
      find.descendant(of: requestDetails, matching: find.text('Under Review')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: requestDetails,
        matching: find.text('Wireless and rechargeable'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: requestDetails, matching: find.text('Electronics')),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox());
    requestProvider.dispose();
    userProvider.dispose();
  });
}
