// lib/presentation/web/lab_tech/lab_tech_tests_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../widgets/web_sidebar.dart';
import '../widgets/web_app_bar.dart';

class LabTechTestsScreen extends StatefulWidget {
  const LabTechTestsScreen({super.key});

  @override
  State<LabTechTestsScreen> createState() => _LabTechTestsScreenState();
}

class _LabTechTestsScreenState extends State<LabTechTestsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final _searchController = TextEditingController();
  
  String _selectedFilter = 'all'; // all, pending, processing, completed
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'processing':
        return Colors.orange;
      case 'requested':
      case 'scheduled':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  Stream<QuerySnapshot> _getFilteredTests() {
    var query = _firestore.collection('patientLabResults')
        .orderBy('scheduledDate', descending: true);

    // Apply status filter
    if (_selectedFilter != 'all') {
      if (_selectedFilter == 'pending') {
        query = _firestore.collection('patientLabResults')
            .where('status', whereIn: ['requested', 'scheduled'])
            .orderBy('scheduledDate', descending: false) as Query<Map<String, dynamic>>;
      } else {
        query = _firestore.collection('patientLabResults')
            .where('status', isEqualTo: _selectedFilter)
            .orderBy('scheduledDate', descending: true) as Query<Map<String, dynamic>>;
      }
    }

    return query.snapshots();
  }

  Future<void> _updateTestStatus(String testId, String newStatus) async {
    try {
      await _firestore.collection('patientLabResults').doc(testId).update({
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Test status updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating status: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          WebSidebar(
            userRole: 'lab_technician',
            userName: '',
            currentRoute: '/web/lab-tech/tests',
          ),
          Expanded(
            child: Column(
              children: [
                WebAppBar(
                  title: 'Lab Tests',
                  isOnDashboard: false,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'All Lab Tests',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Search and Filters
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                decoration: InputDecoration(
                                  hintText: 'Search by patient name or test name...',
                                  prefixIcon: const Icon(Icons.search),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                ),
                                onChanged: (value) {
                                  setState(() {
                                    _searchQuery = value.toLowerCase();
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            // Filter Chips
                            ChoiceChip(
                              label: const Text('All'),
                              selected: _selectedFilter == 'all',
                              onSelected: (selected) {
                                setState(() => _selectedFilter = 'all');
                              },
                            ),
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: const Text('Pending'),
                              selected: _selectedFilter == 'pending',
                              onSelected: (selected) {
                                setState(() => _selectedFilter = 'pending');
                              },
                            ),
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: const Text('Processing'),
                              selected: _selectedFilter == 'processing',
                              onSelected: (selected) {
                                setState(() => _selectedFilter = 'processing');
                              },
                            ),
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: const Text('Completed'),
                              selected: _selectedFilter == 'completed',
                              onSelected: (selected) {
                                setState(() => _selectedFilter = 'completed');
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Tests List
                        Expanded(
                          child: StreamBuilder<QuerySnapshot>(
                            stream: _getFilteredTests(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState == ConnectionState.waiting) {
                                return const Center(child: CircularProgressIndicator());
                              }

                              if (snapshot.hasError) {
                                return Center(child: Text('Error: ${snapshot.error}'));
                              }

                              var tests = snapshot.data?.docs ?? [];

                              // Apply search filter
                              if (_searchQuery.isNotEmpty) {
                                tests = tests.where((doc) {
                                  final data = doc.data() as Map<String, dynamic>;
                                  final patientName = (data['patientName'] as String? ?? '').toLowerCase();
                                  final testName = (data['testName'] as String? ?? '').toLowerCase();
                                  return patientName.contains(_searchQuery) ||
                                         testName.contains(_searchQuery);
                                }).toList();
                              }

                              if (tests.isEmpty) {
                                return Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.science_outlined,
                                        size: 64,
                                        color: AppColors.textSecondary,
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'No tests found',
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }

                              return Card(
                                child: ListView.separated(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: tests.length,
                                  separatorBuilder: (context, index) => const Divider(),
                                  itemBuilder: (context, index) {
                                    final doc = tests[index];
                                    final data = doc.data() as Map<String, dynamic>;
                                    final status = data['status'] as String;
                                    final testName = data['testName'] as String;
                                    final testCode = data['testCode'] as String;
                                    final patientName = data['patientName'] as String;
                                    final scheduledDate = (data['scheduledDate'] as Timestamp).toDate();
                                    final resultNumber = data['resultNumber'] as String? ?? '';

                                    return Card(
                                      margin: const EdgeInsets.symmetric(vertical: 8),
                                      child: Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            // Header row with icon and test info
                                            Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                // Icon
                                                Container(
                                                  width: 60,
                                                  height: 60,
                                                  decoration: BoxDecoration(
                                                    color: _getStatusColor(status).withOpacity(0.1),
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                  child: Icon(
                                                    Icons.science,
                                                    color: _getStatusColor(status),
                                                    size: 32,
                                                  ),
                                                ),
                                                const SizedBox(width: 16),
                                                // Test info
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        testName,
                                                        style: const TextStyle(
                                                          fontWeight: FontWeight.bold,
                                                          fontSize: 16,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        'Code: $testCode',
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          color: AppColors.textSecondary,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 16),
                                                // Status badge
                                                Container(
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 6,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: _getStatusColor(status),
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                  child: Text(
                                                    status.toUpperCase(),
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 12),
                                            // Details
                                            Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text('Result #: $resultNumber'),
                                                Text('Patient: $patientName'),
                                                Text(
                                                  'Scheduled: ${DateFormat('MMM d, yyyy - h:mm a').format(scheduledDate)}',
                                                ),
                                              ],
                                            ),
                                            // Action buttons
                                            if (status != 'completed') ...[
                                              const SizedBox(height: 16),
                                              Row(
                                                children: [
                                                  if (status == 'requested' || status == 'scheduled')
                                                    Expanded(
                                                      child: ElevatedButton(
                                                        onPressed: () {
                                                          _updateTestStatus(doc.id, 'processing');
                                                        },
                                                        style: ElevatedButton.styleFrom(
                                                          backgroundColor: Colors.orange,
                                                          padding: const EdgeInsets.symmetric(
                                                            vertical: 12,
                                                          ),
                                                        ),
                                                        child: const Text(
                                                          'Start',
                                                          style: TextStyle(
                                                            color: Colors.white,
                                                            fontSize: 13,
                                                            fontWeight: FontWeight.w600,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  if (status == 'requested' || status == 'scheduled')
                                                    const SizedBox(width: 12),
                                                  Expanded(
                                                    child: ElevatedButton(
                                                      onPressed: () {
                                                        context.go('/web/lab-tech/result-entry/${doc.id}');
                                                      },
                                                      style: ElevatedButton.styleFrom(
                                                        backgroundColor: AppColors.primary,
                                                        padding: const EdgeInsets.symmetric(
                                                          vertical: 12,
                                                        ),
                                                      ),
                                                      child: const Text(
                                                        'Enter Results',
                                                        style: TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 13,
                                                          fontWeight: FontWeight.w600,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}