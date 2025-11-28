import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/user_settings.dart';
import '../services/settings_service.dart';
import '../services/message_service.dart';
import '../services/location_service.dart';
import 'emergency_screen.dart';

class SetupScreen extends StatefulWidget {
  final UserSettings? initialSettings;

  const SetupScreen({super.key, this.initialSettings});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late List<Recipient> _recipients;
  final SettingsService _settingsService = SettingsService();
  final MessageService _messageService = MessageService();
  LocationService get _locationService => LocationService();
  bool _locationPermissionGranted = false;
  bool _isTestingLocation = false;
  String? _locationTestResult;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialSettings?.name ?? '',
    );
    _recipients = widget.initialSettings?.recipients ?? [];
    if (_recipients.isEmpty) {
      _recipients.add(
        Recipient(
          name: '',
          channels: [ContactChannel(type: ContactType.email, value: '')],
        ),
      );
    }
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    setState(() {
      _locationPermissionGranted =
          (permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse);
    });
    if (_locationPermissionGranted) {
      _testLocation();
    }
  }

  Future<void> _testLocation() async {
    setState(() {
      _isTestingLocation = true;
      _locationTestResult = 'Verifying location access...';
    });

    try {
      Position position = await _locationService.getCurrentLocation();
      String address;
      try {
        address = await _locationService.getAddressFromCoordinates(
          position.latitude,
          position.longitude,
        );
      } catch (e) {
        address = 'Unknown Location';
      }

      if (mounted) {
        setState(() {
          _locationTestResult =
              '✓ Verified: $address\n(Lat: ${position.latitude.toStringAsFixed(4)}, Lon: ${position.longitude.toStringAsFixed(4)})';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _locationTestResult = '⚠ Error: Could not fetch location. $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isTestingLocation = false;
        });
      }
    }
  }

  Future<void> _requestPermission() async {
    LocationPermission permission = await Geolocator.requestPermission();
    setState(() {
      _locationPermissionGranted =
          (permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _addRecipient() {
    setState(() {
      _recipients.add(
        Recipient(
          name: '',
          channels: [ContactChannel(type: ContactType.email, value: '')],
        ),
      );
    });
  }

  void _removeRecipient(int index) {
    setState(() {
      _recipients.removeAt(index);
    });
  }

  void _addChannel(Recipient recipient) {
    setState(() {
      recipient.channels.add(
        ContactChannel(type: ContactType.email, value: ''),
      );
    });
  }

  void _removeChannel(Recipient recipient, int index) {
    setState(() {
      recipient.channels.removeAt(index);
    });
  }

  Future<void> _saveSettings() async {
    if (!_locationPermissionGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please grant location permission to continue.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }
    if (_formKey.currentState!.validate()) {
      final settings = UserSettings(
        name: _nameController.text,
        recipients: _recipients,
      );
      await _settingsService.saveSettings(settings);
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => EmergencyScreen(settings: settings),
          ),
        );
      }
    }
  }

  Future<void> _testChannel(ContactChannel channel) async {
    await _messageService.sendMessage(
      channel,
      'This is a test message from Crisis Connect.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: Text(
          'Setup Crisis Connect',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24.0),
          children: [
            _buildSectionTitle('Personal Info'),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _nameController,
              label: 'Your Name',
              icon: Icons.person,
            ),
            const SizedBox(height: 32),
            _buildLocationCard(),
            const SizedBox(height: 32),
            _buildSectionTitle('Emergency Recipients'),
            const SizedBox(height: 16),
            ..._recipients.asMap().entries.map((entry) {
              int index = entry.key;
              Recipient recipient = entry.value;
              return _buildRecipientCard(recipient, index);
            }),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _addRecipient,
              icon: const Icon(Icons.person_add),
              label: const Text('Add Recipient'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: const BorderSide(color: Colors.white24),
                foregroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 48),
            ElevatedButton(
              onPressed: _saveSettings,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 20),
                backgroundColor: const Color(0xFF00E676), // Neon Green
                foregroundColor: Colors.black,
                elevation: 10,
                shadowColor: const Color(0xFF00E676).withOpacity(0.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'SAVE AND CONTINUE',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.outfit(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF00E676),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    return TextFormField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white60),
        prefixIcon: Icon(icon, color: Colors.white60),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF00E676)),
        ),
      ),
      validator: (value) => value == null || value.isEmpty ? 'Required' : null,
    );
  }

  Widget _buildLocationCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _locationPermissionGranted
              ? const Color(0xFF00E676)
              : Colors.redAccent,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _locationPermissionGranted
                    ? Icons.location_on
                    : Icons.location_off,
                color: _locationPermissionGranted
                    ? const Color(0xFF00E676)
                    : Colors.redAccent,
              ),
              const SizedBox(width: 12),
              Text(
                'Location Permission',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _locationPermissionGranted
                ? 'Location access granted. We can locate you in an emergency.'
                : 'Location access is required to send your coordinates.',
            style: const TextStyle(color: Colors.white70),
          ),
          if (_locationPermissionGranted) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Location Check:',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      if (_isTestingLocation)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF00E676),
                          ),
                        )
                      else
                        TextButton(
                          onPressed: _testLocation,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(50, 30),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            foregroundColor: const Color(0xFF00E676),
                          ),
                          child: const Text('RETRY'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _locationTestResult ?? 'Waiting for verification...',
                    style: TextStyle(
                      color: _locationTestResult?.startsWith('⚠') == true
                          ? Colors.redAccent
                          : Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (!_locationPermissionGranted) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _requestPermission,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  foregroundColor: Colors.white,
                ),
                child: const Text('GRANT PERMISSION'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRecipientCard(Recipient recipient, int index) {
    return Card(
      color: Colors.white.withOpacity(0.05),
      margin: const EdgeInsets.only(bottom: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: recipient.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Recipient Name (e.g. Mom)',
                      hintStyle: TextStyle(color: Colors.white30),
                      border: InputBorder.none,
                    ),
                    onChanged: (value) => recipient.name = value,
                    validator: (value) => value!.isEmpty ? 'Required' : null,
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                  ),
                  onPressed: () => _removeRecipient(index),
                ),
              ],
            ),
            const Divider(color: Colors.white10),
            const SizedBox(height: 8),
            ...recipient.channels.asMap().entries.map((entry) {
              int cIndex = entry.key;
              ContactChannel channel = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButton<ContactType>(
                        value: channel.type,
                        dropdownColor: const Color(0xFF2C2C2C),
                        underline: const SizedBox(),
                        icon: const Icon(
                          Icons.arrow_drop_down,
                          color: Colors.white70,
                        ),
                        style: const TextStyle(color: Colors.white),
                        onChanged: (ContactType? newValue) {
                          setState(() {
                            channel.type = newValue!;
                          });
                        },
                        items: ContactType.values.map((ContactType type) {
                          return DropdownMenuItem<ContactType>(
                            value: type,
                            child: Text(type.name.toUpperCase()),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        initialValue: channel.value,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Phone / Email',
                          hintStyle: const TextStyle(color: Colors.white30),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 12,
                          ),
                          filled: true,
                          fillColor: Colors.white.withOpacity(0.05),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onChanged: (value) => channel.value = value,
                        validator: (value) =>
                            value!.isEmpty ? 'Required' : null,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.send,
                        color: Color(0xFF00E676),
                        size: 20,
                      ),
                      onPressed: () => _testChannel(channel),
                      tooltip: 'Test Channel',
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: Colors.white30,
                        size: 20,
                      ),
                      onPressed: () => _removeChannel(recipient, cIndex),
                    ),
                  ],
                ),
              );
            }),
            TextButton.icon(
              onPressed: () => _addChannel(recipient),
              icon: const Icon(Icons.add_circle_outline, size: 18),
              label: const Text('Add Channel'),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF00E676),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
