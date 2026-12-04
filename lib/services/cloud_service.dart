import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/song_model.dart';

class CloudMusicService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<String?> signInWithEmail(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Đăng nhập thất bại';
    }
  }

  Future<String?> signUpWithEmail(String email, String password) async {
    try {
      await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Đăng ký thất bại';
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<String?> uploadMp3ToCloud() async {
    if (currentUser == null) return 'Vui lòng đăng nhập tài khoản TA Cloud trước.';

    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'm4a', 'wav'],
    );

    if (result != null && result.files.single.path != null) {
      File file = File(result.files.single.path!);
      String fileName = result.files.single.name;
      String songId = DateTime.now().millisecondsSinceEpoch.toString();

      Reference ref = _storage
          .ref()
          .child('users/${currentUser!.uid}/music/$songId-$fileName');
      TaskSnapshot snapshot = await ref.putFile(file);
      String downloadUrl = await snapshot.ref.getDownloadURL();

      TASong newSong = TASong(
        id: songId,
        title: fileName.replaceAll(RegExp(r'\.(mp3|m4a|wav)$', caseSensitive: false), ''),
        artist: 'TA Cloud Upload',
        uri: downloadUrl,
        isCloud: true,
      );

      await _firestore
          .collection('users')
          .doc(currentUser!.uid)
          .collection('cloud_songs')
          .doc(songId)
          .set(newSong.toMap());

      return 'Đã tải "${newSong.title}" lên TA Cloud!';
    }
    return null;
  }

  Stream<List<TASong>> getCloudSongsStream() {
    if (currentUser == null) return const Stream.empty();
    return _firestore
        .collection('users')
        .doc(currentUser!.uid)
        .collection('cloud_songs')
        .snapshots()
        .map((snap) => snap.docs.map((doc) => TASong.fromMap(doc.data())).toList());
  }
}
