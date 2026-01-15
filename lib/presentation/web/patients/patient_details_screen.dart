// lib/presentation/web/patients/patient_details_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/diagnosis.dart';
import '../../../core/models/patient_lab_result.dart';

class PatientDetailsScreen extends StatefulWidget {
  final String patientId;
  final String? appointmentId;

  const PatientDetailsScreen({
    required this.patientId,
    this.appointmentId,
    super.key,
  });

  @override
  State<PatientDetailsScreen> createState() => _PatientDetailsScreenState();
}

class _PatientDetailsScreenState extends State<PatientDetailsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  late TextEditingController _diagnosisController;
  late TextEditingController _treatmentController;
  late TextEditingController _notesController;

  String _selectedSeverity = 'healthy';
  String _doctorId = '';
  String _doctorName = '';
  Map<String, dynamic>? _patientData;
  List<Diagnosis> _pastDiagnoses = [];
  List<PatientLabResult> _pastLabTests = [];
  bool _isLoading = true;
  bool _isSavingDiagnosis = false;
  bool _showLabTestModal = false;
  String _selectedTestType = 'CBC';

  final List<String> _labTestTypes = [
    'CBC',
    'Lipid Profile',
    'Kidney Function Test',
    'Liver Function Test',
    'HbA1c',
    'TSH',
    'Glucose',
    'Thyroid Profile'
  ];

  @override
  void initState() {
    super.initState();
    _diagnosisController = TextEditingController();
    _treatmentController = TextEditingController();
    _notesController = TextEditingController();
    _fetchPatientData();
    _fetchDoctorInfo();
  }

  @override
  void dispose() {
    _diagnosisController.dispose();
    _treatmentController.dispose();
    _notesController.dispose();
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
          final doctorDoc = doctorQuery.docs.first;
          setState(() {
            _doctorId = doctorDoc.id;
            _doctorName = doctorDoc['fullName'] ?? 'Unknown Doctor';
          });
        }
      }
    } catch (e) {
      print('Error fetching doctor info: $e');
    }
  }

  Future<void> _fetchPatientData() async {
    try {
      // Fetch patient info from users collection
      final userDoc =
          await _firestore.collection('users').doc(widget.patientId).get();

      if (userDoc.exists) {
        setState(() {
          _patientData = userDoc.data();
        });
      }

      // Fetch past diagnoses
      final diagnosisQuery = await _firestore
          .collection('diagnoses')
          .where('patientId', isEqualTo: widget.patientId)
          .orderBy('createdAt', descending: true)
          .get();

      final diagnoses = diagnosisQuery.docs
          .map((doc) => Diagnosis.fromFirestore(doc))
          .toList();

      // Fetch past lab tests
      final labTestQuery = await _firestore
          .collection('patientLabResults')
          .where('patientId', isEqualTo: widget.patientId)
          .orderBy('orderedDate', descending: true)
          .get();

      final labTests = labTestQuery.docs
          .map((doc) => PatientLabResult.fromFirestore(doc))
          .toList();

      setState(() {
        _pastDiagnoses = diagnoses;
        _pastLabTests = labTests;
        _isLoading = false;
      });
    } catch (e) {
      print('Error fetching patient data: $e');
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading patient data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveDiagnosis() async {
    if (_diagnosisController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a diagnosis'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSavingDiagnosis = true;
    });

    try {
      final now = DateTime.now();
      final diagnosis = Diagnosis(
        id: '', // Will be set by Firestore
        patientId: widget.patientId,
        patientName: _patientData?['fullName'] ?? 'Unknown Patient',
        doctorId: _doctorId,
        doctorName: _doctorName,
        appointmentId: widget.appointmentId ?? '',
        diagnosis: _diagnosisController.text.trim(),
        treatment: _treatmentController.text.trim(),
        notes: _notesController.text.trim(),
        severity: _selectedSeverity,
        createdAt: now,
        updatedAt: now,
        createdBy: _doctorId,
      );

      // Save diagnosis to Firestore
      final docRef =
          await _firestore.collection('diagnoses').add(diagnosis.toFirestore());

      // Update appointment if appointmentId exists
      if (widget.appointmentId != null && widget.appointmentId!.isNotEmpty) {
        await _firestore.collection('appointments').doc(widget.appointmentId).update({
          'diagnosisId': docRef.id,
          'status': 'completed',
          'severity': _selectedSeverity,
          'completedAt': FieldValue.serverTimestamp(),
        });
      }

      // Clear form
      _diagnosisController.clear();
      _treatmentController.clear();
      _notesController.clear();
      setState(() {
        _selectedSeverity = 'healthy';
        _isSavingDiagnosis = false;
      });

      // Refresh diagnoses list
      _fetchPatientData();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Diagnosis saved successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('Error saving diagnosis: $e');
      setState(() {
        _isSavingDiagnosis = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving diagnosis: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _requestLabTest() async {
    try {
      final now = DateTime.now();
      final testCodeMap = {
        'CBC': 'CBC',
        'Lipid Profile': 'LIPID',
        'Kidney Function Test': 'KIDNEY',
        'Liver Function Test': 'LIVER',
        'HbA1c': 'HBA1C',
        'TSH': 'TSH',
        'Glucose': 'GLUCOSE',
        'Thyroid Profile': 'THYROID',
      };

      await _firestore.collection('patientLabResults').add({
        'patientId': widget.patientId,
        'patientName': _patientData?['fullName'] ?? 'Unknown Patient',
        'doctorId': _doctorId,
        'doctorName': _doctorName,
        'testName': _selectedTestType,
        'testCode': testCodeMap[_selectedTestType] ?? 'UNKNOWN',
        'testCategory': 'General',
        'status': 'requested',
        'orderedDate': FieldValue.serverTimestamp(),
        'scheduledDate': Timestamp.fromDate(now.add(const Duration(days: 1))),
        'scheduledTime': '10:00 AM',
        'results': {},
        'recommendations': [],
        'flaggedAbnormalities': [],
        'attachments': [],
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      setState(() {
        _showLabTestModal = false;
        _selectedTestType = 'CBC';
      });

      // Refresh lab tests list
      _fetchPatientData();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lab test requested successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('Error requesting lab test: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error requesting lab test: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Color _getSeverityColor(String severity) {
    switch (severity) {
      case 'healthy':
        return Colors.green;
      case 'needs_checkup':
        return Colors.orange;
      case 'severe':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Patient Details'),
          backgroundColor: AppColors.primary,
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_patientData?['fullName'] ?? 'Patient Details'),
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/web/dashboard'),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Patient Header
            _buildPatientHeader(),
            // Main Content
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left Column - Medical Info
                  Expanded(
                    flex: 2,
                    child: Column(
                      children: [
                        // _buildMedicalHistoryCard(),
                        const SizedBox(height: 24),
                        _buildPastDiagnosesCard(),
                        const SizedBox(height: 24),
                        _buildPastLabTestsCard(),
                        const SizedBox(height: 24),
                        _buildDiagnosisEntryCard(),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  // Right Column - Classification
                  SizedBox(
                    width: 300,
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
    final age = _patientData?['age'] ?? 'N/A';
    final gender = _patientData?['gender'] ?? 'N/A';
    final patientName = _patientData?['fullName'] ?? 'Unknown';

    return Container(
      color: AppColors.primary.withOpacity(0.1),
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: AppColors.primary,
            child: Text(
              patientName.isEmpty ? '?' : patientName[0].toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  patientName,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '$age years • $gender',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Widget _buildMedicalHistoryCard() {
  //   final medicalHistory =
  //       _patientData?['medicalHistory'] ?? 'No medical history available';

  //   return Card(
  //     elevation: 2,
  //     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  //     child: Padding(
  //       padding: const EdgeInsets.all(20),
  //       child: Column(
  //         crossAxisAlignment: CrossAxisAlignment.start,
  //         children: [
  //           const Text(
  //             'Medical History',
  //             style: TextStyle(
  //               fontSize: 18,
  //               fontWeight: FontWeight.bold,
  //             ),
  //           ),
  //           const SizedBox(height: 12),
  //           Text(
  //             medicalHistory,
  //             style: TextStyle(
  //               fontSize: 14,
  //               color: Colors.grey[700],
  //               height: 1.5,
  //             ),
  //           ),
  //         ],
  //       ),
  //     ),
  //   );
  // }

  Widget _buildPastDiagnosesCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Past Diagnoses',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (_pastDiagnoses.isEmpty)
              Text(
                'No past diagnoses',
                style: TextStyle(color: Colors.grey[600]),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _pastDiagnoses.length,
                itemBuilder: (context, index) {
                  final diagnosis = _pastDiagnoses[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border(
                          left: BorderSide(
                            color: _getSeverityColor(diagnosis.severity),
                            width: 4,
                          ),
                        ),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                diagnosis.diagnosis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      _getSeverityColor(diagnosis.severity)
                                          .withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  diagnosis.severity
                                      .replaceAll('_', ' ')
                                      .toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                        _getSeverityColor(diagnosis.severity),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            DateFormat('MMM dd, yyyy - HH:mm')
                                .format(diagnosis.createdAt),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          if (diagnosis.treatment.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Treatment: ${diagnosis.treatment}',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[700],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPastLabTestsCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Past Lab Tests',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    _showLabTestRequestDialog();
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Request New'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_pastLabTests.isEmpty)
              Text(
                'No lab tests',
                style: TextStyle(color: Colors.grey[600]),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _pastLabTests.length,
                itemBuilder: (context, index) {
                  final test = _pastLabTests[index];
                  final statusColor = test.status == 'completed'
                      ? Colors.green
                      : test.status == 'processing'
                          ? Colors.orange
                          : Colors.blue;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  test.testName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  DateFormat('MMM dd, yyyy')
                                      .format(test.orderedDate),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              test.status
                                  .replaceAll('_', ' ')
                                  .toUpperCase(),
                              style: TextStyle(
                                fontSize: 12,
                                color: statusColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDiagnosisEntryCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter Diagnosis',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _diagnosisController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Enter patient diagnosis, symptoms, and treatment plan...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(
                    color: AppColors.primary,
                    width: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _treatmentController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Treatment plan...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(
                    color: AppColors.primary,
                    width: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Additional notes...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(
                    color: AppColors.primary,
                    width: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSavingDiagnosis ? null : _saveDiagnosis,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: _isSavingDiagnosis
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : const Text('Save Diagnosis'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClassificationPanel() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Patient Classification',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'This affects appointment priority and scheduling',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 16),
            Column(
              children: ['healthy', 'needs_checkup', 'severe'].map((level) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedSeverity = level;
                      });
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: _selectedSeverity == level
                              ? AppColors.primary
                              : Colors.grey[300]!,
                          width: _selectedSeverity == level ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        color: _selectedSeverity == level
                            ? AppColors.primary.withOpacity(0.05)
                            : Colors.transparent,
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Radio<String>(
                            value: level,
                            groupValue: _selectedSeverity,
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _selectedSeverity = value;
                                });
                              }
                            },
                            activeColor: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              level.replaceAll('_', ' ').toUpperCase(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: _getSeverityColor(level),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  // Lab test request dialog
  void _showLabTestRequestDialog() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Dialog(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Request Lab Test',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _selectedTestType,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Select Test Type',
                      border: OutlineInputBorder(),
                    ),
                    items: _labTestTypes
                        .map((test) => DropdownMenuItem(
                              value: test,
                              child: Text(test),
                            ))
                        .toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedTestType = value ?? 'CBC';
                      });
                    },
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            _requestLabTest();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Request Test'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Lab Test Request Modal (deprecated - use _showLabTestRequestDialog instead)
  void _buildLabTestModal() {
    _showLabTestRequestDialog();
  }
}
