import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:surexoglobal/models/custom_request.dart';
import 'package:surexoglobal/providers/custom_request_provider.dart';
import 'package:surexoglobal/providers/user_provider.dart';
import 'package:surexoglobal/screens/custom_request/custom_request_screen.dart';

class _SuccessfulCustomRequestProvider extends CustomRequestProvider {
  @override
  Future<void> syncWithApi(String email) async {}

  @override
  Future<CustomProductRequest?> submitRequest({
    required String productName,
    required String category,
    required String subcategory,
    required double expectedBudget,
    required int quantity,
    required String specifications,
    List<String> images = const [],
    required String fullName,
    required String email,
    required String mobile,
    String location = '',
    String contactPreference = '',
  }) async {
    return CustomProductRequest(
      id: 'PRQ-1',
      referenceCode: 'PRQ-1',
      productName: productName,
      category: category,
      subcategory: subcategory,
      expectedBudget: expectedBudget,
      quantity: quantity,
      specifications: specifications,
      images: images,
      status: 'Under Review',
      createdAt: DateTime(2026),
    );
  }
}

class _TestUserProvider extends UserProvider {
  @override
  String get email => '';

  @override
  Future<void> fetchOrdersFromApi() async {}
}

void main() {
  testWidgets('clears request fields after successful submission', (
    tester,
  ) async {
    final requestProvider = _SuccessfulCustomRequestProvider();
    final userProvider = _TestUserProvider();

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

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Test Product');
    await tester.enterText(fields.at(1), '100');
    await tester.enterText(fields.at(2), '2');
    await tester.enterText(fields.at(3), 'Test specifications');

    final categoryDropdown = find.byType(DropdownButtonFormField<String>).first;
    await tester.ensureVisible(categoryDropdown);
    await tester.pumpAndSettle();
    await tester.tap(categoryDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Furniture').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Submit Product Request'));
    await tester.pumpAndSettle();

    for (var index = 0; index < 4; index++) {
      final field = tester.widget<TextFormField>(fields.at(index));
      expect(field.controller!.text, isEmpty);
    }
    expect(find.text('Select category'), findsOneWidget);
    expect(find.text('Select subcategory'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    requestProvider.dispose();
    userProvider.dispose();
  });
}
