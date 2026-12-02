import 'package:flutter_test/flutter_test.dart';
import 'package:surexoglobal/models/custom_request.dart';
import 'package:surexoglobal/providers/custom_request_provider.dart';

void main() {
  test('custom request provider starts without a sample request', () {
    final provider = CustomRequestProvider();

    expect(provider.requests, isEmpty);
    expect(provider.activeRequest, isNull);

    provider.dispose();
  });

  test('request without photos stays without a sample photo', () {
    final request = CustomProductRequest.fromJson({
      'id': 'PRQ-1',
      'productName': 'Custom request',
      'category': 'Furniture',
      'images': <String>[],
    });

    expect(request.images, isEmpty);
  });
}
