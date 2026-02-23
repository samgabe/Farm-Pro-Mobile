class DashboardSummary {
  const DashboardSummary({
    required this.totalAnimals,
    required this.sickAnimals,
    required this.upcomingVaccinations,
    required this.monthlyGrossRevenue,
    required this.monthlyVatCollected,
  });

  final int totalAnimals;
  final int sickAnimals;
  final int upcomingVaccinations;
  final double monthlyGrossRevenue;
  final double monthlyVatCollected;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      totalAnimals: _toInt(json['totalAnimals']),
      sickAnimals: _toInt(json['sickAnimals']),
      upcomingVaccinations: _toInt(json['upcomingVaccinations']),
      monthlyGrossRevenue:
          _toDouble(json['monthlyGrossRevenue'] ?? json['monthlyRevenue']),
      monthlyVatCollected: _toDouble(json['monthlyVATCollected']),
    );
  }
}

class InsightItem {
  const InsightItem({
    required this.category,
    required this.title,
    required this.detail,
    required this.severity,
  });

  final String category;
  final String title;
  final String detail;
  final String severity;

  factory InsightItem.fromJson(Map<String, dynamic> json) {
    return InsightItem(
      category: (json['category'] ?? 'General').toString(),
      title: (json['title'] ?? '').toString(),
      detail: (json['detail'] ?? '').toString(),
      severity: (json['severity'] ?? 'info').toString(),
    );
  }
}

int _toInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double _toDouble(Object? value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}
