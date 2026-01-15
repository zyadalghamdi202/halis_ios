// ============================================================================
// lib/presentation/screens/lab/lab_tests_screen.dart - COMPLETE REWRITE
// Now fetches real data from Firebase and includes AI explanations
// ============================================================================
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/lab_service.dart';
import '../../../core/services/ai_service.dart';
import '../../../core/models/patient_lab_result.dart';
import '../../widgets/app_drawer.dart';

class LabTestsScreen extends StatefulWidget {
  const LabTestsScreen({super.key});

  @override
  State<LabTestsScreen> createState() => _LabTestsScreenState();
}

class _LabTestsScreenState extends State<LabTestsScreen> {
  final LabService _labService = LabService();
  final _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isLoadingExplanation = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _currentuid {
    final user = FirebaseAuth.instance.currentUser;
    return user?.uid ?? '';
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return AppColors.complete;
      case 'pending':
      case 'scheduled':
      case 'ordered':
        return AppColors.pending;
      case 'processing':
      case 'collected':
        return AppColors.warning;
      case 'cancelled':
        return AppColors.error;
      default:
        return AppColors.textSecondary;
    }
  }

  /// Shows detailed lab test results in a bottom sheet
  void _showTestDetails(PatientLabResult labResult) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        labResult.testName,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _getStatusColor(labResult.status),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        labResult.status.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),
                Text(
                  'Test Code: ${labResult.testCode}',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),

                const SizedBox(height: 24),

                // Test Information
                _buildDetailRow('Ordered By', labResult.doctorName),
                _buildDetailRow(
                  'Ordered Date',
                  DateFormat('MMM d, yyyy').format(labResult.orderedDate),
                ),
                _buildDetailRow(
                  'Scheduled Date',
                  DateFormat('MMM d, yyyy').format(labResult.scheduledDate),
                ),
                _buildDetailRow('Scheduled Time', labResult.scheduledTime),
                if (labResult.completedDate != null)
                  _buildDetailRow(
                    'Completed Date',
                    DateFormat('MMM d, yyyy').format(labResult.completedDate!),
                  ),

                // Test Results (if completed)
                if (labResult.status == 'completed' && 
                    labResult.results.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const Text(
                    'Test Results',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...labResult.results.entries.map((entry) {
                    final paramName = entry.key;
                    final paramData = entry.value;
                    final value = paramData['value'];
                    final unit = paramData['unit'];
                    final isNormal = paramData['isNormal'] as bool? ?? true;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isNormal
                            ? Colors.green.withOpacity(0.1)
                            : Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isNormal
                              ? Colors.green.withOpacity(0.3)
                              : Colors.red.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  paramName.replaceAll('_', ' ').toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$value $unit',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            isNormal ? Icons.check_circle : Icons.warning,
                            color: isNormal ? Colors.green : Colors.red,
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ],

                // Notes
                if (labResult.notes.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const Text(
                    'Notes',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    labResult.notes,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],

                // AI Explanation Button (if completed)
                if (labResult.status == 'completed') ...[
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showAIExplanation(labResult);
                      },
                      icon: const Icon(Icons.smart_toy),
                      label: const Text('Get AI Explanation'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAIExplanation(PatientLabResult labResult) async {
    setState(() => _isLoadingExplanation = true);
    
    try {
      // Check if explanation already exists (cached)
      if (labResult.aiExplanation.isNotEmpty) {
        _displayExplanationDialog(labResult.aiExplanation);
        setState(() => _isLoadingExplanation = false);
        return;
      }

      // Generate new explanation
      String resultsSummary = '';
      labResult.results.forEach((parameter, data) {
        resultsSummary += '$parameter: ${data['value']} ${data['unit']}, ';
      });

      final explanation = await AIService.getLabResultExplanation(
        testName: labResult.testName,
        testValue: resultsSummary,
        referenceRange: 'See individual parameters',
        unit: '',
      );
      
      // Save explanation to database for future use
      await _labService.generateAIExplanation(labResult.id);
      
      if (mounted) {
        _displayExplanationDialog(explanation);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to generate explanation: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingExplanation = false);
      }
    }
  }

  void _displayExplanationDialog(String explanation) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.smart_toy, color: AppColors.primary),
            const SizedBox(width: 8),
            const Text('AI Explanation'),
          ],
        ),
        content: SingleChildScrollView(
          child: Text(explanation),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      drawer: const AppDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Lab Tests',
          style: TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        iconTheme: IconThemeData(color: AppColors.textPrimary),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(20),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.inputBackground,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value.toLowerCase();
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search tests by name or code',
                  hintStyle: TextStyle(color: AppColors.textSecondary),
                  prefixIcon: Icon(Icons.search, color: AppColors.primary),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
            ),
          ),

          // Lab Tests List
          Expanded(
            child: StreamBuilder<List<PatientLabResult>>(
              stream: _labService.getPatientLabResults(_currentuid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error: ${snapshot.error}'),
                  );
                }

                final allResults = snapshot.data ?? [];
                
                if (allResults.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.science_outlined, 
                             size: 64, 
                             color: AppColors.textSecondary),
                        const SizedBox(height: 16),
                        Text(
                          'No lab tests found',
                          style: TextStyle(
                            fontSize: 16,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                // Filter results based on search
                final filteredResults = _searchQuery.isEmpty
                    ? allResults
                    : allResults.where((result) {
                        return result.testName.toLowerCase().contains(_searchQuery) ||
                               result.testCode.toLowerCase().contains(_searchQuery);
                      }).toList();

                if (filteredResults.isEmpty) {
                  return Center(
                    child: Text(
                      'No tests found matching "$_searchQuery"',
                      style: TextStyle(
                        fontSize: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: filteredResults.length,
                  itemBuilder: (context, index) {
                    final labResult = filteredResults[index];
                    return InkWell(
                      onTap: () => _showTestDetails(labResult),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.greenLight,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    labResult.testName,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _getStatusColor(labResult.status),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    labResult.status.toUpperCase(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Code: ${labResult.testCode}',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(Icons.calendar_today, size: 18),
                                const SizedBox(width: 8),
                                Text(
                                  DateFormat('MMM d, yyyy').format(
                                    labResult.scheduledDate,
                                  ),
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.access_time, size: 18),
                                const SizedBox(width: 8),
                                Text(
                                  labResult.scheduledTime,
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ],
                            ),
                            if (labResult.status == 'completed') ...[
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextButton.icon(
                                      onPressed: () => _showTestDetails(labResult),
                                      icon: const Icon(Icons.visibility, size: 18),
                                      label: const Text('View Details'),
                                    ),
                                  ),
                                  Expanded(
                                    child: TextButton.icon(
                                      onPressed: _isLoadingExplanation
                                          ? null
                                          : () => _showAIExplanation(labResult),
                                      icon: _isLoadingExplanation
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Icon(Icons.smart_toy, size: 18),
                                      label: const Text('AI Explain'),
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
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}