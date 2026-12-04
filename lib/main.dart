import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'models/song_model.dart';
import 'services/audio_handler.dart';
import 'services/cloud_service.dart';
import 'screens/auth_screen.dart';
import 'screens/player_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Chạy chế độ offline nếu chưa cấu hình google-services.json
  }

  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.tamusic.app.channel.audio',
    androidNotificationChannelName: 'TA Music Playback',
    androidNotificationOngoing: true,
  );

  runApp(
    ChangeNotifierProvider(
      create: (_) => TAAudioProvider(),
      child: const TAMusicApp(),
    ),
  );
}

class TAMusicApp extends StatelessWidget {
  const TAMusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TA Music',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF121212),
        primaryColor: const Color(0xFF1DB954),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF1DB954),
          secondary: Color(0xFF1ED760),
          surface: Color(0xFF1E1E1E),
        ),
      ),
      home: const MainNavigationScreen(),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedTab = 0;
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final CloudMusicService _cloudService = CloudMusicService();
  List<TASong> _localSongs = [];

  @override
  void initState() {
    super.initState();
    _requestPermissionAndLoadSongs();
  }

  Future<void> _requestPermissionAndLoadSongs() async {
    await [Permission.audio, Permission.storage].request();
    List<SongModel> queried = await _audioQuery.querySongs(
      sortType: SongSortType.DATE_ADDED,
      orderType: OrderType.DESC_OR_GREATER,
      uriType: UriType.EXTERNAL,
    );

    if (mounted) {
      setState(() {
        _localSongs = queried
            .where((s) => s.isMusic == true)
            .map((s) => TASong(
                  id: s.id.toString(),
                  title: s.title,
                  artist: s.artist ?? 'Nghệ sĩ không xác định',
                  uri: s.uri!,
                  localId: s.id,
                ))
            .toList();
      });
    }
  }

  Future<void> _handleUpload() async {
    final msg = await _cloudService.uploadMp3ToCloud();
    if (msg != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final audioProvider = context.watch<TAAudioProvider>();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'TA Music',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24, letterSpacing: -0.5),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Quét lại nhạc trên máy',
            onPressed: _requestPermissionAndLoadSongs,
          ),
          IconButton(
            icon: const Icon(Icons.cloud_upload_rounded, color: Color(0xFF1DB954)),
            tooltip: 'Tải MP3 lên Cloud',
            onPressed: _handleUpload,
          ),
          if (_cloudService.currentUser != null)
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Đăng xuất Cloud',
              onPressed: () => _cloudService.signOut(),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _selectedTab == 0
                ? _buildSongList(_localSongs, audioProvider)
                : _selectedTab == 1
                    ? _buildFavoritesTab(audioProvider)
                    : _buildCloudTab(audioProvider),
          ),
          if (audioProvider.currentSong != null) _buildMiniPlayer(context, audioProvider),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedTab,
        backgroundColor: const Color(0xFF181818),
        selectedItemColor: const Color(0xFF1DB954),
        unselectedItemColor: Colors.grey,
        onTap: (index) => setState(() => _selectedTab = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.library_music), label: 'Trên máy'),
          BottomNavigationBarItem(icon: Icon(Icons.favorite), label: 'Yêu thích'),
          BottomNavigationBarItem(icon: Icon(Icons.cloud_done), label: 'TA Cloud'),
        ],
      ),
    );
  }

  Widget _buildSongList(List<TASong> songs, TAAudioProvider provider) {
    if (songs.isEmpty) {
      return const Center(child: Text('Chưa tìm thấy bài hát nào. Hãy cấp quyền bộ nhớ hoặc thêm MP3.'));
    }
    return ListView.builder(
      itemCount: songs.length,
      itemBuilder: (context, index) {
        final song = songs[index];
        final isPlaying = provider.currentSong?.id == song.id;
        final isFav = provider.isFavorite(song.id);

        return ListTile(
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF282828),
              borderRadius: BorderRadius.circular(8),
            ),
            child: song.localId != null
                ? QueryArtworkWidget(
                    id: song.localId!,
                    type: ArtworkType.AUDIO,
                    nullArtworkWidget: const Icon(Icons.music_note, color: Color(0xFF1DB954)),
                  )
                : const Icon(Icons.cloud, color: Color(0xFF1DB954)),
          ),
          title: Text(
            song.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isPlaying ? const Color(0xFF1DB954) : Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(song.artist, maxLines: 1, style: const TextStyle(color: Colors.grey)),
          trailing: IconButton(
            icon: Icon(
              isFav ? Icons.favorite : Icons.favorite_border,
              color: isFav ? const Color(0xFF1DB954) : Colors.grey,
            ),
            onPressed: () => provider.toggleFavorite(song.id),
          ),
          onTap: () => provider.setPlaylistAndPlay(songs, index),
        );
      },
    );
  }

  Widget _buildFavoritesTab(TAAudioProvider provider) {
    final favSongs = _localSongs.where((s) => provider.isFavorite(s.id)).toList();
    return _buildSongList(favSongs, provider);
  }

  Widget _buildCloudTab(TAAudioProvider provider) {
    return StreamBuilder<User?>(
      stream: _cloudService.authStateChanges,
      builder: (context, authSnap) {
        if (authSnap.data == null) {
          return const AuthScreen();
        }
        return StreamBuilder<List<TASong>>(
          stream: _cloudService.getCloudSongsStream(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            return _buildSongList(snapshot.data!, provider);
          },
        );
      },
    );
  }

  Widget _buildMiniPlayer(BuildContext context, TAAudioProvider provider) {
    final song = provider.currentSong!;
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlayerScreen())),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF282828),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.album, color: Color(0xFF1DB954), size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(song.artist, maxLines: 1, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.shuffle, color: provider.isShuffle ? const Color(0xFF1DB954) : Colors.white70),
              onPressed: provider.toggleShuffle,
            ),
            StreamBuilder<PlayerState>(
              stream: provider.player.playerStateStream,
              builder: (context, snapshot) {
                final playing = snapshot.data?.playing ?? false;
                return IconButton(
                  icon: Icon(playing ? Icons.pause_circle_filled : Icons.play_circle_filled, size: 36, color: Colors.white),
                  onPressed: () => playing ? provider.player.pause() : provider.player.play(),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.skip_next, color: Colors.white),
              onPressed: () => provider.player.seekToNext(),
            ),
          ],
        ),
      ),
    );
  }
}
