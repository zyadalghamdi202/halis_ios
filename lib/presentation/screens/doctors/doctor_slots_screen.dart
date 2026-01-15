// ============================================================================
// lib/presentation/screens/doctors/doctor_slots_screen.dart
// FIXED: Now fetches real appointment slots from Firebase
// ============================================================================
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/doctor_service.dart';
import '../../../core/services/appointment_service.dart';
import '../../../core/models/doctor.dart';

class DoctorSlotsScreen extends StatefulWidget {
  final String doctorId;
  
  const DoctorSlotsScreen({super.key, required this.doctorId});

  @override
  State<DoctorSlotsScreen> createState() => _DoctorSlotsScreenState();
}

class _DoctorSlotsScreenState extends State<DoctorSlotsScreen> {
  final DoctorService _doctorService = DoctorService();
  final AppointmentService _appointmentService = AppointmentService();
  
  Doctor? _doctor;
  DateTime _selectedDate = DateTime.now();
  String? _selectedTimeSlot;
  List<Map<String, dynamic>> _availableSlots = [];
  bool _isLoadingSlots = false;

  @override
  void initState() {
    super.initState();
    _loadDoctor();
    _loadAvailableSlots();
  }

  Future<void> _loadDoctor() async {
    // Note: doctorId here is actually the doctor's uid (Firebase Auth UID)
    final doctor = await _doctorService.getDoctorByuid(widget.doctorId);
    if (mounted) {
      setState(() {
        _doctor = doctor;
      });
    }
  }

  Future<void> _loadAvailableSlots() async {
    setState(() {
      _isLoadingSlots = true;
    });

    try {
      final slots = await _appointmentService.getAvailableSlots(
        doctorId: widget.doctorId,
        date: _selectedDate,
        severityClass: null, // Show all slots for now
      );

      if (mounted) {
        // Remove duplicate slots by time
        final Map<String, dynamic> uniqueSlotsMap = {};
        for (final slot in slots) {
          final timeSlot = slot['timeSlot'] as String;
          if (!uniqueSlotsMap.containsKey(timeSlot)) {
            uniqueSlotsMap[timeSlot] = slot;
          }
        }
        final uniqueSlots = uniqueSlotsMap.values.toList().cast<Map<String, dynamic>>();

        setState(() {
          _availableSlots = uniqueSlots;
          _isLoadingSlots = false;
        });
      }
    } catch (e) {
      print('Error loading slots: $e');
      if (mounted) {
        setState(() {
          _isLoadingSlots = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load available slots: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _changeDate(int days) {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: days));
      _selectedTimeSlot = null;
      _loadAvailableSlots();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Available Slots',
          style: TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: _doctor == null
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Doctor Info Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.inputBackground,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.person, 
                                     color: AppColors.primary, 
                                     size: 32),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _doctor!.fullName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _doctor!.specialization,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (_doctor!.rating > 0) ...[
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(Icons.star, size: 16, color: Colors.amber),
                                    const SizedBox(width: 4),
                                    Text(
                                      _doctor!.rating.toStringAsFixed(1),
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Date Selector
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () => _changeDate(-1),
                        icon: const Icon(Icons.chevron_left),
                        color: AppColors.primary,
                      ),
                      Text(
                        DateFormat('EEEE, MMM d, yyyy').format(_selectedDate),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      IconButton(
                        onPressed: () => _changeDate(1),
                        icon: const Icon(Icons.chevron_right),
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Available Slots
                  Expanded(
                    child: _isLoadingSlots
                        ? const Center(child: CircularProgressIndicator())
                        : _availableSlots.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.event_busy, 
                                         size: 64, 
                                         color: AppColors.textSecondary),
                                    const SizedBox(height: 16),
                                    Text(
                                      'No slots available on this date',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    TextButton(
                                      onPressed: () => _changeDate(1),
                                      child: const Text('Try next day'),
                                    ),
                                  ],
                                ),
                              )
                            : GridView.builder(
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  childAspectRatio: 2,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                ),
                                itemCount: _availableSlots.length,
                                itemBuilder: (context, index) {
                                  final slot = _availableSlots[index];
                                  final timeSlot = slot['timeSlot'] as String;
                                  final isSelected = _selectedTimeSlot == timeSlot;
                                  
                                  return InkWell(
                                    onTap: () {
                                      setState(() {
                                        _selectedTimeSlot = timeSlot;
                                      });
                                    },
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppColors.primary
                                            : AppColors.inputBackground,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        timeSlot,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: isSelected
                                              ? Colors.white
                                              : Colors.black,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Continue Button
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _selectedTimeSlot == null
                          ? null
                          : () {
                              context.push(
                                '/book-appointment',
                                extra: {
                                  'doctorId': widget.doctorId,
                                  'doctorName': _doctor!.fullName,
                                  'doctorSpecialization': _doctor!.specialization,
                                  'selectedDate': DateFormat('MMM d, yyyy').format(_selectedDate),
                                  'selectedTime': _selectedTimeSlot,
                                  'appointmentDate': _selectedDate,
                                },
                              );
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        disabledBackgroundColor: AppColors.inputBackground,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Continue',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: _selectedTimeSlot == null
                              ? AppColors.textSecondary
                              : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}