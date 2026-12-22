import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tessera/routes/app_routes.dart';
import 'package:tessera/services/order_service.dart';
import 'package:tessera/tarz/models/tarz_order.dart';
import 'package:tessera/tarz/theme/tarz_theme.dart';
import 'package:tessera/tarz/widgets/profile/order_tracking_bottom_sheet.dart';
import 'package:tessera/tarz/widgets/profile/tarz_profile_orders_section.dart';

void main() {
  group('OrderService.parseRemoteOrder', () {
    test('parses populated and flat subOrders[].items with metadata', () {
      final order = OrderService.parseRemoteOrder({
        '_id': 'ord-1234567890',
        'status': 'PENDING',
        'paymentStatus': 'PAID',
        'deliveryType': 'DELIVERY',
        'totalAmount': 195.0,
        'createdAt': '2026-12-20T10:00:00.000Z',
        'shippingAddress': {
          'street': 'Nizami küç. 10',
          'city': 'Bakı',
          'zipCode': 'AZ1000',
        },
        'subOrders': [
          {
            'items': [
              {
                'product': {
                  '_id': 'prod-populated-1',
                  'name': 'Qara pencək',
                  'price': 80,
                  'slug': 'qara-pencek',
                  'brandId': {'name': 'Tessera Studio'},
                  'images': [
                    {'url': 'https://cdn.example.com/jacket.jpg'},
                  ],
                },
                'quantity': 2,
                'size': 'M',
                'color': 'Qara',
              },
            ],
          },
          {
            'items': [
              {
                'productId': 'prod-flat-2',
                'title': 'Kətan köynək',
                'price': 35,
                'quantity': 1,
                'imageUrl': 'https://cdn.example.com/shirt.jpg',
                'size': 'L',
                'color': 'Ağ',
              },
            ],
          },
        ],
      });

      expect(order.id, 'ord-1234567890');
      expect(order.fromBackend, isTrue);
      expect(order.itemCount, 3);
      expect(order.items, hasLength(2));

      final first = order.items[0];
      expect(first.productId, 'prod-populated-1');
      expect(first.title, 'Qara pencək');
      expect(first.quantity, 2);
      expect(first.priceManat, 80.0);
      expect(first.imageUrl, 'https://cdn.example.com/jacket.jpg');
      expect(first.size, 'M');
      expect(first.color, 'Qara');
      expect(first.slug, 'qara-pencek');
      expect(first.brand, 'Tessera Studio');

      final second = order.items[1];
      expect(second.productId, 'prod-flat-2');
      expect(second.title, 'Kətan köynək');
      expect(second.quantity, 1);
      expect(second.priceManat, 35.0);
      expect(second.imageUrl, 'https://cdn.example.com/shirt.jpg');
      expect(second.size, 'L');
      expect(second.color, 'Ağ');

      final roundTripped = TarzOrder.fromJson(order.toJson());
      expect(roundTripped.items, hasLength(2));
      expect(roundTripped.items.first.productId, 'prod-populated-1');
      expect(
        roundTripped.items.first.imageUrl,
        'https://cdn.example.com/jacket.jpg',
      );
    });
  });

  group('TarzOrder.effectiveStatus', () {
    test('marks unpaid PENDING orders with PENDING or FAILED payment as cancelled', () {
      final pendingPayment = OrderService.parseRemoteOrder({
        '_id': 'ord-unpaid-pending',
        'status': 'PENDING',
        'paymentStatus': 'PENDING',
        'totalAmount': 50,
      });
      expect(pendingPayment.isUnpaid, isTrue);
      expect(pendingPayment.effectiveStatus, TarzOrderStatus.cancelled);
      expect(pendingPayment.effectiveStatus.labelAz, 'Ləğv edildi');

      final failedPayment = OrderService.parseRemoteOrder({
        '_id': 'ord-unpaid-failed',
        'status': 'PENDING',
        'paymentStatus': 'FAILED',
        'totalAmount': 50,
      });
      expect(failedPayment.isUnpaid, isTrue);
      expect(failedPayment.effectiveStatus, TarzOrderStatus.cancelled);
      expect(failedPayment.effectiveStatus.labelAz, 'Ləğv edildi');
    });

    test('keeps paid PENDING orders (SUCCESS/PAID) as preparing', () {
      final paidSuccess = OrderService.parseRemoteOrder({
        '_id': 'ord-paid-success',
        'status': 'PENDING',
        'paymentStatus': 'SUCCESS',
        'totalAmount': 120,
      });
      expect(paidSuccess.isUnpaid, isFalse);
      expect(paidSuccess.effectiveStatus, TarzOrderStatus.preparing);
      expect(paidSuccess.effectiveStatus.labelAz, 'Hazırlanır');

      final paidLiteral = OrderService.parseRemoteOrder({
        '_id': 'ord-paid-literal',
        'status': 'PENDING',
        'paymentStatus': 'PAID',
        'totalAmount': 120,
      });
      expect(paidLiteral.isUnpaid, isFalse);
      expect(paidLiteral.effectiveStatus, TarzOrderStatus.preparing);
      expect(paidLiteral.effectiveStatus.labelAz, 'Hazırlanır');
    });
  });

  testWidgets(
    'TarzProfileOrdersSection shows "Ləğv edildi" badge for unpaid pending order',
    (tester) async {
      final unpaidOrder = TarzOrder(
        id: 'unpaid-order-1',
        status: TarzOrderStatus.preparing,
        deliveryMethod: TarzDeliveryMethod.delivery,
        totalManat: 75,
        itemCount: 1,
        createdAt: DateTime(2026, 12, 20),
        paymentStatus: 'PENDING',
      );
      final paidOrder = TarzOrder(
        id: 'paid-order-2',
        status: TarzOrderStatus.preparing,
        deliveryMethod: TarzDeliveryMethod.pickup,
        totalManat: 110,
        itemCount: 2,
        createdAt: DateTime(2026, 12, 21),
        paymentStatus: 'PAID',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: TarzTheme.light(),
          home: Scaffold(
            body: TarzProfileOrdersSection(orders: [unpaidOrder, paidOrder]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ləğv edildi'), findsOneWidget);
      expect(find.textContaining('Ödəniş edilmədi'), findsOneWidget);
      expect(find.text('Hazırlanır'), findsOneWidget);
      expect(find.textContaining('Ödəniş edildi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'OrderTrackingBottomSheet hides progress bar for unpaid order, shows product rows with thumbnails, and navigates to productDetails',
    (tester) async {
      ProductDetailsArgs? capturedArgs;

      final unpaidOrder = TarzOrder(
        id: 'unpaid-track-99',
        status: TarzOrderStatus.preparing,
        deliveryMethod: TarzDeliveryMethod.delivery,
        totalManat: 160,
        itemCount: 2,
        createdAt: DateTime(2026, 12, 22),
        paymentStatus: 'FAILED',
        fromBackend: false,
        items: const [
          TarzOrderItem(
            productId: 'prod-jacket-42',
            title: 'Yün palto',
            quantity: 2,
            priceManat: 80,
            imageUrl: 'https://cdn.example.com/coat.jpg',
            size: 'M',
            color: 'Boz',
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: TarzTheme.dark(),
          onGenerateRoute: (settings) {
            if (settings.name == AppRoutes.productDetails) {
              capturedArgs = settings.arguments as ProductDetailsArgs?;
              return MaterialPageRoute<void>(
                settings: settings,
                builder: (_) => const Scaffold(
                  body: Center(child: Text('Product Details Stub')),
                ),
              );
            }
            return MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                body: SingleChildScrollView(
                  child: OrderTrackingBottomSheet(order: unpaidOrder),
                ),
              ),
            );
          },
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Cancelled status card shown; preparing progress bar hidden.
      expect(find.text('Sifariş ləğv edildi'), findsOneWidget);
      expect(
        find.text('Ödəniş tamamlanmadığı üçün sifariş ləğv edildi.'),
        findsOneWidget,
      );
      expect(find.text('Hazırlanır'), findsNothing);
      expect(find.text('Hazırdır'), findsNothing);
      expect(find.text('Çatdırılıb'), findsNothing);

      // Product row renders title, subtitle, and thumbnail Image.network.
      final titleFinder = find.text('Yün palto');
      expect(titleFinder, findsOneWidget);
      expect(find.text('Say: 2 · M · Boz'), findsOneWidget);

      final imageFinder = find.byType(Image);
      expect(imageFinder, findsOneWidget);
      final imageWidget = tester.widget<Image>(imageFinder);
      final provider = imageWidget.image;
      expect(provider, isA<ResizeImage>());
      final resized = provider as ResizeImage;
      expect(resized.imageProvider, isA<NetworkImage>());
      expect(
        (resized.imageProvider as NetworkImage).url,
        'https://cdn.example.com/coat.jpg',
      );

      // Tapping product row pushes AppRoutes.productDetails with matching id.
      await tester.tap(titleFinder);
      await tester.pumpAndSettle();

      expect(capturedArgs, isNotNull);
      expect(capturedArgs!.product.id, 'prod-jacket-42');
      expect(find.text('Product Details Stub'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
