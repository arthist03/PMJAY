import '../utils/responsive_utils.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../widgets/custom_snackbar.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _departmentController = TextEditingController();
  final TextEditingController _positionController = TextEditingController();
  final TextEditingController _experienceController = TextEditingController();
  final TextEditingController _medicalCollegeController = TextEditingController();
  final TextEditingController _specialityController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();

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

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthService>();
    _nameController.text = auth.userName ?? '';
    _departmentController.text = auth.userDepartment ?? '';
    _positionController.text = auth.userPosition ?? '';
    _medicalCollegeController.text = auth.userMedicalCollege ?? '';
    _specialityController.text = auth.userSpeciality ?? '';
    _cityController.text = auth.userCity ?? '';
    _experienceController.text = auth.userYearsOfExperience ?? '';
    _selectedGender = auth.userGender;
    _selectedState = auth.userState;

    // Default to 'Other' if state is not in list (though list covers most)
    if (_selectedState != null && !_indianStates.contains(_selectedState)) {
       if (!_indianStates.contains('Other')) _indianStates.add('Other');
       _selectedState = 'Other'; 
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _departmentController.dispose();
    _positionController.dispose();
    _experienceController.dispose();
    _medicalCollegeController.dispose();
    _specialityController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (_formKey.currentState!.validate()) {
      final auth = context.read<AuthService>();
      final success = await auth.saveOnboardingData(
        fullName: _nameController.text.trim(),
        department: _departmentController.text.trim(),
        position: _positionController.text.trim(),
        yearsOfExperience: _experienceController.text.trim(),
        medicalCollege: _medicalCollegeController.text.trim(),
        speciality: _specialityController.text.trim(),
        city: _cityController.text.trim(),
        state: _selectedState ?? 'Other',
        gender: _selectedGender ?? 'Other',
      );

      if (success) {
        if (mounted) {
          CustomSnackBar.show(context, 'Profile updated successfully!', isError: false);
          Navigator.pop(context);
        }
      } else {
        if (mounted) {
          CustomSnackBar.show(context, auth.error ?? 'Failed to update profile', isError: true);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Edit Profile', style: TextStyle(color: theme.appBarTheme.foregroundColor, fontWeight: FontWeight.bold)),
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        iconTheme: theme.appBarTheme.iconTheme,
      ),
      body: ResponsiveContent(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
               _buildLabel('Full Name', theme),
               _buildTextField(_nameController, 'Enter your full name', Icons.person, theme),
               const SizedBox(height: 16),
               
               _buildLabel('Medical College or Hospital', theme),
               _buildTextField(_medicalCollegeController, 'Enter hospital/college name', Icons.local_hospital, theme),
               const SizedBox(height: 16),

               _buildLabel('Department', theme),
               _buildTextField(_departmentController, 'e.g. Cardiology, General Surgery', Icons.business, theme),
               const SizedBox(height: 16),
               
               _buildLabel('Position / Designation', theme),
               _buildTextField(_positionController, 'e.g. SR, JR, Associate Professor', Icons.badge, theme),
               const SizedBox(height: 16),
               
               _buildLabel('Speciality', theme),
               _buildTextField(_specialityController, 'e.g. Orthopedics', Icons.medical_services, theme),
               const SizedBox(height: 16),

               _buildLabel('Gender', theme),
               DropdownButtonFormField<String>(
                 initialValue: _selectedGender,
                 decoration: InputDecoration(
                   hintText: 'Select Gender',
                   prefixIcon: Icon(Icons.people, color: theme.iconTheme.color),
                   filled: true,
                   fillColor: theme.inputDecorationTheme.fillColor,
                   border: theme.inputDecorationTheme.border,
                   enabledBorder: theme.inputDecorationTheme.enabledBorder,
                   focusedBorder: theme.inputDecorationTheme.focusedBorder,
                 ),
                 isExpanded: true,
                 items: ['Male', 'Female', 'Other'].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                 onChanged: (val) => setState(() => _selectedGender = val),
                 validator: (val) => val == null ? 'Required' : null,
               ),
               const SizedBox(height: 16),

               _buildLabel('City / District', theme),
               _buildTextField(_cityController, 'Enter City', Icons.location_city, theme),
               const SizedBox(height: 16),

               _buildLabel('State', theme),
               DropdownButtonFormField<String>(
                 initialValue: _selectedState,
                 decoration: InputDecoration(
                   hintText: 'Select State',
                   prefixIcon: Icon(Icons.map, color: theme.iconTheme.color),
                   filled: true,
                   fillColor: theme.inputDecorationTheme.fillColor,
                   border: theme.inputDecorationTheme.border,
                   enabledBorder: theme.inputDecorationTheme.enabledBorder,
                   focusedBorder: theme.inputDecorationTheme.focusedBorder,
                 ),
                 isExpanded: true,
                 items: _indianStates.map((s) => DropdownMenuItem(value: s, child: Text(s, overflow: TextOverflow.ellipsis))).toList(),
                 onChanged: (val) => setState(() => _selectedState = val),
                 validator: (val) => val == null ? 'Required' : null,
               ),
               const SizedBox(height: 16),

               _buildLabel('Years of Experience', theme),
               _buildTextField(_experienceController, 'e.g. 5', Icons.timer, theme, isNumber: true),
               const SizedBox(height: 32),

               SizedBox(
                 width: double.infinity,
                 height: 50,
                 child: Consumer<AuthService>(
                   builder: (context, auth, child) {
                     return ElevatedButton(
                       onPressed: auth.isLoading ? null : _saveProfile,
                       style: ElevatedButton.styleFrom(
                         backgroundColor: theme.colorScheme.primary,
                         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                         elevation: 2,
                         foregroundColor: Colors.white,
                       ),
                       child: auth.isLoading
                           ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                           : const Text('Save Changes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                     );
                   },
                 ),
               ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildLabel(String label, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 4),
      child: Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: theme.inputDecorationTheme.hintStyle?.color ?? Colors.grey)),
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint, IconData icon, ThemeData theme, {bool isNumber = false}) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      style: TextStyle(color: theme.textTheme.bodyLarge?.color),
      validator: (val) {
        if (val == null || val.trim().isEmpty) return 'This field is required';
        return null;
      },
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: theme.inputDecorationTheme.hintStyle,
        prefixIcon: Icon(icon, color: theme.iconTheme.color),
        filled: true,
        fillColor: theme.inputDecorationTheme.fillColor,
        border: theme.inputDecorationTheme.border,
        enabledBorder: theme.inputDecorationTheme.enabledBorder,
        focusedBorder: theme.inputDecorationTheme.focusedBorder,
      ),
    );
  }
}
