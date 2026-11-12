const _brasiliaOffset = Duration(hours: 3);
const _distributionHour = 9;

DateTime brasiliaClock(DateTime instant) {
  return instant.toUtc().subtract(_brasiliaOffset);
}

DateTime nextDistribution(DateTime now) {
  final local = brasiliaClock(now);
  final today = DateTime.utc(
    local.year,
    local.month,
    local.day,
    _distributionHour,
  );
  final daysToMonday = (DateTime.monday - today.weekday) % DateTime.daysPerWeek;
  var next = today.add(Duration(days: daysToMonday));

  if (!next.isAfter(local)) {
    next = next.add(const Duration(days: DateTime.daysPerWeek));
  }

  return next.add(_brasiliaOffset);
}
