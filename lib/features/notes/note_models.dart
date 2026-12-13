class NoteRecord {
  const NoteRecord({
    this.id,
    required this.title,
    required this.body,
    this.recordState = 'active',
    this.createdAt,
    this.updatedAt,
  });

  final int? id;
  final String title;
  final String body;
  final String recordState;
  final String? createdAt;
  final String? updatedAt;

  factory NoteRecord.fromMap(Map<String, Object?> map) {
    return NoteRecord(
      id: map['id'] as int,
      title: map['title'] as String,
      body: map['body'] as String,
      recordState: map['record_state'] as String,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }
}
