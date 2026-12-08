import 'package:flutter_test/flutter_test.dart';
import 'package:al3zba/models/ezba_period.dart';
import 'package:al3zba/models/expense_item.dart';
import 'package:al3zba/models/member.dart';

void main() {
  group('Ezba Calculations & Split Tests', () {
    test('Default period creates clean members and starts with empty items', () {
      final period = EzbaPeriod.createDefault();

      // Verify members matching PDF: البيت, منير, سالم, مجدي
      expect(period.members.length, 4);
      expect(period.members.map((m) => m.name).toList(), [
        'البيت',
        'منير',
        'سالم',
        'مجدي',
      ]);

      // Starts with zero/empty items so user can add custom items
      expect(period.items.isEmpty, true);
      expect(period.totalExpenses, 0.0);
    });

    test('Adding custom items and equal split calculation', () {
      final period = EzbaPeriod.createDefault();
      final rationItem = const ExpenseItem(
        id: 'ration',
        title: 'الراشن',
        totalCost: 135000.0,
        splitType: SplitType.equalAll,
      );

      final updatedPeriod = period.copyWith(items: [rationItem]);

      // Verify total expenses = 135,000 YER
      expect(updatedPeriod.totalExpenses, 135000.0);

      // Two remainder units are split in member order; no riyals disappear.
      final shares = updatedPeriod.members
          .map((member) => updatedPeriod.getMemberTotalShare(member.id))
          .toList();
      expect(shares, [33800.0, 33800.0, 33700.0, 33700.0]);
      expect(shares.reduce((a, b) => a + b), updatedPeriod.totalExpenses);

    });

    test('Custom split and selective split calculations', () {
      final members = [
        const Member(id: '1', name: 'أحمد'),
        const Member(id: '2', name: 'خالد'),
        const Member(id: '3', name: 'طارق'),
      ];

      // Item split only between أحمد and خالد (60,000 / 2 = 30,000 each)
      final selectiveItem = const ExpenseItem(
        id: 'i1',
        title: 'فاتورة إنترنت',
        totalCost: 60000.0,
        splitType: SplitType.equalSelected,
        includedMemberIds: ['1', '2'],
      );

      expect(selectiveItem.getShareForMember('1', members), 30000.0);
      expect(selectiveItem.getShareForMember('2', members), 30000.0);
      expect(selectiveItem.getShareForMember('3', members), 0.0);

      // Custom shares
      final customItem = const ExpenseItem(
        id: 'i2',
        title: 'أغراض خاصة',
        totalCost: 10000.0,
        splitType: SplitType.customAmounts,
        customShares: {
          '1': 6000.0,
          '2': 4000.0,
          '3': 0.0,
        },
      );

      expect(customItem.getShareForMember('1', members), 6000.0);
      expect(customItem.getShareForMember('2', members), 4000.0);
      expect(customItem.getShareForMember('3', members), 0.0);
    });

    test('Settlement calculations when one member pays for all', () {
      final members = [
        const Member(id: 'house', name: 'البيت'),
        const Member(id: 'munir', name: 'منير'),
        const Member(id: 'salem', name: 'سالم'),
        const Member(id: 'majdi', name: 'مجدي'),
      ];

      // Majdi paid 135,000 for ration
      final items = [
        const ExpenseItem(
          id: 'ration',
          title: 'الراشن',
          totalCost: 135000.0,
          splitType: SplitType.equalAll,
          paidByMemberId: 'majdi',
        ),
      ];

      final period = EzbaPeriod(
        id: 'test',
        title: 'حساب تجريبي',
        members: members,
        items: items,
      );

      expect(period.getMemberNetBalance('majdi'), 101300.0);
      expect(period.getMemberNetBalance('house'), -33800.0);
      expect(period.getMemberNetBalance('munir'), -33800.0);
      expect(period.getMemberNetBalance('salem'), -33700.0);

      final settlements = period.calculateSettlements();
      expect(settlements.map((s) => s.toMemberName), everyElement('مجدي'));
      expect(settlements.map((s) => s.amount), [33800.0, 33800.0, 33700.0]);
      expect(period.calculateDetailedSettlements().map((s) => s.totalToPay),
          [33800.0, 33800.0, 33700.0]);
      final dollarPeriod = period.copyWith(currency: 'USD');
      expect(dollarPeriod.getMemberTotalShare('majdi'), 33750.0);
      expect(dollarPeriod.getMemberNetBalance('majdi'), 101250.0);

    });
    test('rounds all YER totals and reconciles a custom split', () {
      final period = EzbaPeriod.createDefault();
      const receipt = ExpenseItem(
        id: 'bill',
        title: 'Cash receipt',
        totalCost: 66666.66,
        splitType: SplitType.customAmounts,
        customShares: {'house': 33333.33, 'munir': 33333.33},
        paidByMemberId: 'house',
      );
      final active = period.copyWith(items: [receipt]);
      expect(active.totalExpenses, 66700.0);
      expect(active.getMemberTotalPaid('house'), 66700.0);
      expect(active.getMemberTotalShare('house'), 33400.0);
      expect(active.getMemberTotalShare('munir'), 33300.0);
      expect(active.calculateSettlements().single.amount, 33300.0);
      expect(active.calculateDetailedSettlements().single.totalToPay, 33300.0);
      expect(receipt.toJson()['totalCost'], 66666.66);

      final legacy = active.copyWith(items: [
        receipt.copyWith(customShares: {'house': 20000.0, 'munir': 4000.0}),
      ]);
      expect(active.hasIncompleteYerSplits, isFalse);
      expect(legacy.getMemberTotalShare('munir'), 4000.0);
      expect(legacy.hasIncompleteYerSplits, isTrue);
    });

    test('allocates selected shares, including cases below one note per member', () {
      final active = EzbaPeriod.createDefault().copyWith(items: [
        const ExpenseItem(
          id: 'tiny',
          title: 'Cash',
          totalCost: 50.0,
          splitType: SplitType.equalSelected,
          includedMemberIds: ['munir', 'salem', 'majdi'],
          paidByMemberId: 'house',
        ),
      ]);
      expect(active.totalExpenses, 100.0);
      expect(active.members.map((m) => active.getMemberTotalShare(m.id)),
          [0.0, 100.0, 0.0, 0.0]);
      expect(active.calculateSettlements().single.amount, 100.0);
    });
    test('balanced opening balances stay balanced after rounding', () {
      final period = EzbaPeriod.createDefault().copyWith(members: [
        const Member(id: 'a', name: 'A', initialBalance: 50.0),
        const Member(id: 'b', name: 'B', initialBalance: 50.0),
        const Member(id: 'c', name: 'C', initialBalance: -100.0),
      ]);
      expect(period.members.map((m) => period.getMemberNetBalance(m.id)),
          [100.0, 0.0, -100.0]);
      expect(period.calculateSettlements().single.amount, 100.0);
    });
  });
}
