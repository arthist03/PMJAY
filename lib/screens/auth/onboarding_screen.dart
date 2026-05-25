import '../../utils/responsive_utils.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import '../../services/auth_service.dart';
import '../../utils/page_transitions.dart';
import '../../widgets/custom_snackbar.dart';
import '../../widgets/scale_button.dart';
import '../disclaimer_screen.dart';
import '../home_screen.dart';
import '../splash_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _medicalCollegeController = TextEditingController();
  final TextEditingController _experienceController = TextEditingController();
  final TextEditingController _otherDepartmentController = TextEditingController();
  final TextEditingController _otherPositionController = TextEditingController();

  String? _selectedDepartment;
  String? _selectedPosition;
  String? _selectedGender;
  String? _selectedState;

  final List<String> _indianStates = [
    'Andhra Pradesh', 'Arunachal Pradesh', 'Assam', 'Bihar', 'Chhattisgarh', 
    'Goa', 'Gujarat', 'Haryana', 'Himachal Pradesh', 'Jharkhand', 'Karnataka', 
    'Kerala', 'Madhya Pradesh', 'Maharashtra', 'Manipur', 'Meghalaya', 'Mizoram', 
    'Nagaland', 'Odisha', 'Punjab', 'Rajasthan', 'Sikkim', 'Tamil Nadu', 
    'Telangana', 'Tripura', 'Uttar Pradesh', 'Uttarakhand', 'West Bengal', 
    'Delhi', 'Jammu & Kashmir', 'Ladakh', 'Chandigarh', 'Puducherry', 
    'Andaman & Nicobar Islands', 'Lakshadweep', 'Dadra & Nagar Haveli and Daman & Diu', 
    'Other'
  ];

  final List<String> _departments = [
    'MBBS', 'General Medicine', 'General Surgery', 'Orthopedics', 'Cardiology', 
    'Neurology', 'Nephrology', 'Pulmonology', 'Gastroenterology', 
    'Dermatology', 'Psychiatry', 'Pediatrics', 'Obstetrics & Gynecology', 
    'ENT', 'Ophthalmology', 'Anesthesiology', 'Radiology', 
    'Pathology', 'Emergency Medicine', 'Burns & Plastic Surgery', 
    'Urology', 'Oncology', 'Other'
  ];

  final List<String> _positions = [
    'Junior Resident (JR)', 'Senior Resident (SR)', 'Medical Officier (MO)', 'Faculty', 'Consultant', 'Ayushman Mitra', 'Nursing Staff', 'Other'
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
    _cityController.dispose();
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
        // Ensure we don't save "Other" if user typed it
        if (finalDepartment.toLowerCase() == 'other') {
           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please specify a valid department')));
           return;
        }
      }

      String finalPosition = _selectedPosition!;
      if (_selectedPosition == 'Other') {
        finalPosition = _toTitleCase(_otherPositionController.text.trim());
        // Ensure we don't save "Other" if user typed it
        if (finalPosition.toLowerCase() == 'other') {
           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please specify a valid position')));
           return;
        }
      }
      
      final success = await authService.saveOnboardingData(
        fullName: _nameController.text.trim(),
        department: finalDepartment,
        position: finalPosition,
        yearsOfExperience: _experienceController.text.trim(),
        medicalCollege: _medicalCollegeController.text.trim(),
        speciality: finalDepartment, // Using department as speciality
        gender: _selectedGender!,
        state: _selectedState!,
        city: _cityController.text.trim(),
      );

      if (success) {
        if (!mounted) return;
        
        final prefs = await SharedPreferences.getInstance();
        final disclaimerAccepted = prefs.getBool('disclaimer_accepted') ?? false;

        if (disclaimerAccepted) {
           Navigator.of(context).pushReplacement(SlideUpRoute(page: const SplashScreen()));
        } else {
           // We can also route through Splash to Disclaimer, but if we want to be safe:
           // Actually Splash handles the disclaimer check too.
           // So we can just go to Splash for everything.
           Navigator.of(context).pushReplacement(SlideUpRoute(page: const SplashScreen()));
        }

      } else {
         if (mounted) CustomSnackBar.show(context, authService.error ?? 'Failed to save profile', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Complete Your Profile'),
        automaticallyImplyLeading: false, 
        centerTitle: true,
        backgroundColor: theme.appBarTheme.backgroundColor,
        foregroundColor: theme.appBarTheme.foregroundColor,
      ),
      body: ResponsiveContent(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
               FadeInDown(
                 duration: const Duration(milliseconds: 600),
                 child: Text(
                   'Tell us about yourself',
                   style: TextStyle(
                     fontSize: 18,
                     color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
                     fontWeight: FontWeight.w500,
                   ),
                 ),
               ),
               const SizedBox(height: 24),
               
               FadeInUp(
                 duration: const Duration(milliseconds: 600),
                 child: Card(
                   color: theme.cardTheme.color,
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
                             style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                             decoration: InputDecoration(
                               labelText: 'Full Name',
                               prefixIcon: Icon(Icons.person, color: theme.colorScheme.primary),
                               border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                               filled: true,
                               fillColor: theme.inputDecorationTheme.fillColor,
                               labelStyle: theme.inputDecorationTheme.hintStyle,
                             ),
                             validator: (val) {
                               if (val == null || val.trim().length < 2) return 'Enter a valid name (min 2 chars)';
                               return null;
                             },
                           ),
                           const SizedBox(height: 16),
                
                           // City
                           TextFormField(
                             controller: _cityController,
                             textCapitalization: TextCapitalization.words,
                             style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                             decoration: InputDecoration(
                               labelText: 'City / District',
                               prefixIcon: Icon(Icons.location_city, color: theme.colorScheme.primary),
                               border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                               filled: true,
                               fillColor: theme.inputDecorationTheme.fillColor,
                               labelStyle: theme.inputDecorationTheme.hintStyle,
                             ),
                             validator: (val) {
                               if (val == null || val.trim().isEmpty) return 'Please enter your city';
                               return null;
                             },
                           ),
                           const SizedBox(height: 16),

                           // State Dropdown
                           DropdownButtonFormField<String>(
                             value: _selectedState,
                             isExpanded: true,
                             dropdownColor: theme.cardTheme.color,
                             style: TextStyle(color: theme.textTheme.bodyLarge?.color, fontSize: 14),
                             decoration: InputDecoration(
                               labelText: 'State',
                               prefixIcon: Icon(Icons.map, color: theme.colorScheme.primary),
                               border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                               filled: true,
                               fillColor: theme.inputDecorationTheme.fillColor,
                               labelStyle: theme.inputDecorationTheme.hintStyle,
                             ),
                             items: _indianStates.map((state) => DropdownMenuItem(value: state, child: Text(state))).toList(),
                             onChanged: (val) => setState(() => _selectedState = val),
                             validator: (val) => val == null ? 'Select your state' : null,
                           ),
                           const SizedBox(height: 16),

                           // Gender Dropdown
                           DropdownButtonFormField<String>(
                             value: _selectedGender,
                             isExpanded: true,
                             dropdownColor: theme.cardTheme.color,
                             style: TextStyle(color: theme.textTheme.bodyLarge?.color, fontSize: 14),
                             decoration: InputDecoration(
                               labelText: 'Gender',
                               prefixIcon: Icon(Icons.people, color: theme.colorScheme.primary),
                               border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                               filled: true,
                               fillColor: theme.inputDecorationTheme.fillColor,
                               labelStyle: theme.inputDecorationTheme.hintStyle,
                             ),
                             items: ['Male', 'Female', 'Other'].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                             onChanged: (val) => setState(() => _selectedGender = val),
                             validator: (val) => val == null ? 'Select your gender' : null,
                           ),
                           const SizedBox(height: 16),
                
                           // Medical College / Hospital
                           TextFormField(
                             controller: _medicalCollegeController,
                             style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                             decoration: InputDecoration(
                               labelText: 'Medical College / Hospital',
                               prefixIcon: Icon(Icons.domain, color: theme.colorScheme.primary),
                               border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                               filled: true,
                               fillColor: theme.inputDecorationTheme.fillColor,
                               labelStyle: theme.inputDecorationTheme.hintStyle,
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
                             isExpanded: true,
                             dropdownColor: theme.cardTheme.color,
                             style: TextStyle(color: theme.textTheme.bodyLarge?.color, fontSize: 14),
                             decoration: InputDecoration(
                               labelText: 'Speciality',
                               prefixIcon: Icon(Icons.local_hospital, color: theme.colorScheme.primary),
                               border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                               filled: true,
                               fillColor: theme.inputDecorationTheme.fillColor,
                               labelStyle: theme.inputDecorationTheme.hintStyle,
                             ),
                             items: _departments.map((dept) => DropdownMenuItem(value: dept, child: Text(dept))).toList(),
                             onChanged: (val) => setState(() => _selectedDepartment = val),
                             validator: (val) => val == null ? 'Select your speciality' : null,
                           ),
                           if (_selectedDepartment == 'Other') ...[
                             const SizedBox(height: 12),
                             TextFormField(
                               controller: _otherDepartmentController,
                               style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                               decoration: InputDecoration(
                                 labelText: 'Enter Speciality',
                                 prefixIcon: Icon(Icons.edit, color: theme.colorScheme.primary),
                                 border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                 filled: true,
                                 fillColor: theme.inputDecorationTheme.fillColor,
                                 labelStyle: theme.inputDecorationTheme.hintStyle,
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
                             isExpanded: true,
                             dropdownColor: theme.cardTheme.color,
                             style: TextStyle(color: theme.textTheme.bodyLarge?.color, fontSize: 14),
                             decoration: InputDecoration(
                               labelText: 'Position',
                               prefixIcon: Icon(Icons.work, color: theme.colorScheme.primary),
                               border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                               filled: true,
                               fillColor: theme.inputDecorationTheme.fillColor,
                               labelStyle: theme.inputDecorationTheme.hintStyle,
                             ),
                             items: _positions.map((pos) => DropdownMenuItem(value: pos, child: Text(pos))).toList(),
                             onChanged: (val) => setState(() => _selectedPosition = val),
                             validator: (val) => val == null ? 'Select your position' : null,
                           ),
                           if (_selectedPosition == 'Other') ...[
                             const SizedBox(height: 12),
                             TextFormField(
                               controller: _otherPositionController,
                               style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                               decoration: InputDecoration(
                                 labelText: 'Enter Position',
                                 prefixIcon: Icon(Icons.edit, color: theme.colorScheme.primary),
                                 border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                 filled: true,
                                 fillColor: theme.inputDecorationTheme.fillColor,
                                 labelStyle: theme.inputDecorationTheme.hintStyle,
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
                             style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                             decoration: InputDecoration(
                               labelText: 'Years of Experience',
                               prefixIcon: Icon(Icons.timeline, color: theme.colorScheme.primary),
                               border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                               filled: true,
                               fillColor: theme.inputDecorationTheme.fillColor,
                               labelStyle: theme.inputDecorationTheme.hintStyle,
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
                                     color: theme.colorScheme.primary,
                                     borderRadius: BorderRadius.circular(30),
                                     boxShadow: [
                                       BoxShadow(color: theme.colorScheme.primary.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4)),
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
        ), // SingleChildScrollView
        ),
      ); // Scaffold
  }
}
