import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import '../../services/auth_service.dart';
import '../../utils/page_transitions.dart';
import '../../widgets/custom_snackbar.dart';
import '../../widgets/scale_button.dart';
import '../disclaimer_screen.dart';
import '../home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _medicalCollegeController = TextEditingController();
  final TextEditingController _experienceController = TextEditingController();
  final TextEditingController _otherDepartmentController = TextEditingController();
  final TextEditingController _otherPositionController = TextEditingController();

  String? _selectedDepartment;
  String? _selectedPosition;

  final List<String> _departments = [
    'General Medicine', 'General Surgery', 'Orthopedics', 'Cardiology', 
    'Neurology', 'Nephrology', 'Pulmonology', 'Gastroenterology', 
    'Dermatology', 'Psychiatry', 'Pediatrics', 'Obstetrics & Gynecology', 
    'ENT', 'Ophthalmology', 'Anesthesiology', 'Radiology', 
    'Pathology', 'Emergency Medicine', 'Burns & Plastic Surgery', 
    'Urology', 'Oncology', 'Other'
  ];

  final List<String> _positions = [
    'Junior Resident (JR-1)', 'Junior Resident (JR-2)', 'Junior Resident (JR-3)',
    'Senior Resident (SR-1)', 'Senior Resident (SR-2)', 'Senior Resident (SR-3)',
    'Assistant Professor', 'Associate Professor', 'Professor', 
    'Consultant', 'HOD', 'Other'
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authService = Provider.of<AuthService>(context, listen: false);
      if (authService.userName != null) {
        _nameController.text = authService.userName!;
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _medicalCollegeController.dispose();
    _experienceController.dispose();
    _otherDepartmentController.dispose();
    _otherPositionController.dispose();
    super.dispose();
  }

  String _toTitleCase(String text) {
    if (text.isEmpty) return text;
    return text.split(' ').map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  Future<void> _submitProfile() async {
    if (_formKey.currentState!.validate()) {
      final authService = context.read<AuthService>();
      
      String finalDepartment = _selectedDepartment!;
      if (_selectedDepartment == 'Other') {
        finalDepartment = _toTitleCase(_otherDepartmentController.text.trim());
      }

      String finalPosition = _selectedPosition!;
      if (_selectedPosition == 'Other') {
        finalPosition = _toTitleCase(_otherPositionController.text.trim());
      }
      
      final success = await authService.saveOnboardingData(
        fullName: _nameController.text.trim(),
        department: finalDepartment,
        position: finalPosition,
        yearsOfExperience: _experienceController.text.trim(),
        medicalCollege: _medicalCollegeController.text.trim(),
        speciality: finalDepartment, // Using department as speciality
      );

      if (success) {
        if (!mounted) return;
        
        final prefs = await SharedPreferences.getInstance();
        final disclaimerAccepted = prefs.getBool('disclaimer_accepted') ?? false;

        if (disclaimerAccepted) {
           Navigator.of(context).pushReplacement(SlideUpRoute(page: const HomeScreen()));
        } else {
           Navigator.of(context).pushReplacement(SlideUpRoute(page: const DisclaimerScreen()));
        }

      } else {
         if (mounted) CustomSnackBar.show(context, authService.error ?? 'Failed to save profile', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FF),
      appBar: AppBar(
        title: const Text('Complete Your Profile'),
        automaticallyImplyLeading: false, 
        centerTitle: true,
        backgroundColor: const Color(0xFF0080FF),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
               FadeInDown(
                 duration: const Duration(milliseconds: 600),
                 child: const Text(
                   'Tell us about yourself',
                   style: TextStyle(
                     fontSize: 18,
                     color: Colors.grey,
                     fontWeight: FontWeight.w500,
                   ),
                 ),
               ),
               const SizedBox(height: 24),
               
               FadeInUp(
                 duration: const Duration(milliseconds: 600),
                 child: Card(
                   elevation: 4,
                   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                   child: Padding(
                     padding: const EdgeInsets.all(24.0),
                     child: Form(
                       key: _formKey,
                       child: Column(
                         crossAxisAlignment: CrossAxisAlignment.stretch,
                         children: [
                           // Full Name
                           TextFormField(
                             controller: _nameController,
                             decoration: InputDecoration(
                               labelText: 'Full Name',
                               prefixIcon: const Icon(Icons.person, color: Color(0xFF0080FF)),
                               border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                               filled: true,
                               fillColor: Colors.grey[50],
                             ),
                             validator: (val) {
                               if (val == null || val.trim().length < 2) return 'Enter a valid name (min 2 chars)';
                               return null;
                             },
                           ),
                           const SizedBox(height: 16),
                
                           // Medical College / Hospital
                           TextFormField(
                             controller: _medicalCollegeController,
                             decoration: InputDecoration(
                               labelText: 'Medical College / Hospital',
                               prefixIcon: const Icon(Icons.domain, color: Color(0xFF0080FF)),
                               border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                               filled: true,
                               fillColor: Colors.grey[50],
                             ),
                             validator: (val) {
                               if (val == null || val.trim().length < 2) return 'Enter valid hospital name';
                               return null;
                             },
                           ),
                           const SizedBox(height: 16),

                           // Speciality Dropdown
                           DropdownButtonFormField<String>(
                             value: _selectedDepartment,
                             decoration: InputDecoration(
                               labelText: 'Speciality',
                               prefixIcon: const Icon(Icons.local_hospital, color: Color(0xFF0080FF)),
                               border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                               filled: true,
                               fillColor: Colors.grey[50],
                             ),
                             items: _departments.map((dept) => DropdownMenuItem(value: dept, child: Text(dept, style: const TextStyle(fontSize: 14)))).toList(),
                             onChanged: (val) => setState(() => _selectedDepartment = val),
                             validator: (val) => val == null ? 'Select your speciality' : null,
                           ),
                           if (_selectedDepartment == 'Other') ...[
                             const SizedBox(height: 12),
                             TextFormField(
                               controller: _otherDepartmentController,
                               decoration: InputDecoration(
                                 labelText: 'Enter Speciality',
                                 prefixIcon: const Icon(Icons.edit, color: Color(0xFF0080FF)),
                                 border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                 filled: true,
                                 fillColor: Colors.grey[50],
                               ),
                               validator: (val) {
                                 if (val == null || val.trim().isEmpty) return 'Please enter your speciality';
                                 return null;
                               },
                             ),
                           ],
                           const SizedBox(height: 16),
                
                           // Position Dropdown
                           DropdownButtonFormField<String>(
                             value: _selectedPosition,
                             decoration: InputDecoration(
                               labelText: 'Position',
                               prefixIcon: const Icon(Icons.work, color: Color(0xFF0080FF)),
                               border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                               filled: true,
                               fillColor: Colors.grey[50],
                             ),
                             items: _positions.map((pos) => DropdownMenuItem(value: pos, child: Text(pos, style: const TextStyle(fontSize: 14)))).toList(),
                             onChanged: (val) => setState(() => _selectedPosition = val),
                             validator: (val) => val == null ? 'Select your position' : null,
                           ),
                           if (_selectedPosition == 'Other') ...[
                             const SizedBox(height: 12),
                             TextFormField(
                               controller: _otherPositionController,
                               decoration: InputDecoration(
                                 labelText: 'Enter Position',
                                 prefixIcon: const Icon(Icons.edit, color: Color(0xFF0080FF)),
                                 border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                 filled: true,
                                 fillColor: Colors.grey[50],
                               ),
                               validator: (val) {
                                 if (val == null || val.trim().isEmpty) return 'Please enter your position';
                                 return null;
                               },
                             ),
                           ],
                           const SizedBox(height: 16),
                
                           // Years of Experience
                           TextFormField(
                             controller: _experienceController,
                             keyboardType: TextInputType.number,
                             decoration: InputDecoration(
                               labelText: 'Years of Experience',
                               prefixIcon: const Icon(Icons.timeline, color: Color(0xFF0080FF)),
                               border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                               filled: true,
                               fillColor: Colors.grey[50],
                             ),
                             validator: (val) {
                               if (val == null || val.isEmpty) return 'Required';
                               final n = int.tryParse(val);
                               if (n == null || n < 0 || n > 50) return 'Enter 0-50';
                               return null;
                             },
                           ),
                           const SizedBox(height: 32),
                
                           // Submit Button
                           authService.isLoading 
                             ? const Center(child: CircularProgressIndicator())
                             : ScaleButton(
                                 onTap: _submitProfile,
                                 child: Container(
                                   width: double.infinity,
                                   padding: const EdgeInsets.symmetric(vertical: 16),
                                   decoration: BoxDecoration(
                                     color: const Color(0xFF0080FF),
                                     borderRadius: BorderRadius.circular(30),
                                     boxShadow: [
                                       BoxShadow(color: const Color(0xFF0080FF).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4)),
                                     ],
                                   ),
                                   child: const Text(
                                     'Complete Setup',
                                     textAlign: TextAlign.center,
                                     style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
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
        ),
      ),
    );
  }
}
