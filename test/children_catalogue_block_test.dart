import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tessera/tarz/data/tarz_catalogue_assets.dart';
import 'package:tessera/tarz/models/plp_category_option.dart';
import 'package:tessera/tarz/models/tarz_children_catalogue_block.dart';
import 'package:tessera/tarz/widgets/catalogue/children_catalogue_block.dart';

Widget _wrapAtWidth(double width, Widget child) {
  return MaterialApp(
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  const sampleSub = PlpCategoryOption(id: 'sub-1', name: 'Geyim');

  testWidgets(
    'portrait oglan block aligns topCenter and scales height proportionally on 390px width',
    (tester) async {
      var blockTapped = false;
      PlpCategoryOption? tappedSub;

      const oglan = TarzChildrenCatalogueBlock(
        categoryId: 'oglan',
        title: 'Oğlan',
        subcategories: [sampleSub],
        backgroundColor: Color(0xFFE8F5E9),
        imageAsset: TarzCatalogueAssets.childrenOglanlar,
        imageOnLeft: true,
        imageAlignment: Alignment.topCenter,
        imageAspectRatio: 216 / 261,
      );

      await tester.pumpWidget(
        _wrapAtWidth(
          390,
          ChildrenCatalogueBlock(
            data: oglan,
            onBlockTap: () => blockTapped = true,
            onSubcategoryTap: (opt) => tappedSub = opt,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final imageFinder = find.byType(Image);
      expect(imageFinder, findsOneWidget);
      final image = tester.widget<Image>(imageFinder);
      expect(image.alignment, Alignment.topCenter);
      expect(image.width, double.infinity);

      final blockSize = tester.getSize(find.byType(ChildrenCatalogueBlock));
      expect(blockSize.width, 390);
      expect(blockSize.height, closeTo(195 / (216 / 261), 0.1)); // ~235.63

      await tester.tap(find.text('Geyim'));
      expect(tappedSub, sampleSub);

      await tester.tap(find.text('Oğlan'));
      expect(blockTapped, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'portrait qiz block aligns topCenter and scales height proportionally on 390px width',
    (tester) async {
      const qiz = TarzChildrenCatalogueBlock(
        categoryId: 'qiz',
        title: 'Qız',
        subcategories: [sampleSub],
        backgroundColor: Color(0xFFE3F2FD),
        imageAsset: TarzCatalogueAssets.childrenQizlar,
        imageOnLeft: false,
        imageAlignment: Alignment.topCenter,
        imageAspectRatio: 213 / 261,
      );

      await tester.pumpWidget(
        _wrapAtWidth(
          390,
          ChildrenCatalogueBlock(
            data: qiz,
            onBlockTap: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final image = tester.widget<Image>(find.byType(Image));
      expect(image.alignment, Alignment.topCenter);
      expect(image.width, double.infinity);

      final blockSize = tester.getSize(find.byType(ChildrenCatalogueBlock));
      expect(blockSize.width, 390);
      expect(blockSize.height, closeTo(195 / (213 / 261), 0.1)); // ~238.94
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'landscape korpe block keeps 168px height and center alignment',
    (tester) async {
      var blockTapped = false;

      const korpe = TarzChildrenCatalogueBlock(
        categoryId: 'korpe',
        title: 'Körpə',
        subcategories: [sampleSub],
        backgroundColor: Color(0xFFFFF3E0),
        imageAsset: TarzCatalogueAssets.childrenKorpeler,
        imageOnLeft: true,
        imageAlignment: Alignment.center,
        imageAspectRatio: null,
      );

      await tester.pumpWidget(
        _wrapAtWidth(
          390,
          ChildrenCatalogueBlock(
            data: korpe,
            onBlockTap: () => blockTapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final image = tester.widget<Image>(find.byType(Image));
      expect(image.alignment, Alignment.center);
      expect(image.width, double.infinity);

      final blockSize = tester.getSize(find.byType(ChildrenCatalogueBlock));
      expect(blockSize.width, 390);
      expect(blockSize.height, 168);

      await tester.tap(find.text('Körpə'));
      expect(blockTapped, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
