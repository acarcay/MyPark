import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoopzone_mobile/main.dart';

void main() {
  testWidgets('MyParkZone renders login screen', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: HoopZoneApp(),
      ),
    );
    await tester.pump();

    expect(find.text('MYPARKZONE'), findsOneWidget);
  });
}
