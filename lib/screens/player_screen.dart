import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:provider/provider.dart';
import '../services/audio_handler.dart';

class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key});

  String _formatDuration(Duration? d) {
    if (d == null) return '00:00';
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TAAudioProvider>();
    final song = provider.currentSong;

    if (song == null) {
      return const Scaffold(body: Center(child: Text('Chưa có bài hát nào đang phát')));
    }

    final isFav = provider.isFavorite(song.id);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1DB954), Color(0xFF121212)],
            stops: [0.0, 0.55],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.keyboard_arrow_down, size: 32),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Text(
                      song.isCloud ? 'TA MUSIC CLOUD' : 'ĐANG PHÁT TRÊN MÁY',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
                const Spacer(),
                Container(
                  width: 280,
                  height: 280,
                  decoration: BoxDecoration(
                    color: const Color(0xFF282828),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 24, offset: Offset(0, 12))],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: song.localId != null
                        ? QueryArtworkWidget(
                            id: song.localId!,
                            type: ArtworkType.AUDIO,
                            artworkWidth: 280,
                            artworkHeight: 280,
                            artworkFit: BoxFit.cover,
                            nullArtworkWidget: const Icon(Icons.music_note, size: 110, color: Color(0xFF1DB954)),
                          )
                        : const Icon(Icons.cloud_done, size: 110, color: Color(0xFF1DB954)),
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(song.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, color: Colors.white70)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        isFav ? Icons.favorite : Icons.favorite_border,
                        color: isFav ? const Color(0xFF1DB954) : Colors.white,
                        size: 28,
                      ),
                      onPressed: () => provider.toggleFavorite(song.id),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                StreamBuilder<Duration>(
                  stream: provider.player.positionStream,
                  builder: (context, snapshot) {
                    final position = snapshot.data ?? Duration.zero;
                    final duration = provider.player.duration ?? Duration.zero;
                    return Column(
                      children: [
                        Slider(
                          activeColor: Colors.white,
                          inactiveColor: Colors.white24,
                          min: 0,
                          max: duration.inMilliseconds > 0 ? duration.inMilliseconds.toDouble() : 1.0,
                          value: position.inMilliseconds.clamp(0, duration.inMilliseconds > 0 ? duration.inMilliseconds : 1).toDouble(),
                          onChanged: (val) => provider.player.seek(Duration(milliseconds: val.toInt())),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(_formatDuration(position), style: const TextStyle(fontSize: 12, color: Colors.white70)),
                            Text(_formatDuration(duration), style: const TextStyle(fontSize: 12, color: Colors.white70)),
                          ],
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: Icon(Icons.shuffle, color: provider.isShuffle ? const Color(0xFF1DB954) : Colors.white70),
                      onPressed: provider.toggleShuffle,
                    ),
                    IconButton(
                      icon: const Icon(Icons.skip_previous, size: 36, color: Colors.white),
                      onPressed: () => provider.player.seekToPrevious(),
                    ),
                    StreamBuilder<PlayerState>(
                      stream: provider.player.playerStateStream,
                      builder: (context, snapshot) {
                        final playing = snapshot.data?.playing ?? false;
                        return IconButton(
                          icon: Icon(
                            playing ? Icons.pause_circle_filled : Icons.play_circle_filled,
                            size: 68,
                            color: Colors.white,
                          ),
                          onPressed: () => playing ? provider.player.pause() : provider.player.play(),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.skip_next, size: 36, color: Colors.white),
                      onPressed: () => provider.player.seekToNext(),
                    ),
                    IconButton(
                      icon: Icon(
                        provider.loopMode == LoopMode.one ? Icons.repeat_one : Icons.repeat,
                        color: provider.loopMode != LoopMode.off ? const Color(0xFF1DB954) : Colors.white70,
                      ),
                      onPressed: provider.cycleLoopMode,
                    ),
                  ],
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
