import 'package:al3zba/models/expense_item.dart';
import 'package:al3zba/models/ezba_period.dart';
import 'package:al3zba/providers/ezba_provider.dart';
import 'package:al3zba/services/pdf_service.dart';
import 'package:al3zba/services/storage_service.dart';
import 'package:al3zba/utils/formatters.dart';
import 'package:al3zba/widgets/expense_cards_view.dart';
import 'package:al3zba/widgets/settlement_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initializeDateFormatting('ar'));
  test('display rounds to the nearest hundred and groups thousands', () {
    expect(EzbaFormatters.formatAmount(66666.66), '66,700');
    expect(EzbaFormatters.formatAmount(66649.99), '66,600');
    expect(EzbaFormatters.formatAmount(66650), '66,700');
    expect(EzbaFormatters.formatAmount(999999.99), '1,000,000');
    expect(EzbaFormatters.formatAmount(-66666.66), '-66,700');
    expect(EzbaFormatters.formatAmount(-49.99), '0');
    expect(EzbaFormatters.formatCurrency(66666.66), '66,700 YER');
  });

  test('shares the YER rule across output and edit paths, but preserves other currencies', () {
    expect(EzbaFormatters.formatCurrency(66666.66, 'SAR'), '66,666.66 SAR');
    expect(EzbaFormatters.formatAmount(1000), '1,000');
    expect(EzbaFormatters.parseAmount('66,700'), 66700.0);
    expect(EzbaFormatters.parseAmount('NaN'), isNull);
    expect(EzbaFormatters.parseAmount('٦٦٬٦٦٦٫٦٦'), 66666.66);
    expect(EzbaFormatters.parseAmount('66,70'), isNull);
    expect(EzbaFormatters.formatAmountForEditing(66666.66, 'YER'), '66,700');
    expect(EzbaFormatters.formatAmountForEditing(1000, 'SAR'), '1000');
  });
  test('generates a PDF using the same YER amounts as settlement', () async {
    final period = EzbaPeriod.createDefault().copyWith(items: [
      const ExpenseItem(
        id: 'pdf-expense',
        title: 'PDF expense',
        totalCost: 66666.66,
        paidByMemberId: 'house',
      ),
    ]);
    expect(period.totalExpenses, 66700.0);
    expect(period.calculateSettlements().every((s) => s.amount % 100 == 0),
        isTrue);
    final pdf = await PdfService.generateEzbaPdf(period);
    expect(String.fromCharCodes(pdf.take(4)), '%PDF');
  });

  testWidgets('expense card uses the rounded total without rewriting the source amount', (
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
    expect(provider.totalExpenses, 66700.0);
    expect(provider.items.single.totalCost, 66666.66);
    final report = provider.generateWhatsAppSummary();
    expect(report, contains('66,700 YER'));
    expect(report, contains(EzbaFormatters.roundingNotice('YER')!));
    provider.updateCurrency('SAR');
    expect(EzbaFormatters.roundingNotice('SAR'), isNull);
    expect(provider.generateWhatsAppSummary(), isNot(contains('لأقرب 100 ر.ي')));
    expect(report, isNot(contains('66,666.66')));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('copying a settlement includes the YER rounding notice', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final provider = EzbaProvider(await StorageService.init());
    addTearDown(provider.dispose);
    provider.saveExpenseItem(
      const ExpenseItem(
        id: 'copy-test',
        title: 'Copy test',
        totalCost: 66666.66,
        paidByMemberId: 'house',
      ),
    );
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: Scaffold(body: SettlementView())),
      ),
    );
    await tester.pumpAndSettle();
    final copy = find.text('نسخ تفاصيل التسوية الكاملة');
    await tester.ensureVisible(copy);
    await tester.tap(copy);
    await tester.pumpAndSettle();

    expect(copied, contains(EzbaFormatters.roundingNotice('YER')!));
    await tester.pumpWidget(const SizedBox.shrink());
  });

}
