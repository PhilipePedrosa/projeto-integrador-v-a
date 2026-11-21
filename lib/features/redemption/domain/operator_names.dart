import 'package:conecta/features/redemption/domain/redemption_operator.dart';

String abbreviatedName(String name) {
  final words = name.trim().split(RegExp(r'\s+'));

  return words.length == 1 ? words.single : '${words.first} ${words.last[0]}.';
}

Map<String, String> operatorLabels(List<RedemptionOperator> operators) {
  final counts = <String, int>{};

  for (final operator in operators) {
    counts.update(
      abbreviatedName(operator.name),
      (count) => count + 1,
      ifAbsent: () => 1,
    );
  }

  return {
    for (final operator in operators)
      operator.id: counts[abbreviatedName(operator.name)]! > 1
          ? operator.username
          : abbreviatedName(operator.name),
  };
}
