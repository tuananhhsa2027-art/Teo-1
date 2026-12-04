class TASong {
  final String id;
  final String title;
  final String artist;
  final String uri;
  final bool isCloud;
  final int? localId;

  TASong({
    required this.id,
    required this.title,
    required this.artist,
    required this.uri,
    this.isCloud = false,
    this.localId,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'artist': artist,
        'uri': uri,
        'isCloud': isCloud,
      };

  factory TASong.fromMap(Map<String, dynamic> map) => TASong(
        id: map['id'] ?? '',
        title: map['title'] ?? 'Không có tiêu đề',
        artist: map['artist'] ?? 'TA Cloud Upload',
        uri: map['uri'] ?? '',
        isCloud: true,
      );
}
