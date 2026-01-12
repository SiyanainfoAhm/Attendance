import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../services/attendance_site_service.dart';
import '../models/attendance_site.dart';

class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String _selectedRole = 'student';
  String? _selectedSiteId;
  List<AttendanceSite> _sites = [];
  bool _isLoadingSites = false;

  @override
  void initState() {
    super.initState();
    _loadSites();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadSites() async {
    setState(() {
      _isLoadingSites = true;
    });

    try {
      final siteService = AttendanceSiteService();
      _sites = await siteService.getActiveSites();
    } catch (e) {
      // Handle error
    } finally {
      setState(() {
        _isLoadingSites = false;
      });
    }
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final appState = Provider.of<AppState>(context, listen: false);

    final success = await appState.saveProfile(
      name: _nameController.text.trim(),
      role: _selectedRole,
      assignedSiteId: _selectedSiteId,
    );

    if (!mounted) return;

    if (success) {
      // Profile saved, AppState will update and navigation will happen automatically
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appState.error ?? 'Failed to save profile'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Complete Your Profile'),
        automaticallyImplyLeading: false, // Prevent going back
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Welcome! Please complete your profile to continue.',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedRole,
                decoration: const InputDecoration(
                  labelText: 'Role',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.work),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'student',
                    child: Text('Student'),
                  ),
                  DropdownMenuItem(
                    value: 'admin',
                    child: Text('Admin'),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedRole = value!;
                  });
                },
              ),
              const SizedBox(height: 16),
              if (_isLoadingSites)
                const Center(child: CircularProgressIndicator())
              else if (_sites.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('No sites available. Contact administrator.'),
                  ),
                )
              else
                DropdownButtonFormField<String>(
                  value: _selectedSiteId,
                  decoration: const InputDecoration(
                    labelText: 'Assigned Site (Optional)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.location_on),
                  ),
                  items: [
                    const DropdownMenuItem<String>(
                      value: null,
                      child: Text('None'),
                    ),
                    ..._sites.map((site) => DropdownMenuItem<String>(
                          value: site.id,
                          child: Text(site.name),
                        )),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedSiteId = value;
                    });
                  },
                ),
              const SizedBox(height: 32),
              Consumer<AppState>(
                builder: (context, appState, _) {
                  return ElevatedButton(
                    onPressed: appState.isLoading ? null : _handleSubmit,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: appState.isLoading
                        ? const CircularProgressIndicator()
                        : const Text('Save Profile'),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

