import 'package:flutter_test/flutter_test.dart';
import 'package:jerseytude_bill_generator/models/fabric_item.dart';
import 'package:jerseytude_bill_generator/models/order_item.dart';

void main() {
  group('Short Pant Model & Detection Tests', () {
    test('FabricItem isPant detection works for category and name', () {
      final pant1 = FabricItem(
        id: 'p1',
        name: 'Micro Poly Short Pant',
        halfSleeveOrderPrice: 160,
        fullSleeveOrderPrice: 160,
        defaultCustomerHalfPrice: 200,
        defaultCustomerFullPrice: 200,
        category: 'pant',
      );
      expect(pant1.isPant, isTrue);
      expect(pant1.orderPrice, 160.0);
      expect(pant1.customerPrice, 200.0);

      final pant2 = FabricItem(
        id: 'p2',
        name: 'China Mesh Pant',
        halfSleeveOrderPrice: 180,
        fullSleeveOrderPrice: 180,
      );
      expect(pant2.isPant, isTrue);

      final jersey = FabricItem(
        id: 'j1',
        name: 'Dry Fit Mesh',
        halfSleeveOrderPrice: 200,
        fullSleeveOrderPrice: 250,
        defaultCustomerHalfPrice: 300,
        defaultCustomerFullPrice: 350,
        category: 'jersey',
      );
      expect(jersey.isPant, isFalse);
    });

    test('OrderItem description correctly preserves short pant naming', () {
      final item = OrderItem(
        id: '1',
        description: 'Micro Poly Short Pant',
        quantity: 10,
        unitPrice: 200,
      );
      expect(item.description, contains('Short Pant'));
      expect(item.description, isNot(contains('Jersey')));
      expect(item.description, isNot(contains('Sleeve')));
    });
  });
}
