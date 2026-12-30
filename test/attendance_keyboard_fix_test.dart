import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:safesite_app/app/theme/app_theme.dart';
import 'package:safesite_app/modules/attendance/qr_scanner_view.dart';

void main() {
  tearDown(() {
    Get.reset();
  });

  testWidgets(
    'Manual worker code sheet handles keyboard dismiss and sheet close without TextEditingController-after-dispose error',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(375, 667));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.light,
          home: QrScannerView(
            scannerBuilder: (ctx, onScan) =>
                const ColoredBox(color: Colors.black),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Open manual worker code input sheet
      await tester.tap(find.text('手動輸入編號'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('manual_worker_code_field')), findsOneWidget);

      // 2. Type worker code while keyboard is active
      await tester.enterText(
        find.byKey(const Key('manual_worker_code_field')),
        'DEMO-W-099',
      );
      await tester.pump();

      // 3. Tap inside the sheet title area to dismiss keyboard -> sheet MUST stay open & retain text!
      await tester.tap(find.text('手動輸入人員編號查詢'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('manual_worker_code_field')), findsOneWidget);
      expect(find.text('DEMO-W-099'), findsOneWidget);

      // 4. Close the sheet while animating out -> MUST NOT throw "used after being disposed"
      await tester.tap(find.text('取消'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('manual_worker_code_field')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
