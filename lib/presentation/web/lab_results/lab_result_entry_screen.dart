// lib/presentation/web/screens/lab/lab_result_entry_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/lab_service.dart';
import '../../../../core/models/patient_lab_result.dart';
import '../widgets/web_app_bar.dart';
import '../widgets/web_sidebar.dart';

class LabResultEntryScreen extends StatefulWidget {
  final String resultId;

  const LabResultEntryScreen({
    super.key,
    required this.resultId,
  });

  @override
  State<LabResultEntryScreen> createState() => _LabResultEntryScreenState();
}

class _LabResultEntryScreenState extends State<LabResultEntryScreen> {
  final LabService _labService = LabService();
  final _formKey = GlobalKey<FormState>();
  
  // Controllers for different test types
  final Map<String, TextEditingController> _controllers = {};
  bool _isSaving = false;

  @override
  void dispose() {
    _controllers.forEach((key, controller) => controller.dispose());
    super.dispose();
  }

  Future<void> _saveResults(PatientLabResult labResult) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      // Build results map from controllers
      final Map<String, Map<String, dynamic>> results = {};
      
      _controllers.forEach((parameter, controller) {
        final value = double.tryParse(controller.text.trim());
        if (value != null) {
          // Get reference range for this parameter
          final refRange = _getExpectedRange(labResult.testCode, parameter);
          final isNormal = _isValueNormal(value, refRange);
          
          results[parameter] = {
            'value': value,
            'unit': _getUnit(labResult.testCode, parameter),
            'isNormal': isNormal,
          };
        }
      });

