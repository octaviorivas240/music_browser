import 'package:hive/hive.dart';

part 'playlist_model.g.dart';

@HiveType(typeId: 1)
class PlaylistModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  String? description;

  @HiveField(3)
  List<String> songIds; // references to SongModel IDs

  @HiveField(4)
  String? coverArt;

  @HiveField(5)
  final DateTime createdAt;

  @HiveField(6)
  DateTime updatedAt;

  PlaylistModel({
    required this.id,
    required this.name,
    this.description,
    List<String>? songIds,
    this.coverArt,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : songIds = songIds ?? [],
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  int get songCount => songIds.length;

  PlaylistModel copyWith({
    String? name,
    String? description,
    List<String>? songIds,
    String? coverArt,
  }) {
    return PlaylistModel(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      songIds: songIds ?? this.songIds,
      coverArt: coverArt ?? this.coverArt,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}


