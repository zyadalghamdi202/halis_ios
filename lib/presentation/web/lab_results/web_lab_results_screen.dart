// lib/presentation/web/lab_results/web_lab_results_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_colors.dart';

class WebLabResultsScreen extends StatefulWidget {
  const WebLabResultsScreen({super.key});

  @override
  State<WebLabResultsScreen> createState() => _WebLabResultsScreenState();
}

class _WebLabResultsScreenState extends State<WebLabResultsScreen> {
  final _searchController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _enterLabResult(String labResultId, Map<String, dynamic> data) {
    final resultController = TextEditingController(text: data['testValue'] ?? '');
    final statusController = TextEditingController(text: data['status'] ?? 'Pending');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enter Lab Result'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: resultController,
              decoration: const InputDecoration(labelText: 'Result Value', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: statusController.text,
              decoration: const InputDecoration(labelText: 'Status', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'Pending', child: Text('Pending')),
                DropdownMenuItem(value: 'Complete', child: Text('Complete')),
              ],
              onChanged: (value) {
                statusController.text = value ?? 'Pending';
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              _firestore.collection('lab_results').doc(labResultId).update({
                'testValue': resultController.text,
                'status': statusController.text,
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Lab result updated successfully')),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lab Results Management'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Search Lab Results',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _firestore.collection('lab_results').snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }
                  final labResults = snapshot.data?.docs ?? [];
                  if (labResults.isEmpty) {
                    return const Center(child: Text('No lab results found'));
                  }
                  return ListView.builder(
                    itemCount: labResults.length,
                    itemBuilder: (context, index) {
                      final labResult = labResults[index];
                      final data = labResult.data() as Map<String, dynamic>;
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        child: ListTile(
                          title: Text(data['testName'] ?? 'Unknown Test'),
                          subtitle: Text('Status: ${data['status'] ?? 'Pending'}'),
                          trailing: ElevatedButton(
                            onPressed: () => _enterLabResult(labResult.id, data),
                            child: const Text('Enter Result'),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
