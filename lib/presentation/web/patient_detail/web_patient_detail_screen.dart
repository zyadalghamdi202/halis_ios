// lib/presentation/web/patient_detail/web_patient_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/diagnosis.dart';

class WebPatientDetailScreen extends StatefulWidget {
  final String patientId;
  final String appointmentId;

  const WebPatientDetailScreen({
    super.key,
    required this.patientId,
    required this.appointmentId,
  });

  @override
  State<WebPatientDetailScreen> createState() => _WebPatientDetailScreenState();
}

class _WebPatientDetailScreenState extends State<WebPatientDetailScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Map<String, dynamic>? patientData;
  List<Diagnosis> pastDiagnoses = [];
  List<Map<String, dynamic>> pastLabTests = [];
  String doctorId = '';
  String doctorName = '';

  final diagnosisController = TextEditingController();
  final treatmentController = TextEditingController();
  final notesController = TextEditingController();

  String selectedSeverity = 'healthy';
  List<String> selectedSymptoms = [];
  bool followUpRequired = false;
  int? followUpDays;
  bool isRequestingLabTest = false;
  String selectedTestType = 'CBC';
  bool isSavingDiagnosis = false;

  final testTypes = {
    'CBC': 'Complete Blood Count',
    'LIPID': 'Lipid Profile',
    'KIDNEY': 'Kidney Function Test',
    'LIVER': 'Liver Function Test',
    'THYROID': 'Thyroid Function Test',
    'HBA1C': 'HbA1c (Diabetes Test)',
    'TSH': 'TSH Test',
    'GLUCOSE': 'Fasting Glucose',
  };

  @override
  void initState() {
    super.initState();
    _fetchDoctorInfo();
    _fetchPatientData();
    _fetchPastDiagnoses();
    _fetchPastLabTests();
  }

  @override
  void dispose() {
    diagnosisController.dispose();
    treatmentController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> _fetchDoctorInfo() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        final doctorQuery = await _firestore
            .collection('users')
            .where('uid', isEqualTo: user.uid)
            .limit(1)
            .get();

        if (doctorQuery.docs.isNotEmpty) {
          final docData = doctorQuery.docs.first.data();
          setState(() {
            doctorId = doctorQuery.docs.first.id;
            doctorName = docData['fullName'] ?? 'Unknown';
          });
        }
      }
    } catch (e) {
      print('Error fetching doctor info: $e');
    }
  }

  Future<void> _fetchPatientData() async {
    try {
      final patientDoc = await _firestore.collection('users').doc(widget.patientId).get();
      if (patientDoc.exists) {
        setState(() {
          patientData = patientDoc.data() as Map<String, dynamic>;
        });
      }
    } catch (e) {
      print('Error fetching patient data: $e');
      _showErrorSnackBar('Failed to load patient data');
    }
  }

  Future<void> _fetchPastDiagnoses() async {
    try {
      final diagnosisSnapshot = await _firestore
          .collection('diagnoses')
          .where('patientId', isEqualTo: widget.patientId)
          .orderBy('createdAt', descending: true)
          .limit(10)
          .get();

      setState(() {
        pastDiagnoses = diagnosisSnapshot.docs
            .map((doc) => Diagnosis.fromFirestore(doc))
            .toList();
      });
    } catch (e) {
      print('Error fetching diagnoses: $e');
    }
  }

  Future<void> _fetchPastLabTests() async {
    try {
      final labSnapshot = await _firestore
          .collection('patientLabResults')
          .where('patientId', isEqualTo: widget.patientId)
          .orderBy('requestedAt', descending: true)
          .limit(10)
          .get();

      setState(() {
        pastLabTests = labSnapshot.docs
            .map((doc) => doc.data() as Map<String, dynamic>)
            .toList();
      });
    } catch (e) {
      print('Error fetching lab tests: $e');
    }
  }

  Future<void> _saveDiagnosis() async {
    if (diagnosisController.text.trim().isEmpty) {
      _showErrorSnackBar('Please enter a diagnosis');
      return;
    }

    setState(() => isSavingDiagnosis = true);

    try {
      final diagnosisDoc = await _firestore.collection('diagnoses').add({
        'patientId': widget.patientId,
        'patientName': patientData?['fullName'] ?? 'Unknown',
        'doctorId': doctorId,
        'doctorName': doctorName,
        'appointmentId': widget.appointmentId,
        'diagnosis': diagnosisController.text.trim(),
        'symptoms': selectedSymptoms,
        'treatment': treatmentController.text.trim(),
        'notes': notesController.text.trim(),
        'severity': selectedSeverity,
        'followUpRequired': followUpRequired,
        'followUpDays': followUpRequired ? followUpDays : null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'createdBy': doctorId,
      });

      // Update appointment with diagnosis reference and status
      await _firestore.collection('appointments').doc(widget.appointmentId).update({
        'diagnosisId': diagnosisDoc.id,
        'status': 'completed',
        'completedAt': FieldValue.serverTimestamp(),
        'severityClass': selectedSeverity,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        _showSuccessSnackBar('Diagnosis saved successfully');
        // Refresh diagnoses list
        await _fetchPastDiagnoses();
        // Clear form
        diagnosisController.clear();
        treatmentController.clear();
        notesController.clear();
        setState(() {
          selectedSeverity = 'healthy';
          selectedSymptoms = [];
          followUpRequired = false;
          followUpDays = null;
        });
      }
    } catch (e) {
      print('Error saving diagnosis: $e');
      if (mounted) {
        _showErrorSnackBar('Failed to save diagnosis. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() => isSavingDiagnosis = false);
      }
    }
  }

  Future<void> _requestLabTest() async {
    if (selectedTestType.isEmpty) {
      _showErrorSnackBar('Please select a test type');
      return;
    }

    try {
      await _firestore.collection('patientLabResults').add({
        'patientId': widget.patientId,
        'patientName': patientData?['fullName'] ?? 'Unknown',
        'doctorId': doctorId,
        'doctorName': doctorName,
        'appointmentId': widget.appointmentId,
        'testCode': selectedTestType,
        'testName': testTypes[selectedTestType] ?? selectedTestType,
        'status': 'requested',
        'requestedAt': FieldValue.serverTimestamp(),
        'requestedBy': doctorId,
        'scheduledDate': null,
        'completedDate': null,
        'results': {},
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        _showSuccessSnackBar('Lab test requested successfully');
        setState(() => isRequestingLabTest = false);
        await _fetchPastLabTests();
      }
    } catch (e) {
      print('Error requesting lab test: $e');
      if (mounted) {
        _showErrorSnackBar('Failed to request lab test');
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (patientData == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Patient Details')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('${patientData?['fullName'] ?? 'Patient'} - Examination'),
        backgroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Patient Header
            _buildPatientHeader(),

            // Main Content
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left Column - Main Content
                  Expanded(
                    flex: 3,
                    child: Column(
                      children: [
                        _buildMedicalHistoryCard(),
                        const SizedBox(height: 24),
                        _buildPastLabTestsCard(),
                        const SizedBox(height: 24),
                        _buildDiagnosisEntryCard(),
                      ],
                    ),
                  ),

                  const SizedBox(width: 24),

                  // Right Column - Classification Panel
                  Expanded(
                    flex: 1,
                    child: _buildClassificationPanel(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPatientHeader() {
    final age = patientData?['age'] ?? 'N/A';
    final gender = patientData?['gender'] ?? 'N/A';

    return Container(
      color: AppColors.primary.withOpacity(0.1),
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: AppColors.primary,
            child: Text(
              (patientData?['fullName'] ?? 'P')[0].toUpperCase(),
              style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 24),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                patientData?['fullName'] ?? 'Unknown',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              Text(
                'Age: $age • Gender: $gender',
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
            ],
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: () => context.go('/web/dashboard'),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Back to Dashboard'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey[200],
              foregroundColor: Colors.grey[800],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicalHistoryCard() {
    final medicalHistory = patientData?['medicalHistory'] as String? ?? 'No medical history recorded';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Medical History',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                medicalHistory,
                style: const TextStyle(fontSize: 14, height: 1.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPastLabTestsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Past Lab Tests',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  onPressed: () => setState(() => isRequestingLabTest = true),
                  icon: const Icon(Icons.add),
                  label: const Text('Request New Test'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (pastLabTests.isEmpty)
              Text(
                'No lab tests found',
                style: TextStyle(color: AppColors.textSecondary),
              )
            else
              Column(
                children: pastLabTests.map((test) {
                  final status = test['status'] as String;
                  final statusColor = status == 'completed'
                      ? Colors.green
                      : status == 'processing'
                          ? Colors.orange
                          : Colors.blue;

                  return Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              test['testName'] as String? ?? 'Unknown Test',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              DateFormat('MMM dd, yyyy').format((test['requestedAt'] as Timestamp).toDate()),
                              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            status.toUpperCase(),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDiagnosisEntryCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter Diagnosis',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: diagnosisController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Enter patient diagnosis...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                filled: true,
                fillColor: Colors.grey[50],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: treatmentController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Recommended treatment plan...',
                labelText: 'Treatment',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                filled: true,
                fillColor: Colors.grey[50],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: notesController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Additional notes...',
                labelText: 'Notes',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                filled: true,
                fillColor: Colors.grey[50],
              ),
            ),
            const SizedBox(height: 16),
            CheckboxListTile(
              value: followUpRequired,
              onChanged: (value) {
                setState(() => followUpRequired = value ?? false);
              },
              title: const Text('Follow-up Required'),
            ),
            if (followUpRequired)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextField(
                  onChanged: (value) {
                    followUpDays = int.tryParse(value);
                  },
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Days until follow-up',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    hintText: '7',
                  ),
                ),
              ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isSavingDiagnosis ? null : _saveDiagnosis,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: isSavingDiagnosis
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
                      )
                    : const Text('Save Diagnosis', style: TextStyle(fontSize: 16, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClassificationPanel() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Patient Classification',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Affects appointment priority and scheduling',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            _buildSeverityOption('healthy', 'Healthy - Regular', Colors.green),
            _buildSeverityOption('needs_checkup', 'Needs Checkup', Colors.orange),
            _buildSeverityOption('severe', 'Severe - Urgent', Colors.red),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  // Severity is already updated when diagnosis is saved
                  _showSuccessSnackBar('Classification will be updated when diagnosis is saved');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                ),
                child: const Text('Update Classification', style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeverityOption(String value, String label, Color color) {
    return GestureDetector(
      onTap: () => setState(() => selectedSeverity = value),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(
            color: selectedSeverity == value ? color : Colors.grey[300]!,
            width: selectedSeverity == value ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
          color: selectedSeverity == value ? color.withOpacity(0.1) : Colors.transparent,
        ),
        child: Row(
          children: [
            Radio<String>(
              value: value,
              groupValue: selectedSeverity,
              onChanged: (newValue) {
                setState(() => selectedSeverity = newValue!);
              },
            ),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
