import 'package:cloud_firestore/cloud_firestore.dart';

class Issue {
  final String id;
  final String title;
  final String description;
  final String imageURL;
  final String status;
  final DateTime timestamp;

  Issue({
    required this.id,
    required this.title,
    required this.description,
    required this.imageURL,
    required this.status,
    required this.timestamp,
  });

  /// Convert Firestore document into Issue object
  factory Issue.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Issue(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      imageURL: data['imageURL'] ?? '',
      status: data['status'] ?? 'Pending',
      timestamp: (data['timestamp'] != null)
          ? (data['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  /// Convert Issue object into Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'imageURL': imageURL,
      'status': status,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}
