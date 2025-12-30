import 'package:flutter/material.dart';
import 'package:learn_hub/models/resource_model.dart';
import 'package:learn_hub/services/firestore_service.dart';
import 'package:learn_hub/services/database_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final DatabaseHelper _databaseHelper = DatabaseHelper();
  final TextEditingController _searchController = TextEditingController();
  String _selectedSubject = 'All';
  String _selectedFileType = 'All';
  List<String> _subjects = ['All'];
  List<String> _fileTypes = ['All'];
  bool _isOfflineMode = false;

  @override
  void initState() {
    super.initState();
    _loadOfflineMode();
  }

  Future<void> _loadOfflineMode() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isOfflineMode = prefs.getBool('offlineMode') ?? false;
    });
  }

  List<Resource> _convertMapsToResources(List<Map<String, dynamic>> maps) {
    return maps.map((map) {
      return Resource(
        id: map['id'],
        title: map['title'],
        description: map['description'],
        fileType: map['fileType'],
        uploaderId: map['uploaderId'],
        uploaderName: map['uploaderName'],
        fileUrl: map['fileUrl'],
        fileSize: map['fileSize'],
        uploadDate: DateTime.fromMillisecondsSinceEpoch(map['uploadDate']),
        subject: map['subject'],
      );
    }).toList();
  }

  Widget _buildResourceList(List<Resource> allResources) {
    // Update subjects and fileTypes
    final uniqueSubjects = {'All', ...allResources.map((r) => r.subject).toSet()};
    final uniqueFileTypes = {'All', ...allResources.map((r) => r.fileType).toSet()};
    if (_subjects.length != uniqueSubjects.length || _fileTypes.length != uniqueFileTypes.length) {
      setState(() {
        _subjects = uniqueSubjects.toList();
        _fileTypes = uniqueFileTypes.toList();
      });
    }
    // Filter resources
    final filteredResources = allResources.where((resource) {
      final matchesSearch = _searchController.text.isEmpty ||
          resource.title.toLowerCase().contains(_searchController.text.toLowerCase());
      final matchesSubject = _selectedSubject == 'All' || resource.subject == _selectedSubject;
      final matchesFileType = _selectedFileType == 'All' || resource.fileType == _selectedFileType;
      return matchesSearch && matchesSubject && matchesFileType;
    }).toList();
    if (filteredResources.isEmpty) {
      return const Center(child: Text('No resources found'));
    }
    return ListView.builder(
      itemCount: filteredResources.length,
      itemBuilder: (context, index) {
        final resource = filteredResources[index];
        return Card(
          margin: const EdgeInsets.all(8.0),
          child: ListTile(
            title: Text(resource.title),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(resource.description),
                Text('File Type: ${resource.fileType}'),
                Text('Subject: ${resource.subject}'),
                Text('Uploaded by: ${resource.uploaderName}'),
                Text('Uploaded: ${resource.uploadDate.toLocal()}'),
              ],
            ),
            trailing: IconButton(
              icon: const Icon(Icons.download),
              onPressed: () => _downloadResource(context, resource),
            ),
          ),
        );
      },
    );
  }

  void _downloadResource(BuildContext context, Resource resource) async {
    try {
      await _firestoreService.downloadResource(resource);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Downloaded ${resource.title}')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to download: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore Resources'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Search by title',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {});
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedSubject,
                    decoration: const InputDecoration(
                      labelText: 'Subject',
                      border: OutlineInputBorder(),
                    ),
                    items: _subjects.map((subject) {
                      return DropdownMenuItem(
                        value: subject,
                        child: Text(subject),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedSubject = value!;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8.0),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedFileType,
                    decoration: const InputDecoration(
                      labelText: 'File Type',
                      border: OutlineInputBorder(),
                    ),
                    items: _fileTypes.map((fileType) {
                      return DropdownMenuItem(
                        value: fileType,
                        child: Text(fileType),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedFileType = value!;
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isOfflineMode
                ? FutureBuilder<List<Resource>>(
                    future: _databaseHelper.getDownloadedResources().then(_convertMapsToResources),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(child: Text('Error: ${snapshot.error}'));
                      }
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final allResources = snapshot.data!;
                      return _buildResourceList(allResources);
                    },
                  )
                : StreamBuilder<List<Resource>>(
                    stream: _firestoreService.getResourcesStream(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(child: Text('Error: ${snapshot.error}'));
                      }
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final allResources = snapshot.data!;
                      allResources.sort((a, b) => b.uploadDate.compareTo(a.uploadDate));
                      return _buildResourceList(allResources);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}