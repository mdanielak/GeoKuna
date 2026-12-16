import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geokuna/features/atlas/continent.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundles all region banners and mascot poses', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest.listAssets().toSet();
    final expected = <String>{
      for (final area in Continent.values) ...[
        'assets/v2/banner_${area.artId}_3.webp',
        for (final variant in [1, 2]) ...{
          'assets/v2/banner_${area.artId}_$variant.webp',
          for (final season in ['winter', 'spring', 'summer', 'autumn'])
            'assets/v2/banner_${area.artId}_${season}_$variant.webp',
        },
      ],
      for (final pose in [
        'pack',
        'sign',
        'hammock',
        'tea',
        'wave',
        'medal',
        'record',
        'compass',
        'summit',
      ])
        'assets/v2/pose_$pose.webp',
    };
    expect(expected.difference(assets), isEmpty);
  });
}
