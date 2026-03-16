import 'package:hive/hive.dart';

part 'song_model.g.dart';

@HiveType(typeId: 0)
class SongModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final String artist;

  @HiveField(3)
  final String album;

  @HiveField(4)
  final String? albumArt;

  @HiveField(5)
  final String filePath;

  @HiveField(6)
  final int duration; // milliseconds

  @HiveField(7)
  final int? year;

  @HiveField(8)
  final String? genre;

  @HiveField(9)
  final int? trackNumber;

  @HiveField(10)
  bool isFavorite;

  @HiveField(11)
  int playCount;

  @HiveField(12)
  DateTime? lastPlayed;

  @HiveField(13)
  final int? size; // bytes

  @HiveField(14)
  final int? bitrate;

  SongModel({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    this.albumArt,
    required this.filePath,
    required this.duration,
    this.year,
    this.genre,
    this.trackNumber,
    this.isFavorite = false,
    this.playCount = 0,
    this.lastPlayed,
    this.size,
    this.bitrate,
  });

  String get durationFormatted {
    final d = Duration(milliseconds: duration);
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hours = d.inHours > 0 ? '${d.inHours}:' : '';
    return '$hours$minutes:$seconds';
  }

  SongModel copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    String? albumArt,
    String? filePath,
    int? duration,
    int? year,
    String? genre,
    int? trackNumber,
    bool? isFavorite,
    int? playCount,
    DateTime? lastPlayed,
    int? size,
    int? bitrate,
  }) {
    return SongModel(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      albumArt: albumArt ?? this.albumArt,
      filePath: filePath ?? this.filePath,
      duration: duration ?? this.duration,
      year: year ?? this.year,
      genre: genre ?? this.genre,
      trackNumber: trackNumber ?? this.trackNumber,
      isFavorite: isFavorite ?? this.isFavorite,
      playCount: playCount ?? this.playCount,
      lastPlayed: lastPlayed ?? this.lastPlayed,
      size: size ?? this.size,
      bitrate: bitrate ?? this.bitrate,
    );
  }

  @override
  String toString() => 'SongModel(id: $id, title: $title, artist: $artist)';
}


