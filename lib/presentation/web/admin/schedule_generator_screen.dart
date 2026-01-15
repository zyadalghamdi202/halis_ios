// lib/presentation/web/admin/schedule_generator_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/scheduling_service.dart';
import '../widgets/web_sidebar.dart';
import '../widgets/web_app_bar.dart';

class ScheduleGeneratorScreen extends StatefulWidget {
  const ScheduleGeneratorScreen({super.key});

  @override
  State<ScheduleGeneratorScreen> createState() => _ScheduleGeneratorScreenState();
}

class _ScheduleGeneratorScreenState extends State<ScheduleGeneratorScreen> {
  SchedulingService? _schedulingService;
  
  // Generation settings
  String _periodType = 'week';
  DateTime _startDate = DateTime.now();
  bool _clearExisting = false;
  bool _isDryRun = true;
  
  // Generation state
  bool _isGenerating = false;
  bool _hasGenerated = false;
  Map<String, dynamic>? _generationReport;
  List<Map<String, dynamic>> _previewSlots = [];
  
  // Statistics
  Map<String, int> _stats = {
    'total_doctors': 0,
    'total_patients': 0,
    'total_slots': 0,
    'allocated_slots': 0,
    'unallocated_patients': 0,
  };

  SchedulingService _getSchedulingService() {
    _schedulingService ??= SchedulingService();
    return _schedulingService!;
  }

