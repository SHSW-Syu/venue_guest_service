class GuestNote {
  final String id;
  final String? targetService; // 「特別要望」のみ使用、「フィードバック」は null
  final String content;
  final String createdAt;

  GuestNote({
    required this.id,
    this.targetService,
    required this.content,
    String? createdAt,
  }) : createdAt = createdAt ?? _formatCurrentTimestamp();

  static String _formatCurrentTimestamp() {
    final now = DateTime.now();
    return '${now.year}/${now.month.toString().padLeft(2, '0')}/${now.day.toString().padLeft(2, '0')} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  }

  GuestNote copyWith({
    String? targetService,
    String? content,
    String? createdAt,
  }) {
    return GuestNote(
      id: id,
      targetService: targetService ?? this.targetService,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
