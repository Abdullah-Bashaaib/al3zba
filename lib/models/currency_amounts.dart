/// Cash denomination rules used by calculations and formatting alike.
class CurrencyAmounts {
  static const int yerUnit = 100;

  static bool usesHundreds(String currency) {
    final code = currency.trim().toUpperCase();
    return code == 'YER' || code == 'ر.ي';
  }

  static double normalize(double amount, String currency) {
    if (!usesHundreds(currency) || !amount.isFinite) return amount;
    final units = (amount / yerUnit).round();
    return (units * yerUnit).toDouble();
  }

  /// Largest remainder allocation: assign whole units first, then assign
  /// leftover units to the highest remainders (member order breaks ties).
  static Map<String, double> allocateYer(
    double total,
    Map<String, double> weights,
  ) {
    final units = (total / yerUnit).round();
    if (units <= 0 || weights.isEmpty) return const {};
    final totalWeight = weights.values.fold(0.0, (sum, weight) => sum + weight);
    if (totalWeight <= 0 || !totalWeight.isFinite) return const {};

    final ids = weights.keys.toList();
    final quotas = ids.map((id) => units * (weights[id]! / totalWeight)).toList();
    final shares = quotas.map((quota) => quota.floor()).toList();
    final rank = List<int>.generate(ids.length, (index) => index)
      ..sort((a, b) {
        final byRemainder = (quotas[b] - shares[b]).compareTo(quotas[a] - shares[a]);
        return byRemainder == 0 ? a.compareTo(b) : byRemainder;
      });
    final remaining = units - shares.fold(0, (sum, share) => sum + share);
    for (var i = 0; i < remaining; i++) {
      shares[rank[i]]++;
    }
    return {
      for (var i = 0; i < ids.length; i++) ids[i]: (shares[i] * yerUnit).toDouble(),
    };
  }
}
