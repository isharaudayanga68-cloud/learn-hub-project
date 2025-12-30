import 'package:cloud_firestore/cloud_firestore.dart';

class Resource {
  final String id;
  final String title;
  final String description;
  final String fileType;
  final String uploaderId;
  final String uploaderName;
  final String fileUrl;
  final int fileSize;
  final DateTime uploadDate;
  final String subject;

  Resource({
    required this.id,
    required this.title,
    required this.description,
    required this.fileType,
    required this.uploaderId,
    required this.uploaderName,
    required this.fileUrl,
    required this.fileSize,
    required this.uploadDate,
    required this.subject,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'fileType': fileType,
      'uploaderId': uploaderId,
      'uploaderName': uploaderName,
      'fileUrl': fileUrl,
      'fileSize': fileSize,
      'uploadDate': Timestamp.fromDate(uploadDate),
      'subject': subject,
    };
  }

  factory Resource.fromJson(Map<String, dynamic> json) {
    return Resource(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      fileType: json['fileType'] as String,
      uploaderId: json['uploaderId'] as String,
      uploaderName: json['uploaderName'] as String,
      fileUrl: json['fileUrl'] as String,
      fileSize: json['fileSize'] as int,
      uploadDate: (json['uploadDate'] as Timestamp).toDate(),
      subject: json['subject'] as String,
    );
  }
}