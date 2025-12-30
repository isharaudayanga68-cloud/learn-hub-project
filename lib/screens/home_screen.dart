import 'package:flutter/material.dart';
import 'package:learn_hub/models/resource_model.dart';
import 'package:learn_hub/services/firestore_service.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _downloadResource(BuildContext context, Resource resource) async {
    try {
      await FirestoreService().downloadResource(resource);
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
        title: const Text('Home'),
      ),
      body: StreamBuilder<List<Resource>>(
        stream: FirestoreService().getResourcesStream(),
        builder: (context, snapshot) {
          print('StreamBuilder builder called');
          print('Connection state: ${snapshot.connectionState}');
          print('Has data: ${snapshot.hasData}');
          if (snapshot.hasData && snapshot.data != null) {
            print('Number of resources: ${snapshot.data!.length}');
          }
          if (snapshot.hasError) {
            print('Error: ${snapshot.error}');
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            print('Waiting for data');
            return const Center(child: CircularProgressIndicator());
          }
          final resources = snapshot.data!;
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
                      Text('Uploaded by: ${resource.uploaderName}'),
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
        },
      ),
    );
  }
}