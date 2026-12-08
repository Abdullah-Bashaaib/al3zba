import 'currency_amounts.dart';
import 'member.dart';

enum SplitType {
  equalAll, // مقسم بالتساوي على جميع الأعضاء
  equalSelected, // مقسم بالتساوي على أعضاء محددين
  customAmounts, // مبالغ مخصصة لكل عضو
}

class ExpenseItem {
  final String id;
  final String title; // مثل: الراشن، الكهرباء، الماء، الغاز، صيانة البيت، أخرى
  final double totalCost; // التكلفة الإجمالية
  final SplitType splitType;
  final List<String> includedMemberIds; // للأعضاء المحددين عند التقسيم
  final Map<String, double> customShares; // {memberId: shareAmount}
  final String? paidByMemberId; // من دفع المبلغ (null = لم يحدد / الصندوق)
  final String? notes;
  final DateTime? date;

  const ExpenseItem({
    required this.id,
    required this.title,
    this.totalCost = 0.0,
    this.splitType = SplitType.equalAll,
    this.includedMemberIds = const [],
    this.customShares = const {},
    this.paidByMemberId,
    this.notes,
    this.date,
  });

  double amountForCurrency(String currency) =>
      CurrencyAmounts.normalize(totalCost, currency);

  double getShareForMember(
    String memberId,
    List<Member> allMembers, [
    String currency = 'YER',
  ]) {
    if (totalCost <= 0 || !totalCost.isFinite) return 0.0;

    final weights = <String, double>{
      for (final member in allMembers)
        if (splitType == SplitType.equalAll ||
            (splitType == SplitType.equalSelected &&
                includedMemberIds.contains(member.id)))
          member.id: 1.0,
    };

    if (splitType == SplitType.customAmounts) {
      if (!CurrencyAmounts.usesHundreds(currency)) {
        return customShares[memberId] ?? 0.0;
      }
      for (final member in allMembers) {
        final share = customShares[member.id] ?? 0.0;
        if (share > 0 && share.isFinite) weights[member.id] = share;
      }
      // A custom split entered with incomplete amounts in an older version
      // must not silently charge members for the unassigned difference.
      final assigned = weights.values.fold(0.0, (sum, share) => sum + share);
      return CurrencyAmounts.allocateYer(assigned, weights)[memberId] ?? 0.0;
    }

    if (!weights.containsKey(memberId)) return 0.0;
    if (CurrencyAmounts.usesHundreds(currency)) {
      return CurrencyAmounts.allocateYer(totalCost, weights)[memberId] ?? 0.0;
    }
    return totalCost / weights.length;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'totalCost': totalCost,
        'splitType': splitType.name,
        'includedMemberIds': includedMemberIds,
        'customShares': customShares,
        'paidByMemberId': paidByMemberId,
        'notes': notes,
        'date': date?.toIso8601String(),
      };

  factory ExpenseItem.fromJson(Map<String, dynamic> json) => ExpenseItem(
        id: json['id'] as String,
        title: json['title'] as String,
        totalCost: (json['totalCost'] as num?)?.toDouble() ?? 0.0,
        splitType: SplitType.values.firstWhere(
          (e) => e.name == json['splitType'],
          orElse: () => SplitType.equalAll,
        ),
        includedMemberIds: (json['includedMemberIds'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        customShares: (json['customShares'] as Map<String, dynamic>?)?.map(
              (k, v) => MapEntry(k, (v as num).toDouble()),
            ) ??
            const {},
        paidByMemberId: json['paidByMemberId'] as String?,
        notes: json['notes'] as String?,
        date: json['date'] != null
            ? DateTime.tryParse(json['date'] as String)
            : null,
      );

  ExpenseItem copyWith({
    String? id,
    String? title,
    double? totalCost,
    SplitType? splitType,
    List<String>? includedMemberIds,
    Map<String, double>? customShares,
    String? paidByMemberId,
    String? notes,
    DateTime? date,
  }) {
    return ExpenseItem(
      id: id ?? this.id,
      title: title ?? this.title,
      totalCost: totalCost ?? this.totalCost,
      splitType: splitType ?? this.splitType,
      includedMemberIds: includedMemberIds ?? this.includedMemberIds,
      customShares: customShares ?? this.customShares,
      paidByMemberId: paidByMemberId ?? this.paidByMemberId,
      notes: notes ?? this.notes,
      date: date ?? this.date,
    );
  }
}
