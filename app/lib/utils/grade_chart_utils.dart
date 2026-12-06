/// Helpers for grade comparison charts (bar / line).
class GradeChartUtils {
  GradeChartUtils._();

  static bool isValidGradeValue(String? grade) {
    if (grade == null || grade.trim().isEmpty) return false;
    final lower = grade.trim().toLowerCase();
    return lower != 'null' && lower != 'none' && lower != 'n/a';
  }

  /// Keeps the first entry per grading company (case-insensitive).
  static List<Map<String, dynamic>> deduplicateByCompany(
    List<Map<String, dynamic>> grades,
  ) {
    final seen = <String>{};
    final unique = <Map<String, dynamic>>[];
    for (final grade in grades) {
      if (!isValidGradeValue(grade['grade'] as String?)) continue;
      final company = (grade['company'] as String?)?.trim() ?? '';
      if (company.isEmpty) continue;
      final key = company.toUpperCase();
      if (seen.contains(key)) continue;
      seen.add(key);
      unique.add(grade);
    }
    return unique;
  }

  /// fl_chart may request labels at fractional x values; only show at integer indices.
  static bool shouldShowCompanyLabel(double value, int companyCount) {
    if (companyCount <= 0) return false;
    final index = value.round();
    return (value - index).abs() < 0.001 && index >= 0 && index < companyCount;
  }

  static int companyLabelIndex(double value) => value.round();
}
