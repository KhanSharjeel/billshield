import 'package:billshield/screens/nepra_calculator_screen.dart';
import 'package:billshield/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Appliance usage is useful before entering bill details',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: NepraCalculatorScreen(applianceUnits: 351)),
      ),
    );

    expect(find.text('351 units'), findsOneWidget);
    expect(find.text('Sanctioned load (kW)'), findsNothing);
    await tester.tap(find.text('Add details from my bill'));
    await tester.pumpAndSettle();

    final units = find.widgetWithText(TextFormField, 'Total units (kWh)');
    expect(tester.widget<TextFormField>(units).controller!.text, '351.00');
    expect(find.text('Sanctioned load (kW)'), findsOneWidget);
    await tester.tap(find.text('Where do I find these on my bill?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('power capacity assigned'), findsOneWidget);

    await tester.tap(find.text('Back to monthly usage'));
    await tester.pumpAndSettle();
    expect(find.text('351 units'), findsOneWidget);
  });

  testWidgets('Estimate works on a narrow phone and keeps units when editing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.5),
          ),
          child: child!,
        ),
        home: const Scaffold(body: NepraCalculatorScreen()),
      ),
    );

    final estimate = find.text('See my estimate');
    await tester.ensureVisible(estimate);
    await tester.pumpAndSettle();
    await tester.tap(estimate);
    await tester.pumpAndSettle();
    expect(find.text('Enter the value from your bill.'), findsWidgets);
    expect(find.text('Estimated bill'), findsNothing);

    final units = find.widgetWithText(TextFormField, 'Total units (kWh)');
    await tester.ensureVisible(units);
    await tester.enterText(units, '200');
    final category = find.text('Tariff category on your bill');
    await tester.ensureVisible(category);
    await tester.pumpAndSettle();
    await tester.tap(category);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Protected').last);
    await tester.pumpAndSettle();
    final load = find.widgetWithText(TextFormField, 'Sanctioned load (kW)');
    await tester.ensureVisible(load);
    await tester.enterText(load, '2');
    final date = find.text('Bill issue date');
    await tester.ensureVisible(date);
    await tester.pumpAndSettle();
    await tester.tap(date);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(estimate);
    await tester.pumpAndSettle();
    await tester.tap(estimate);
    await tester.pumpAndSettle();

    expect(find.text('Estimated bill'), findsOneWidget);
    expect(find.text('IESCO · 200.0 units'), findsOneWidget);
    expect(find.textContaining('Protected · S.R.O.'), findsOneWidget);
    expect(find.text('Save estimate'), findsOneWidget);

    final edit = find.text('Edit inputs');
    await tester.ensureVisible(edit);
    await tester.pumpAndSettle();
    expect(edit.hitTestable(), findsOneWidget);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(units).controller!.text, '200');
  });
}
