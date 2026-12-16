import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/driver_service.dart';
import '../utils/app_colors.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _loading = true;
  Map<String, dynamic>? _driver;

  final Map<String, bool> _settings = {
    'notifications': true,
    'locationSharing': true,
    'autoAcceptRides': false,
    'soundAlerts': true,
    'nightMode': false,
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final service = Provider.of<DriverService>(context, listen: false);
    await service.fetchProfile();
    setState(() {
      _driver = service.driverProfile ??
          Provider.of<AuthService>(context, listen: false).user;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Driver Profile')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildHeader(),
                Container(
                  color: Colors.white,
                  child: TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    labelColor: AppColors.dark,
                    unselectedLabelColor: Colors.grey,
                    indicatorColor: AppColors.dark,
                    tabs: const [
                      Tab(icon: Icon(Icons.person), text: 'Personal'),
                      Tab(icon: Icon(Icons.directions_car), text: 'Vehicle'),
                      Tab(icon: Icon(Icons.description), text: 'Documents'),
                      Tab(icon: Icon(Icons.settings), text: 'Settings'),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _personalTab(),
                      _vehicleTab(),
                      _documentsTab(),
                      _settingsTab(),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildHeader() {
    final d = _driver ?? {};
    final details = d['driverDetails'] ?? {};
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      color: Colors.white,
      child: Row(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 44,
                backgroundColor: AppColors.dark,
                child: Text(
                  (d['name']?.toString() ?? 'D').substring(0, 1).toUpperCase(),
                  style: const TextStyle(fontSize: 34, color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(color: AppColors.dark, shape: BoxShape.circle),
                  child: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(d['name']?.toString() ?? 'Driver',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    ),
                    if (d['isVerified'] == true) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.verified, color: AppColors.dark, size: 20),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.star, color: Color(0xFFFFD700), size: 18),
                    Text(' ${details['rating'] ?? 5.0}',
                        style: const TextStyle(fontWeight: FontWeight.w500)),
                    const SizedBox(width: 12),
                    Text('${details['totalRides'] ?? 0} rides',
                        style: const TextStyle(color: Colors.grey, fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.dark.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(details['isOnline'] == true ? 'Online' : 'Active',
                      style: const TextStyle(color: AppColors.dark, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // TAB 1: Personal + Performance stats
  Widget _personalTab() {
    final d = _driver ?? {};
    final details = d['driverDetails'] ?? {};
    final rating = (details['rating'] ?? 5.0).toDouble();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Personal Information',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      OutlinedButton.icon(
                        onPressed: _editPersonal,
                        icon: const Icon(Icons.edit, size: 16),
                        label: const Text('Edit'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _field('Full Name', d['name']?.toString() ?? 'N/A', Icons.person),
                  _field('Email', d['email']?.toString() ?? 'N/A', Icons.email),
                  _field('Phone', d['phone']?.toString() ?? 'N/A', Icons.phone),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Performance Stats',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _statBar('Overall Rating', rating / 5, '${rating.toStringAsFixed(1)}/5.0', AppColors.dark),
                  _statBar('Completion Rate', 0.96, '96%', Colors.blue),
                  _statBar('Acceptance Rate', 0.89, '89%', Colors.orange),
                  const SizedBox(height: 8),
                  _field('Total Earnings', '₹${(details['earnings'] ?? 0).round()}', Icons.account_balance_wallet),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // TAB 2: Vehicle Details
  Widget _vehicleTab() {
    final details = (_driver ?? {})['driverDetails'] ?? {};
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Vehicle Information',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  OutlinedButton.icon(
                    onPressed: _editVehicle,
                    icon: const Icon(Icons.edit, size: 16),
                    label: const Text('Edit'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _field('Vehicle Type', details['vehicleType']?.toString() ?? 'N/A', Icons.category),
              _field('Vehicle Number', details['vehicleNumber']?.toString() ?? 'N/A', Icons.confirmation_number),
              _field('Model', details['vehicleModel']?.toString() ?? 'N/A', Icons.directions_car),
            ],
          ),
        ),
      ),
    );
  }

  // TAB 3: Documents
  Widget _documentsTab() {
    final details = (_driver ?? {})['driverDetails'] ?? {};
    final docs = details['documents'] ?? {};
    final status = details['docStatus'] ?? {};
    final notes = details['docNotes'] ?? {};
    final files = details['docFiles'] ?? {};
    final last4 = details['aadhaarLast4']?.toString() ?? '';
    final docList = [
      {'type': 'Driving License', 'key': 'license', 'icon': Icons.badge, 'value': details['licenseNumber']},
      {'type': 'Aadhaar Card', 'key': 'aadhaar', 'icon': Icons.fingerprint, 'value': last4.isEmpty ? '' : 'XXXX XXXX $last4'},
      {'type': 'Vehicle Registration (RC)', 'key': 'rc', 'icon': Icons.description, 'value': docs['rc']},
      {'type': 'Insurance (optional)', 'key': 'insurance', 'icon': Icons.shield, 'value': docs['insurance']},
    ];
    Color statusColor(String s) => s == 'verified'
        ? AppColors.success
        : s == 'rejected'
            ? Colors.red
            : s == 'pending'
                ? Colors.orange
                : Colors.grey;
    String statusLabel(String s) => s == 'verified'
        ? 'Verified'
        : s == 'rejected'
            ? 'Rejected'
            : s == 'pending'
                ? 'Pending review'
                : 'Not added';
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Document Verification',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...docList.map((doc) {
                final key = doc['key'] as String;
                final value = doc['value']?.toString() ?? '';
                final s = value.isEmpty ? 'none' : (status[key]?.toString() ?? 'pending');
                final note = notes[key]?.toString() ?? '';
                final hasFile = files[key] == true;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(doc['icon'] as IconData, color: AppColors.dark),
                      title: Text(doc['type'] as String),
                      subtitle: Text(
                        value.isEmpty
                            ? 'Number not added'
                            : (s == 'rejected' && note.isNotEmpty ? '$value\nReason: $note' : value),
                      ),
                      isThreeLine: s == 'rejected' && note.isNotEmpty,
                      trailing: Chip(
                        label: Text(statusLabel(s),
                            style: const TextStyle(color: Colors.white, fontSize: 11)),
                        backgroundColor: statusColor(s),
                        padding: EdgeInsets.zero,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 40, bottom: 8),
                      child: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _editDocument(
                              key,
                              doc['type'] as String,
                              currentNumber: value,
                              hasFile: hasFile,
                            ),
                            icon: Icon(hasFile || value.isNotEmpty ? Icons.edit : Icons.upload_file,
                                size: 16),
                            label: Text(hasFile || value.isNotEmpty ? 'Update' : 'Add details'),
                          ),
                          if (hasFile)
                            TextButton.icon(
                              onPressed: () => _viewDocument(key, doc['type'] as String),
                              icon: const Icon(Icons.visibility, size: 16),
                              label: const Text('View'),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              }),
              if (_driver?['isVerified'] != true)
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(children: [
                    Icon(Icons.info_outline, color: Colors.blue, size: 20),
                    SizedBox(width: 8),
                    Expanded(child: Text(
                        'Your account is verified once your license, Aadhaar and RC are approved.',
                        style: TextStyle(color: Colors.blue, fontSize: 13))),
                  ]),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // TAB 4: Settings
  Widget _settingsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('App Preferences',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  _switch('Push Notifications', 'notifications'),
                  _switch('Location Sharing', 'locationSharing'),
                  _switch('Auto Accept Rides', 'autoAcceptRides'),
                  _switch('Sound Alerts', 'soundAlerts'),
                  _switch('Night Mode', 'nightMode'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Account Actions',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _action('Change Password', Icons.lock_outline, () => _snack('Contact support')),
                  _action('Update Bank Details', Icons.account_balance, () => _snack('Contact support')),
                  _action('Logout', Icons.logout, _logout, color: Colors.red),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: Colors.grey, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statBar(String label, double value, String text, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 13)),
              Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 8,
              backgroundColor: color.withOpacity(0.15),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _switch(String label, String key) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      value: _settings[key] ?? false,
      activeColor: AppColors.dark,
      onChanged: (v) => setState(() => _settings[key] = v),
    );
  }

  Widget _action(String label, IconData icon, VoidCallback onTap, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, color: color),
          label: Align(alignment: Alignment.centerLeft, child: Text(label, style: TextStyle(color: color))),
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: color ?? Colors.grey.shade300),
            alignment: Alignment.centerLeft,
          ),
        ),
      ),
    );
  }

  Future<void> _editPersonal() async {
    final d = _driver ?? {};
    final nameC = TextEditingController(text: d['name']?.toString() ?? '');
    final emailC = TextEditingController(text: d['email']?.toString() ?? '');
    final phoneC = TextEditingController(text: d['phone']?.toString() ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Personal Information'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: nameC, decoration: const InputDecoration(labelText: 'Name')),
            const SizedBox(height: 12),
            TextField(controller: emailC, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 12),
            TextField(controller: phoneC, keyboardType: TextInputType.phone, maxLength: 10, decoration: const InputDecoration(labelText: 'Phone', counterText: '')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    final updates = {
      'name': nameC.text.trim(),
      'email': emailC.text.trim(),
      'phone': phoneC.text.trim(),
    };
    nameC.dispose();
    emailC.dispose();
    phoneC.dispose();
    if (ok != true) return;
    await _saveProfile(updates);
  }

  Future<void> _editVehicle() async {
    final details = (_driver ?? {})['driverDetails'] ?? {};
    const types = ['bike', 'auto', 'car', 'mini-truck', 'truck'];
    String? type = types.contains(details['vehicleType']) ? details['vehicleType'] : null;
    final numberC = TextEditingController(text: details['vehicleNumber']?.toString() ?? '');
    final modelC = TextEditingController(text: details['vehicleModel']?.toString() ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Edit Vehicle Information'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(
                value: type,
                decoration: const InputDecoration(labelText: 'Vehicle Type'),
                items: types
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) => setDialog(() => type = v),
              ),
              const SizedBox(height: 12),
              TextField(controller: numberC, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Vehicle Number')),
              const SizedBox(height: 12),
              TextField(controller: modelC, decoration: const InputDecoration(labelText: 'Model')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    final updates = {
      'driverDetails': {
        if (type != null) 'vehicleType': type,
        'vehicleNumber': numberC.text.trim(),
        'vehicleModel': modelC.text.trim(),
      },
    };
    numberC.dispose();
    modelC.dispose();
    if (ok != true) return;
    await _saveProfile(updates);
  }

  /// Add or update one document: the number and the image in a single form.
  Future<void> _editDocument(String docKey, String title,
      {required String currentNumber, required bool hasFile}) async {
    final service = Provider.of<DriverService>(context, listen: false);
    final isAadhaar = docKey == 'aadhaar';
    const hints = {
      'license': 'DL0420110149646',
      'aadhaar': '1234 5678 9012',
      'rc': 'Same as vehicle number, e.g. KA01AB1234',
      'insurance': 'Policy number',
    };
    const labels = {
      'license': 'Driving License Number',
      'aadhaar': 'Aadhaar Number',
      'rc': 'RC (Registration) Number',
      'insurance': 'Insurance Policy Number',
    };
    // Aadhaar is stored masked, so the field starts empty: leave it blank to keep it.
    final numberC = TextEditingController(text: isAadhaar ? '' : currentNumber);
    Uint8List? imageBytes;
    String imageName = '$docKey.jpg';
    String? error;
    bool submitting = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) {
          Future<void> chooseImage() async {
            final source = await showModalBottomSheet<ImageSource>(
              context: ctx,
              builder: (sheet) => SafeArea(
                child: Wrap(children: [
                  ListTile(
                    leading: const Icon(Icons.photo_camera),
                    title: const Text('Take a photo'),
                    onTap: () => Navigator.pop(sheet, ImageSource.camera),
                  ),
                  ListTile(
                    leading: const Icon(Icons.photo_library),
                    title: const Text('Choose from gallery'),
                    onTap: () => Navigator.pop(sheet, ImageSource.gallery),
                  ),
                ]),
              ),
            );
            if (source == null) return;
            try {
              final picked = await ImagePicker()
                  .pickImage(source: source, maxWidth: 1600, imageQuality: 80);
              if (picked == null) return;
              final bytes = await picked.readAsBytes();
              if (bytes.length > 3 * 1024 * 1024) {
                setDialog(() => error = 'Image is too large (max 3 MB)');
                return;
              }
              setDialog(() {
                imageBytes = bytes;
                imageName = picked.name.isEmpty ? '$docKey.jpg' : picked.name;
                error = null;
              });
            } catch (_) {
              setDialog(() => error = 'Could not read the image');
            }
          }

          Future<void> save() async {
            final number = numberC.text.trim();
            if (number.isEmpty && currentNumber.isEmpty) {
              setDialog(() => error = 'Enter the ${labels[docKey]}');
              return;
            }
            if (imageBytes == null && !hasFile) {
              setDialog(() => error = 'Add a photo of the document');
              return;
            }
            setDialog(() {
              submitting = true;
              error = null;
            });

            // 1) number (skipped when unchanged)
            if (number.isNotEmpty && (isAadhaar || number != currentNumber)) {
              final payload = switch (docKey) {
                'license' => {'driverDetails': {'licenseNumber': number}},
                _ => {'driverDetails': {'documents': {docKey: number}}},
              };
              final ok = await service.updateProfile(payload);
              if (!ok) {
                if (ctx.mounted) {
                  setDialog(() {
                    submitting = false;
                    error = service.lastProfileError ?? 'Could not save the number';
                  });
                }
                return;
              }
            }

            // 2) image (only when a new one was chosen)
            if (imageBytes != null) {
              final ok = await service.uploadDocument(docKey, imageBytes!, imageName);
              if (!ok) {
                if (ctx.mounted) {
                  setDialog(() {
                    submitting = false;
                    error = service.lastProfileError ?? 'Could not upload the image';
                  });
                }
                return;
              }
            }
            if (ctx.mounted) Navigator.pop(ctx);
          }

          return AlertDialog(
            title: Text(title),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                  controller: numberC,
                  enabled: !submitting,
                  keyboardType: isAadhaar ? TextInputType.number : TextInputType.text,
                  textCapitalization: TextCapitalization.characters,
                  maxLength: isAadhaar ? 14 : 30,
                  decoration: InputDecoration(
                    labelText: labels[docKey],
                    counterText: '',
                    hintText: isAadhaar && currentNumber.isNotEmpty
                        ? '$currentNumber (leave blank to keep)'
                        : hints[docKey],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  height: 150,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: imageBytes != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.memory(imageBytes!, fit: BoxFit.cover),
                        )
                      : Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(hasFile ? Icons.check_circle : Icons.image_outlined,
                                  size: 36, color: hasFile ? AppColors.success : Colors.grey),
                              const SizedBox(height: 6),
                              Text(hasFile ? 'Image already uploaded' : 'No image yet',
                                  style: const TextStyle(color: Colors.grey)),
                            ],
                          ),
                        ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: submitting ? null : chooseImage,
                  icon: const Icon(Icons.photo_camera, size: 16),
                  label: Text(imageBytes != null || hasFile ? 'Change photo' : 'Add photo'),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                ],
                const SizedBox(height: 8),
                Text(
                  isAadhaar
                      ? 'Only the last 4 digits of your Aadhaar are stored. The document goes to "Pending" until reviewed.'
                      : 'The document goes to "Pending" until it is reviewed.',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ]),
            ),
            actions: [
              TextButton(
                onPressed: submitting ? null : () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: submitting ? null : save,
                child: Text(submitting ? 'Saving...' : 'Save'),
              ),
            ],
          );
        },
      ),
    );
    numberC.dispose();
    if (!mounted) return;
    setState(() => _driver = service.driverProfile ?? _driver);
  }


  Future<void> _viewDocument(String docKey, String title) async {
    final service = Provider.of<DriverService>(context, listen: false);
    final bytes = await service.fetchDocumentImage(docKey);
    if (!mounted) return;
    if (bytes == null) {
      _snack('Could not load the document');
      return;
    }
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            Flexible(child: InteractiveViewer(child: Image.memory(bytes))),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ],
        ),
      ),
    );
  }

  Future<void> _saveProfile(Map<String, dynamic> updates) async {
    final service = Provider.of<DriverService>(context, listen: false);
    final success = await service.updateProfile(updates);
    if (!mounted) return;
    if (success) {
      setState(() => _driver = service.driverProfile);
      _snack('Profile updated');
    } else {
      _snack(service.lastProfileError ?? 'Update failed');
    }
  }

  Future<void> _logout() async {
    await Provider.of<AuthService>(context, listen: false).logout();
    if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (r) => false);
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}
