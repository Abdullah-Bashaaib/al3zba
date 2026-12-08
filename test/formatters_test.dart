import 'package:al3zba/models/expense_item.dart';
import 'package:al3zba/providers/ezba_provider.dart';
import 'package:al3zba/services/storage_service.dart';
import 'package:al3zba/utils/formatters.dart';
import 'package:al3zba/widgets/expense_cards_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('display rounds to the nearest hundred and groups thousands', () {
    expect(EzbaFormatters.formatDisplayAmount(66666.66), '66,700');
    expect(EzbaFormatters.formatDisplayAmount(66649.99), '66,600');
    expect(EzbaFormatters.formatDisplayAmount(66650), '66,700');
    expect(EzbaFormatters.formatDisplayAmount(999999.99), '1,000,000');
    expect(EzbaFormatters.formatDisplayAmount(-66666.66), '-66,700');
    expect(EzbaFormatters.formatDisplayAmount(-49.99), '0');
    expect(EzbaFormatters.formatDisplayCurrency(66666.66), '66,700 YER');
  });

  test('copy, export and edit paths keep their precision', () {
    expect(EzbaFormatters.formatCurrency(66666.66), '66,666.66 YER');
    expect(EzbaFormatters.formatAmount(1000), '1,000');
    expect(EzbaFormatters.formatAmountForEditing(66666.66), '66666.66');
    expect(EzbaFormatters.formatAmountForEditing(1000), '1000');
  });
  testWidgets('expense card displays rounded value without changing the total', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.init();
    final provider = EzbaProvider(storage);
    addTearDown(provider.dispose);
    provider.saveExpenseItem(
      const ExpenseItem(
        id: 'test-expense',
        title: 'Test expense',
        totalCost: 66666.66,
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: Scaffold(body: ExpenseCardsView())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('66,700 YER'), findsOneWidget);
    expect(provider.totalExpenses, 66666.66);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
