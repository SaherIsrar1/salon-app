import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:moments_salon/core/theme/app_colors.dart';
import 'package:moments_salon/core/widgets/logo_mark.dart';

void main() {
  testWidgets('the brand logo SVG loads and renders at different sizes', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(children: [LogoMark(size: 160), LogoMark(size: 56), LogoMark(size: 44)]),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SvgPicture), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  test('the logo file is bundled as an asset', () async {
    final data = await rootBundle.loadString(LogoMark.assetPath);
    expect(data, contains('<svg'));
    expect(data.length, greaterThan(50000));
  });

  test('brand magenta matches the website colour #A5196F', () {
    expect(AppColors.rose, const Color(0xFFA5196F));
  });
}