      await _labService.updateLabResults(widget.resultId, results);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lab results saved successfully'),
            backgroundColor: Colors.green,
          ),
        );
        context.go('/web/lab-tech/tests');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving results: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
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
            currentRoute: '/lab/tests',
          ),
          Expanded(
            child: Column(
              children: [
                const WebAppBar(
                  title: 'Lab Result Entry',
                  isOnDashboard: false,
                ),
                Expanded(
                  child: FutureBuilder<PatientLabResult?>(
                    future: _labService.getLabResultById(widget.resultId),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (snapshot.hasError) {
                        return Center(child: Text('Error: ${snapshot.error}'));
                      }

                      final labResult = snapshot.data;
                      if (labResult == null) {
                        return const Center(child: Text('Lab result not found'));
                      }

                      // Initialize controllers based on test type
                      _initializeControllers(labResult);

                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.arrow_back),
                                  onPressed: () => context.go('/lab/tests'),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        labResult.testName,
                                        style: const TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        'Patient: ${labResult.patientName}',
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 32),

                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Test Info Card
                                Expanded(
                                  child: Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Test Information',
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 24),
                                          _buildInfoRow('Result Number', labResult.resultNumber),
                                          _buildInfoRow('Test Code', labResult.testCode),
                                          _buildInfoRow('Category', labResult.testCategory),
                                          _buildInfoRow('Doctor', labResult.doctorName),
                                          _buildInfoRow('Scheduled Date', labResult.scheduledDate.toString().split(' ')[0]),
                                          _buildInfoRow('Status', labResult.status.toUpperCase()),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(width: 24),

                                // Result Entry Form
                                Expanded(
                                  flex: 2,
                                  child: Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Form(
                                        key: _formKey,
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Enter Test Results',
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 24),
                                            
                                            ..._buildTestFields(labResult.testCode),
                                            
                                            const SizedBox(height: 32),
                                            
                                            SizedBox(
                                              width: double.infinity,
                                              height: 48,
                                              child: ElevatedButton(
                                                onPressed: _isSaving
                                                    ? null
                                                    : () => _saveResults(labResult),
                                                child: _isSaving
                                                    ? const SizedBox(
                                                        height: 20,
                                                        width: 20,
                                                        child: CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          color: Colors.white,
                                                        ),
                                                      )
                                                    : const Text(
                                                        'Save Results',
                                                        style: TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 16,
                                                        ),
                                                      ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _initializeControllers(PatientLabResult labResult) {
    final parameters = _getTestParameters(labResult.testCode);
    
    for (final parameter in parameters) {
      if (!_controllers.containsKey(parameter)) {
        _controllers[parameter] = TextEditingController();
      }
    }
  }

  List<Widget> _buildTestFields(String testCode) {
    final parameters = _getTestParameters(testCode);
    
    return parameters.map((parameter) {
      final controller = _controllers[parameter]!;
      final unit = _getUnit(testCode, parameter);
      final refRange = _getExpectedRange(testCode, parameter);

      return Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: TextFormField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
          ],
          decoration: InputDecoration(
            labelText: parameter,
            suffixText: unit,
            helperText: 'Reference range: $refRange',
            border: const OutlineInputBorder(),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter $parameter value';
            }
            if (double.tryParse(value) == null) {
              return 'Please enter a valid number';
            }
            return null;
          },
        ),
      );
    }).toList();
  }

  List<String> _getTestParameters(String testCode) {
    switch (testCode) {
      case 'CBC':
        return ['Hemoglobin', 'WBC', 'Platelets', 'RBC', 'Hematocrit'];
      case 'LIPID':
        return ['Cholesterol', 'Triglycerides', 'HDL', 'LDL'];
      case 'KIDNEY':
        return ['Creatinine', 'BUN', 'Uric Acid'];
      case 'LIVER':
        return ['ALT', 'AST', 'Albumin', 'Bilirubin'];
      case 'THYROID':
        return ['TSH', 'T3', 'T4'];
      default:
        return ['Value'];
    }
  }

  String _getUnit(String testCode, String parameter) {
    // Return appropriate unit for each parameter
    final units = {
      'Hemoglobin': 'g/dL',
      'WBC': 'cells/mcL',
      'Platelets': 'cells/mcL',
      'RBC': 'million cells/mcL',
      'Hematocrit': '%',
      'Cholesterol': 'mg/dL',
      'Triglycerides': 'mg/dL',
      'HDL': 'mg/dL',
      'LDL': 'mg/dL',
      'Creatinine': 'mg/dL',
      'BUN': 'mg/dL',
      'Uric Acid': 'mg/dL',
      'ALT': 'U/L',
      'AST': 'U/L',
      'Albumin': 'g/dL',
      'Bilirubin': 'mg/dL',
      'TSH': 'mIU/L',
      'T3': 'ng/dL',
      'T4': 'µg/dL',
    };
    
    return units[parameter] ?? 'unit';
  }

  String _getExpectedRange(String testCode, String parameter) {
    final ranges = {
      'Hemoglobin': '12-16',
      'WBC': '4000-11000',
      'Platelets': '150000-400000',
      'RBC': '4.5-5.5',
      'Hematocrit': '36-48',
      'Cholesterol': '<200',
      'Triglycerides': '<150',
      'HDL': '>40',
      'LDL': '<100',
      'Creatinine': '0.7-1.3',
      'BUN': '7-20',
      'Uric Acid': '3.5-7.2',
      'ALT': '7-56',
      'AST': '10-40',
      'Albumin': '3.5-5.5',
      'Bilirubin': '0.1-1.2',
      'TSH': '0.4-4.0',
      'T3': '80-200',
      'T4': '5-12',
    };
    
    return ranges[parameter] ?? 'N/A';
  }

  bool _isValueNormal(double value, String range) {
    // Parse range and check if value is within it
    if (range.contains('<')) {
      final max = double.tryParse(range.replaceAll('<', '').trim());
      return max != null && value < max;
    } else if (range.contains('>')) {
      final min = double.tryParse(range.replaceAll('>', '').trim());
      return min != null && value > min;
    } else if (range.contains('-')) {
      final parts = range.split('-');
      if (parts.length == 2) {
        final min = double.tryParse(parts[0].trim());
        final max = double.tryParse(parts[1].trim());
        return min != null && max != null && value >= min && value <= max;
      }
    }
    return true; // Default to normal if can't parse range
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}