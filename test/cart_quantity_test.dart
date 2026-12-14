import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tessera/tarz/cart/tarz_cart_controller.dart';
import 'package:tessera/tarz/data/cart_mapper.dart';
import 'package:tessera/tarz/data/tarz_mock_cart.dart';
import 'package:tessera/tarz/data/tarz_product_assets.dart';
import 'package:tessera/tarz/models/tarz_cart_item.dart';
import 'package:tessera/tarz/models/tarz_product_preview.dart';
import 'package:tessera/tarz/widgets/cart/tarz_cart_item_tile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Cart quantity parsing and state', () {
    setUp(() {
      TarzCartController.instance.resetForTest();
    });

    test('CartMapper parses integer and string quantities', () {
      final result = CartMapper.fromResponse({
        'items': [
          {
            'product': {
              '_id': 'prod-1',
              'name': 'Kətan Don',
              'price': 50,
            },
            'quantity': 5,
          },
          {
            'productId': 'prod-2',
            'name': 'Köynək',
            'price': 30,
            'quantity': '3',
          },
        ],
      });

      expect(result.items.length, 2);
      expect(result.items[0].quantity, 5);
      expect(result.items[1].quantity, 3);
    });

    test('CartMapper skips orphaned items with null product/productId and legacy cart_1', () {
      expect(TarzMockCart.demoItems(), isEmpty);

      final result = CartMapper.fromResponse({
        'items': [
          {
            '_id': 'subdoc-orphan-1',
            'product': null,
            'quantity': 1,
          },
          {
            '_id': 'subdoc-orphan-2',
            'productId': null,
            'name': 'Old Deleted Item',
            'price': 90,
            'quantity': 1,
          },
          {
            '_id': 'cart_1',
            'name': 'Brown Check Asymmetric Wrap Skirt',
            'price': 90,
            'quantity': 1,
          },
          {
            '_id': 'subdoc-valid',
            'product': 'prod-valid-1',
            'name': 'Real Product',
            'price': 45,
            'quantity': 2,
          },
        ],
      });

      expect(result.items.length, 1);
      expect(result.items.first.productId, 'prod-valid-1');
      expect(result.items.first.quantity, 2);
    });

    test('TarzCartController tracks quantity and summary price on + / -',
        () async {
      final controller = TarzCartController.instance;
      const dress = TarzProductPreview(
        id: 'dress-1',
        title: 'Yay Donu',
        brand: 'Tessera',
        priceLabel: '50 ₼',
      );

      for (var i = 0; i < 5; i++) {
        await controller.addFromProduct(dress, size: 'M');
      }

      expect(controller.items.length, 1);
      expect(controller.items.first.quantity, 5);
      expect(controller.totalQuantity, 5);
      expect(controller.itemCountLabel, '5 məhsul');
      expect(controller.buildSummary(includeGiftWrap: false).totalManat, 250);

      await controller.incrementQuantity(controller.items.first.id);
      expect(controller.items.first.quantity, 6);
      expect(controller.totalQuantity, 6);
      expect(controller.buildSummary(includeGiftWrap: false).totalManat, 300);

      await controller.decrementQuantity(controller.items.first.id);
      expect(controller.items.first.quantity, 5);
      expect(controller.totalQuantity, 5);
      expect(controller.buildSummary(includeGiftWrap: false).totalManat, 250);
    });
  });

  group('TarzCartItemTile quantity stepper', () {
    testWidgets('shows quantity and triggers + and - callbacks',
        (tester) async {
      var incremented = 0;
      var decremented = 0;

      const item = TarzCartItem(
        id: 'dress-1_M',
        productId: 'dress-1',
        title: 'Yay Donu',
        brand: 'Tessera',
        priceLabel: '50 ₼',
        imageAsset: TarzProductAssets.nikeV5Rnr,
        priceManat: 50,
        quantity: 5,
        size: 'M',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TarzCartItemTile(
              item: item,
              onIncrement: () => incremented++,
              onDecrement: () => decremented++,
            ),
          ),
        ),
      );

      expect(find.text('5'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pump();
      expect(incremented, 1);

      await tester.tap(find.byIcon(Icons.remove_rounded));
      await tester.pump();
      expect(decremented, 1);
    });

    testWidgets('disables decrement when quantity is 1', (tester) async {
      var decremented = 0;

      const item = TarzCartItem(
        id: 'dress-1_M',
        productId: 'dress-1',
        title: 'Yay Donu',
        brand: 'Tessera',
        priceLabel: '50 ₼',
        imageAsset: TarzProductAssets.nikeV5Rnr,
        priceManat: 50,
        quantity: 1,
        size: 'M',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TarzCartItemTile(
              item: item,
              onIncrement: () {},
              onDecrement: () => decremented++,
            ),
          ),
        ),
      );

      expect(find.text('1'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.remove_rounded));
      await tester.pump();
      expect(decremented, 0);
    });
  });
}

