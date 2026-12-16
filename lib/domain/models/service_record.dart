class ServiceRecord {
  final String id;
  final String serviceKey; // 'Champagne', 'Snack', 'Gift'
  final String timestamp;
  final bool isOverride;

  const ServiceRecord({
    required this.id,
    required this.serviceKey,
    required this.timestamp,
    this.isOverride = false,
  });
}