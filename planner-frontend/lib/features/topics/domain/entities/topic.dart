final class Topic {
  const Topic({
    required this.id,
    required this.workspaceId,
    required this.title,
    required this.position,
    this.description = '',
    this.color = 'teal',
    this.creatorId,
    this.updatedAt,
  });

  final String id;
  final String workspaceId;
  final String title;
  final String description, color;
  final String position;
  final String? creatorId;
  final DateTime? updatedAt;
}
