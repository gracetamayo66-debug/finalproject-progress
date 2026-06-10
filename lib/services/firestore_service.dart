import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final _db = FirebaseFirestore.instance;

  Stream<QuerySnapshot<Map<String, dynamic>>> getIssues() => _db
      .collection('issues')
      .orderBy('timestamp', descending: true)
      .snapshots();

  Future<DocumentSnapshot<Map<String, dynamic>>> getIssue(String id) =>
      _db.collection('issues').doc(id).get();

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchIssue(String id) =>
      _db.collection('issues').doc(id).snapshots();

  Stream<bool> isAdmin(String userId) =>
      _db.collection('users').doc(userId).snapshots().map((snapshot) {
        final role = snapshot.data()?['role'];
        return role is String && role.toLowerCase() == 'admin';
      });

  Future<void> addIssue(
    String title,
    String description,
    String imageUrl,
    String category,
    String location,
    String userId,
    String reporterEmail,
  ) async {
    await _db.collection('issues').add({
      'title': title,
      'description': description,
      'imageURL': imageUrl,
      'category': category,
      'location': location,
      'userId': userId,
      'reporterEmail': reporterEmail,
      'status': 'Pending',
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateStatus(String id, String status) async {
    await _db.collection('issues').doc(id).update({'status': status});
  }

  Future<void> deleteIssue(String id) async {
    await _db.collection('issues').doc(id).delete();
  }
}
