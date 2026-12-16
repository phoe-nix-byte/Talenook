/// One row of the profiles table: the signed-in user's own info.
class Profile {
  const Profile({
    required this.id,
    required this.displayName,
    required this.readingGoal,
    required this.language,
    required this.theme,
    this.tabLabels = true,
    this.avatarUrl,
  });

  final String id;
  final String displayName;

  /// Books to read this year. 0 means no goal.
  final int readingGoal;

  /// 'system' (follow the phone), 'en' or 'ko'.
  final String language;

  /// 'light' or 'dark' ('system' from older rows counts as light).
  final String theme;

  final bool tabLabels;

  /// Google profile photo, if they signed up with Google.
  final String? avatarUrl;

  factory Profile.fromRow(Map<String, dynamic> row) => Profile(
    id: row['id'].toString(),
    displayName: row['display_name']?.toString() ?? '',
    readingGoal: (row['reading_goal'] as num?)?.toInt() ?? 0,
    language: row['language']?.toString() ?? 'system',
    theme: row['theme']?.toString() ?? 'light',
    tabLabels: row['tab_labels'] as bool? ?? true,
    avatarUrl: row['avatar_url']?.toString(),
  );
}
