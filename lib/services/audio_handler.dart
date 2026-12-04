import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import '../models/song_model.dart';

class TAAudioProvider extends ChangeNotifier {
  final AudioPlayer _player = AudioPlayer();
  List<TASong> _playlist = [];
  final Set<String> _favoriteIds = {};

  int _currentIndex = -1;
  bool _isShuffle = false;
  LoopMode _loopMode = LoopMode.off;

  AudioPlayer get player => _player;
  List<TASong> get playlist => _playlist;
  TASong? get currentSong =>
      (_currentIndex >= 0 && _currentIndex < _playlist.length)
          ? _playlist[_currentIndex]
          : null;
  bool get isShuffle => _isShuffle;
  LoopMode get loopMode => _loopMode;
  Set<String> get favoriteIds => _favoriteIds;

  TAAudioProvider() {
    _player.currentIndexStream.listen((index) {
      if (index != null && index != _currentIndex) {
        _currentIndex = index;
        notifyListeners();
      }
    });
  }

  Future<void> setPlaylistAndPlay(List<TASong> songs, int initialIndex) async {
    if (songs.isEmpty) return;
    _playlist = songs;
    _currentIndex = initialIndex;

    final audioSources = songs.map((song) {
      return AudioSource.uri(
        Uri.parse(song.uri),
        tag: MediaItem(
          id: song.id,
          album: song.isCloud ? "TA Music Cloud" : "Nhạc trên thiết bị",
          title: song.title,
          artist: song.artist,
        ),
      );
    }).toList();

    await _player.setAudioSource(
      ConcatenatingAudioSource(children: audioSources),
      initialIndex: initialIndex,
    );
    await _player.play();
    notifyListeners();
  }

  Future<void> toggleShuffle() async {
    _isShuffle = !_isShuffle;
    await _player.setShuffleModeEnabled(_isShuffle);
    if (_isShuffle) {
      await _player.shuffle();
    }
    notifyListeners();
  }

  Future<void> cycleLoopMode() async {
    if (_loopMode == LoopMode.off) {
      _loopMode = LoopMode.all;
    } else if (_loopMode == LoopMode.all) {
      _loopMode = LoopMode.one;
    } else {
      _loopMode = LoopMode.off;
    }
    await _player.setLoopMode(_loopMode);
    notifyListeners();
  }

  void toggleFavorite(String songId) {
    if (_favoriteIds.contains(songId)) {
      _favoriteIds.remove(songId);
    } else {
      _favoriteIds.add(songId);
    }
    notifyListeners();
  }

  bool isFavorite(String songId) => _favoriteIds.contains(songId);
}
