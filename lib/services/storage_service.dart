import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  final _storage = FirebaseStorage.instance;

  Future<String> uploadImage(Uint8List bytes) async {
    final fileName = DateTime.now().millisecondsSinceEpoch;
    final ref = _storage.ref().child('issues/$fileName.jpg');
    await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    return await ref.getDownloadURL();
  }
}
