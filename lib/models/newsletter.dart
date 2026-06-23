import 'package:cloud_firestore/cloud_firestore.dart';

class Newsletter {
  final String id;
  final String title;
  final String summary;
  final String imageUrl;
  final String? readMoreLink;
  final bool isActive;
  final DateTime createdAt;
  final String category;

  Newsletter({
    required this.id,
    required this.title,
    required this.summary,
    required this.imageUrl,
    this.readMoreLink,
    required this.isActive,
    required this.createdAt,
    required this.category,
  });

  factory Newsletter.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Newsletter(
      id: doc.id,
      title: data['title'] ?? '',
      summary: data['summary'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      readMoreLink: data['readMoreLink'],
      isActive: data['isActive'] ?? true,
      createdAt: data['createdAt'] != null 
          ? (data['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
      category: data['category'] ?? 'indian',
    );
  }
}
