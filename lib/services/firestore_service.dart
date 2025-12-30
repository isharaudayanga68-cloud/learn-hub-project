import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:learn_hub/models/resource_model.dart';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:learn_hub/services/database_helper.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Stream to fetch resources ordered by upload date (most recent first)
  Stream<List<Resource>> getResourcesStream() {
    return _firestore
        .collection('resources')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Resource.fromJson(doc.data()..['id'] = doc.id))
            .toList());
  }

  // Stream to fetch resources by uploaderId
  Stream<List<Resource>> getUserResourcesStream(String uploaderId) {
    return _firestore
        .collection('resources')
        .where('uploaderId', isEqualTo: uploaderId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Resource.fromJson(doc.data()..['id'] = doc.id))
            .toList());
  }

  // Upload file to Firebase Storage and return download URL
  Future<String> uploadFile(File file, String fileName) async {
    try {
      final ref = _storage.ref().child('resources/$fileName');
      await ref.putFile(file);
      return await ref.getDownloadURL();
    } catch (e) {
      throw Exception('Failed to upload file: $e');
    }
  }

  // Add a new resource
  Future<void> addResource(Resource resource) async {
    try {
      await _firestore.collection('resources').add(resource.toJson());
    } catch (e) {
      throw Exception('Failed to add resource: $e');
    }
  }

  // Update an existing resource
  Future<void> updateResource(String resourceId, Map<String, dynamic> updates) async {
    try {
      await _firestore.collection('resources').doc(resourceId).update(updates);
    } catch (e) {
      throw Exception('Failed to update resource: $e');
    }
  }

  // Delete a resource
  Future<void> deleteResource(String resourceId) async {
    try {
      await _firestore.collection('resources').doc(resourceId).delete();
    } catch (e) {
      throw Exception('Failed to delete resource: $e');
    }
  }

  // Download resource for offline access
  Future<void> downloadResource(Resource resource) async {
    try {
      // Get application documents directory
      Directory appDocDir = await getApplicationDocumentsDirectory();
      String downloadsDirPath = '${appDocDir.path}/downloads';

      // Create downloads directory if it doesn't exist
      Directory downloadsDir = Directory(downloadsDirPath);
      if (!downloadsDir.existsSync()) {
        downloadsDir.createSync(recursive: true);
      }

      // Generate local file path
      String fileName = '${resource.id}.${resource.fileType}';
      String localPath = '$downloadsDirPath/$fileName';

      // Download file using Dio
      Dio dio = Dio();
      await dio.download(resource.fileUrl, localPath);

      // Insert resource into local database
      DatabaseHelper dbHelper = DatabaseHelper();
      await dbHelper.insertDownloadedResource(resource, localPath);
    } catch (e) {
      throw Exception('Failed to download resource: $e');
    }
  }
}