  @override
  void initState() {
    super.initState();
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    try {
      final firestore = FirebaseFirestore.instance;
      
      final doctorsSnapshot = await firestore
          .collection('users')
          .where('role', isEqualTo: 'doctor')
          .get();
      
      final patientsSnapshot = await firestore
          .collection('users')
          .where('role', isEqualTo: 'patient')
          .get();

      if (mounted) {
        setState(() {
          _stats['total_doctors'] = doctorsSnapshot.docs.length;
          _stats['total_patients'] = patientsSnapshot.docs.length;
        });
      }
    } catch (e) {
      print('❌ Error loading statistics: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading statistics: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _generateSchedule() async {
    setState(() {
      _isGenerating = true;
      _hasGenerated = false;
      _generationReport = null;
      _previewSlots = [];
    });

    try {
      final service = _getSchedulingService();

      // Step 1: Clear existing slots if requested
      if (_clearExisting && !_isDryRun) {
        print('🗑️ Clearing existing slots...');
        await service.clearExistingSlots(
          startDate: _startDate,
          endDate: _periodType == 'week'
              ? _startDate.add(const Duration(days: 7))
              : DateTime(_startDate.year, _startDate.month + 1, _startDate.day),
        );
      }

      // Step 2: Generate slots using service
      print('📅 Generating schedule...');
      final result = await service.generateSlots(
        periodType: _periodType,
        startDate: _startDate,
      );

      if (result == null || result.isEmpty) {
        throw Exception('Failed to generate slots: Invalid response from service');
      }

      final slots = (result['slots'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      
      if (slots.isEmpty) {
        throw Exception('No slots were generated. Check that doctors exist in the system.');
      }

      // Step 3: Calculate report
      final report = _calculateReport(slots);

      // Step 4: Save to Firebase if not dry run
      if (!_isDryRun) {
        print('💾 Saving slots to Firebase...');
        await service.saveSlotsToFirebase(slots: slots);
      }

      if (mounted) {
        setState(() {
          _hasGenerated = true;
          _generationReport = report;
          _previewSlots = slots.take(20).toList();
          _stats['total_slots'] = slots.length;
          _stats['allocated_slots'] = slots.where((s) => s['isReserved'] == true).length;
          _stats['unallocated_patients'] = (_stats['total_patients'] ?? 0) - (_stats['allocated_slots'] ?? 0);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isDryRun
                ? 'Schedule generated (Preview Mode - Not Saved)'
                : 'Schedule generated and saved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('❌ Error generating schedule: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating schedule: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }

  Map<String, dynamic> _calculateReport(List<Map<String, dynamic>> slots) {
    int totalSlots = slots.length;
    int allocatedSlots = slots.where((s) => s['isReserved'] == true).length;
    final severityDistribution = <String, int>{};

    for (var slot in slots) {
      if (slot['isReserved'] == true) {
        final severity = (slot['severityClass'] as String?) ?? 'any';
        severityDistribution[severity] = (severityDistribution[severity] ?? 0) + 1;
      }
    }

    final allocationRate = totalSlots > 0 ? (allocatedSlots / totalSlots * 100) : 0.0;
    final unallocatedPatients = (_stats['total_patients'] ?? 0) - allocatedSlots;

    return {
      'total_slots': totalSlots,
      'allocated_slots': allocatedSlots,
      'unallocated_patients': unallocatedPatients,
      'allocation_rate': allocationRate,
      'severity_distribution': severityDistribution,
    };
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 32),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsPanel() {
    final report = _generationReport!;
    final allocationRate = report['allocation_rate'] as double;
    final severityDist = (report['severity_distribution'] as Map<dynamic, dynamic>)
        .cast<String, int>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Generation Results',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            if (!_isDryRun)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.green.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green.shade700, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Saved to Database',
                      style: TextStyle(
                        color: Colors.green.shade700,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),

        // Summary Cards
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              SizedBox(
                width: 320,
                child: Card(
                  color: allocationRate >= 60 ? Colors.green.shade50 : Colors.orange.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(
                          '${allocationRate.toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: allocationRate >= 60 ? Colors.green : Colors.orange,
                          ),
                        ),
                        const Text('Allocation Rate'),
                        if (allocationRate < 60)
                          const Text(
                            'Below target (60%)',
                            style: TextStyle(fontSize: 12, color: Colors.orange),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                width: 320,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(
                          '${report['unallocated_patients']}',
                          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                        ),
                        const Text('Unallocated Patients'),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Severity Distribution
        if (severityDist.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Severity Distribution',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  ...severityDist.entries.map((entry) {
                    final color = _getSeverityColor(entry.key);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              entry.key.replaceAll('_', ' ').toUpperCase(),
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          Text(
                            '${entry.value} slots',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),

        const SizedBox(height: 16),

        // Preview Table
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Preview (First 20 Slots)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                if (_previewSlots.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    alignment: Alignment.center,
                    child: Column(
                      children: [
                        Icon(Icons.info_outline, size: 48, color: Colors.grey),
                        const SizedBox(height: 16),
                        Text(
                          'No slots generated',
                          style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Check system logs for details',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                  )
                else
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Date')),
                        DataColumn(label: Text('Time')),
                        DataColumn(label: Text('Doctor')),
                        DataColumn(label: Text('Severity Class')),
                        DataColumn(label: Text('Status')),
                      ],
                      rows: _previewSlots.map((slot) {
                        final date = (slot['date'] as Timestamp?)?.toDate();
                        final formattedDate = date != null 
                            ? DateFormat('MMM dd').format(date) 
                            : '--';
                        final timeSlot = (slot['timeSlot'] as String?) ?? '--';
                        final doctorName = (slot['doctorName'] as String?) ?? 'Unknown';
                        final severityClass = (slot['severityClass'] as String?) ?? 'any';
                        final isAvailable = (slot['isAvailable'] as bool?) ?? true;
                        
                        return DataRow(cells: [
                          DataCell(Text(formattedDate)),
                          DataCell(Text(timeSlot)),
                          DataCell(Text(doctorName)),
                          DataCell(Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _getSeverityColor(severityClass).withOpacity(0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              severityClass.replaceAll('_', ' ').toUpperCase(),
                              style: TextStyle(
                                fontSize: 11,
                                color: _getSeverityColor(severityClass),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )),
                          DataCell(Text(isAvailable ? 'Available' : 'Reserved')),
                        ]);
                      }).toList(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Color _getSeverityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'severe':
        return Colors.red;
      case 'needs_checkup':
        return Colors.orange;
      case 'healthy':
        return Colors.green;
      case 'never_visited':
        return Colors.blue;
      case 'any':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          WebSidebar(
            userRole: 'admin',
            userName: '',
            currentRoute: '/web/admin/schedule-generator',
          ),
          Expanded(
            child: Column(
              children: [
                WebAppBar(
                  title: 'Schedule Generator',
                  onLogout: () => context.go('/web/auth'),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Smart Schedule Generator',
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Generate optimized appointment schedules based on severity classification',
                                  style: TextStyle(fontSize: 14, color: Colors.grey),
                                ),
                              ],
                            ),
                            ElevatedButton.icon(
                              onPressed: () => context.go('/web/admin/dashboard'),
                              icon: const Icon(Icons.arrow_back),
                              label: const Text('Back to Dashboard'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.grey.shade200,
                                foregroundColor: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),

                        // Statistics Cards
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatCard(
                                'Total Doctors',
                                _stats['total_doctors'].toString(),
                                Icons.medical_services,
                                Colors.blue,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildStatCard(
                                'Total Patients',
                                _stats['total_patients'].toString(),
                                Icons.people,
                                Colors.green,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildStatCard(
                                'Slots Generated',
                                _stats['total_slots'].toString(),
                                Icons.event,
                                Colors.orange,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildStatCard(
                                'Allocation Rate',
                                (_stats['total_slots'] ?? 0) > 0
                                    ? '${((_stats['allocated_slots'] ?? 0) / (_stats['total_slots'] ?? 1) * 100).toStringAsFixed(1)}%'
                                    : '0%',
                                Icons.check_circle,
                                Colors.purple,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 32),

                        // Configuration Panel
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Generation Settings',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                Row(
                                  children: [
                                    // Period Type
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Period Type',
                                            style: TextStyle(fontWeight: FontWeight.w600),
                                          ),
                                          const SizedBox(height: 8),
                                          DropdownButtonFormField<String>(
                                            value: _periodType,
                                            decoration: const InputDecoration(
                                              border: OutlineInputBorder(),
                                              contentPadding: EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 8,
                                              ),
                                            ),
                                            items: const [
                                              DropdownMenuItem(
                                                value: 'week',
                                                child: Text('Weekly (7 days)'),
                                              ),
                                              DropdownMenuItem(
                                                value: 'month',
                                                child: Text('Monthly (30 days)'),
                                              ),
                                            ],
                                            onChanged: (value) {
                                              setState(() {
                                                _periodType = value!;
                                              });
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    // Start Date
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Start Date',
                                            style: TextStyle(fontWeight: FontWeight.w600),
                                          ),
                                          const SizedBox(height: 8),
                                          InkWell(
                                            onTap: () async {
                                              final date = await showDatePicker(
                                                context: context,
                                                initialDate: _startDate,
                                                firstDate: DateTime.now(),
                                                lastDate: DateTime.now().add(
                                                  const Duration(days: 365),
                                                ),
                                              );
                                              if (date != null) {
                                                setState(() {
                                                  _startDate = date;
                                                });
                                              }
                                            },
                                            child: InputDecorator(
                                              decoration: const InputDecoration(
                                                border: OutlineInputBorder(),
                                                contentPadding: EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 8,
                                                ),
                                                suffixIcon: Icon(Icons.calendar_today),
                                              ),
                                              child: Text(
                                                DateFormat('MMM dd, yyyy').format(_startDate),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                // Options
                                CheckboxListTile(
                                  title: const Text('Clear existing slots before generating'),
                                  subtitle: const Text(
                                    'WARNING: This will delete all existing slots in the selected period',
                                    style: TextStyle(color: Colors.orange, fontSize: 12),
                                  ),
                                  value: _clearExisting,
                                  onChanged: (value) {
                                    setState(() {
                                      _clearExisting = value ?? false;
                                    });
                                  },
                                ),
                                CheckboxListTile(
                                  title: const Text('Dry Run (Preview Only)'),
                                  subtitle: const Text(
                                    'Generate schedules without saving to database',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                  value: _isDryRun,
                                  onChanged: (value) {
                                    setState(() {
                                      _isDryRun = value ?? true;
                                    });
                                  },
                                ),
                                const SizedBox(height: 24),
                                // Generate Button
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: _isGenerating ? null : _generateSchedule,
                                    icon: _isGenerating
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(Icons.auto_awesome),
                                    label: Text(
                                      _isGenerating
                                          ? 'Generating Schedules...'
                                          : (_isDryRun
                                              ? 'Preview Schedule'
                                              : 'Generate & Save Schedule'),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 16),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Results Section
                        if (_hasGenerated) ...[
                          const SizedBox(height: 32),
                          _buildResultsPanel(),
                        ],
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