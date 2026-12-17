import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/property_model.dart';
import 'package:mobile/services/property_service.dart';
import 'package:mobile/widgets/home/home_cards.dart';

void main() {
  testWidgets('featured property card fits a narrow home carousel', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    const property = PropertyModel(
      id: 1,
      title: 'Prambanan Village - Tipe 85 (2 Lantai)',
      category: 'Prambanan Village',
      location:
          'Prambanan Village III, Area Sawah, Bugisan, Kec. Prambanan, '
          'Kabupaten Klaten, Jawa Tengah 57454',
      price: 685000000,
      status: 'available',
      statusLabel: 'Tersedia',
      gallery: [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 254,
              height: 220,
              child: HomePromoCard(
                property: property,
                priceLabel: PropertyService().formatPrice(property.price),
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('featured property card falls back to its bundled image', (
    tester,
  ) async {
    const property = PropertyModel(
      id: 1,
      title: 'Prambanan Village - Tipe 85 (2 Lantai)',
      category: 'Prambanan Village',
      location:
          'Prambanan Village III, Area Sawah, Bugisan, Kec. Prambanan, '
          'Kabupaten Klaten, Jawa Tengah 57454',
      price: 685000000,
      status: 'available',
      statusLabel: 'Tersedia',
      gallery: [
        PropertyGalleryItem(
          id: 0,
          imageUrl:
              'http://127.0.0.1:3000/uploads/properties/prambanan_tipe_85.jpg',
          title: '',
          subtitle: '',
          details: [],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            height: 220,
            child: HomePromoCard(
              property: property,
              priceLabel: PropertyService().formatPrice(property.price),
              onTap: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final assetImages = tester
        .widgetList<Image>(find.byType(Image))
        .where(
          (image) =>
              image.image is AssetImage &&
              (image.image as AssetImage).assetName ==
                  'assets/images/prambanan_tipe_85.jpg',
        );
    expect(assetImages, isNotEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home property grid falls back to its bundled image', (
    tester,
  ) async {
    const property = PropertyModel(
      id: 1,
      title: 'Prambanan Village - Tipe 85 (2 Lantai)',
      category: 'Prambanan Village',
      location:
          'Prambanan Village III, Area Sawah, Bugisan, Kec. Prambanan, '
          'Kabupaten Klaten, Jawa Tengah 57454',
      price: 685000000,
      status: 'available',
      statusLabel: 'Tersedia',
      gallery: [
        PropertyGalleryItem(
          id: 0,
          imageUrl:
              'http://127.0.0.1:3000/uploads/properties/prambanan_tipe_85.jpg',
          title: '',
          subtitle: '',
          details: [],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            height: 400,
            child: HomePropertyGrid(
              properties: [property],
              propertyService: PropertyService(),
              onTap: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final assetImages = tester
        .widgetList<Image>(find.byType(Image))
        .where(
          (image) =>
              image.image is AssetImage &&
              (image.image as AssetImage).assetName ==
                  'assets/images/prambanan_tipe_85.jpg',
        );
    expect(assetImages, isNotEmpty);
    expect(tester.takeException(), isNull);
  });
}
