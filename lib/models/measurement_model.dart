class Measurement {
  const Measurement({
    required this.id,
    required this.timestamp,
    required this.parameterType,
    required this.value,
    required this.categoryStatus,
  });

  final String id;
  final DateTime timestamp;
  final String parameterType;
  final double value;
  final String categoryStatus;
}
