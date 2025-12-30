import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:learn_hub/models/resource_model.dart';
import 'package:learn_hub/services/auth_service.dart';
import 'package:learn_hub/services/firestore_service.dart';
import 'dart:io';
import 'package:url_launcher/url_launcher.dart';

class MyResourcesScreen extends StatefulWidget {
  const MyResourcesScreen({super.key});

  @override
  State<MyResourcesScreen> createState() => _MyResourcesScreenState();
}

class _MyResourcesScreenState extends State<MyResourcesScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();

  void _downloadResource(String url) async {
    final Uri uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      throw 'Could not launch $url';
    }
  }

  Future<void> _addResource() async {
    final result = await showDialog<Resource?>(
      context: context,
      builder: (context) => const AddResourceDialog(),
    );
    if (result != null) {
      try {
        await _firestoreService.addResource(result);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Resource added successfully')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to add resource: $e')),
        );
      }
    }
  }

  Future<void> _editResource(Resource resource) async {
    final result = await showDialog<Map<String, dynamic>?>(
      context: context,
      builder: (context) => EditResourceDialog(resource: resource),
    );
    if (result != null) {
      try {
        await _firestoreService.updateResource(resource.id, result);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Resource updated successfully')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update resource: $e')),
        );
      }
    }
  }

  Future<void> _deleteResource(String resourceId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Resource'),
        content: const Text('Are you sure you want to delete this resource?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await _firestoreService.deleteResource(resourceId);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Resource deleted successfully')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete resource: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _authService.currentUser;
    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in to view your resources')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Resources'),
      ),
      body: StreamBuilder<List<Resource>>(
        stream: _firestoreService.getUserResourcesStream(currentUser.uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final resources = snapshot.data!;
          resources.sort((a, b) => b.uploadDate.compareTo(a.uploadDate));
          if (resources.isEmpty) {
            return const Center(child: Text('No resources uploaded yet'));
          }
          return ListView.builder(
            itemCount: resources.length,
            itemBuilder: (context, index) {
              final resource = resources[index];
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
                      Text('Uploaded: ${resource.uploadDate.toLocal()}'),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => _editResource(resource),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () => _deleteResource(resource.id),
                      ),
                      IconButton(
                        icon: const Icon(Icons.download),
                        onPressed: () => _downloadResource(resource.fileUrl),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addResource,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class AddResourceDialog extends StatefulWidget {
  const AddResourceDialog({super.key});

  @override
  State<AddResourceDialog> createState() => _AddResourceDialogState();
}

class _AddResourceDialogState extends State<AddResourceDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _subjectController = TextEditingController();
  File? _selectedFile;
  String? _fileType;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result != null) {
      setState(() {
        _selectedFile = File(result.files.single.path!);
        _fileType = result.files.single.extension;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add New Resource'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (value) => value!.isEmpty ? 'Please enter a title' : null,
              ),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
                validator: (value) => value!.isEmpty ? 'Please enter a description' : null,
              ),
              TextFormField(
                controller: _subjectController,
                decoration: const InputDecoration(labelText: 'Subject'),
                validator: (value) => value!.isEmpty ? 'Please enter a subject' : null,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _pickFile,
                child: Text(_selectedFile == null ? 'Pick File' : 'File Selected: ${_selectedFile!.path.split('/').last}'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () async {
            if (_formKey.currentState!.validate()) {
              final firestoreService = FirestoreService();
              final authService = AuthService();
              final currentUser = authService.currentUser!;
              try {
                String fileUrl = '';
                String fileType = 'text';
                int fileSize = 0;
                if (_selectedFile != null) {
                  fileUrl = await firestoreService.uploadFile(_selectedFile!, '${DateTime.now().millisecondsSinceEpoch}.$_fileType');
                  fileType = _fileType!;
                  fileSize = _selectedFile!.lengthSync();
                }
                final resource = Resource(
                  id: '', // Will be set by Firestore
                  title: _titleController.text,
                  description: _descriptionController.text,
                  fileType: fileType,
                  uploaderId: currentUser.uid,
                  uploaderName: currentUser.displayName ?? currentUser.email!,
                  fileUrl: fileUrl,
                  fileSize: fileSize,
                  uploadDate: DateTime.now(),
                  subject: _subjectController.text,
                );
                Navigator.of(context).pop(resource);
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to add resource: $e')),
                );
              }
            }
          },
          child: const Text('Add'),
        ),
      ],
    );
  }
}

class EditResourceDialog extends StatefulWidget {
  final Resource resource;

  const EditResourceDialog({super.key, required this.resource});

  @override
  State<EditResourceDialog> createState() => _EditResourceDialogState();
}

class _EditResourceDialogState extends State<EditResourceDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _subjectController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.resource.title);
    _descriptionController = TextEditingController(text: widget.resource.description);
    _subjectController = TextEditingController(text: widget.resource.subject);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Resource'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (value) => value!.isEmpty ? 'Please enter a title' : null,
              ),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
                validator: (value) => value!.isEmpty ? 'Please enter a description' : null,
              ),
              TextFormField(
                controller: _subjectController,
                decoration: const InputDecoration(labelText: 'Subject'),
                validator: (value) => value!.isEmpty ? 'Please enter a subject' : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop({
                'title': _titleController.text,
                'description': _descriptionController.text,
                'subject': _subjectController.text,
              });
            }
          },
          child: const Text('Update'),
        ),
      ],
    );
  }
}