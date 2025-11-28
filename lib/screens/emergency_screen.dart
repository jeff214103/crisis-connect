import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/user_settings.dart';
import '../services/location_service.dart';
import '../services/message_service.dart';
import 'setup_screen.dart';

class EmergencyScreen extends StatefulWidget {
  final UserSettings settings;

  const EmergencyScreen({super.key, required this.settings});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen>
    with TickerProviderStateMixin {
  final LocationService _locationService = LocationService();
  final MessageService _messageService = MessageService();

  bool _isSending = false;
  String _statusMessage = 'Ready';
  Timer? _persistentTimer;
  bool _stopRequested = false;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    _persistentTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _startReporting(bool isSafe, {String? customMessage}) async {
    if (_isSending) return;

    setState(() {
      _isSending = true;
      _stopRequested = false;
      _statusMessage = 'Initializing...';
    });

    // Persistent loop
    while (!_stopRequested) {
      try {
        setState(() => _statusMessage = 'Getting Location...');
        Position position = await _locationService.getCurrentLocation();
        setState(() => _statusMessage = 'Resolving Address...');
        String address;
        try {
          address = await _locationService.getAddressFromCoordinates(
            position.latitude,
            position.longitude,
          );
        } catch (e) {
          address = 'Unknown Location';
        }

        final now = DateTime.now();
        String timestamp =
            '${DateFormat.yMMMMEEEEd().add_jms().format(now)} (${now.timeZoneName})';
        String messageBody;
        if (isSafe) {
          messageBody =
              'I am SAFE. Time: $timestamp. My location: $address (Lat: ${position.latitude}, Lon: ${position.longitude}). - Sent by ${widget.settings.name} via Crisis Connect';
        } else {
          messageBody =
              'HELP NEEDED! ${customMessage ?? ''} Time: $timestamp. My location: $address (Lat: ${position.latitude}, Lon: ${position.longitude}). - Sent by ${widget.settings.name} via Crisis Connect';
        }

        setState(() => _statusMessage = 'Sending Messages...');

        // Send to all recipients and their channels simultaneously
        List<Future<void>> sendFutures = [];
        for (var recipient in widget.settings.recipients) {
          for (var channel in recipient.channels) {
            sendFutures.add(_messageService.sendMessage(channel, messageBody));
          }
        }

        setState(
          () => _statusMessage =
              'Sending to ${widget.settings.recipients.length} recipients...',
        );
        await Future.wait(sendFutures);

        if (!_stopRequested) {
          setState(() => _statusMessage = 'Cycle Complete. Retrying in 30s...');
          // Wait for 30 seconds before next cycle
          await Future.delayed(const Duration(seconds: 30));
        }
      } catch (e) {
        setState(() => _statusMessage = 'Error: $e. Retrying in 10s...');
        await Future.delayed(const Duration(seconds: 10));
      }
    }

    setState(() {
      _isSending = false;
      _statusMessage = 'Stopped';
    });
  }

  void _stopReporting() {
    setState(() {
      _stopRequested = true;
      _statusMessage = 'Stopping...';
    });
  }

  void _onHelpPressed() {
    TextEditingController messageController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C2C),
        title: Text(
          'Describe Emergency',
          style: GoogleFonts.outfit(color: Colors.white),
        ),
        content: TextField(
          controller: messageController,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'e.g., Injured, Trapped, Fire...',
            hintStyle: TextStyle(color: Colors.white30),
            border: OutlineInputBorder(),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Colors.white24),
            ),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(context);
              _startReporting(false, customMessage: messageController.text);
            },
            child: const Text('SEND HELP ALERT'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: Text(
          'Crisis Connect',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      SetupScreen(initialSettings: widget.settings),
                ),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: _isSending ? _buildSendingState() : _buildIdleState(),
      ),
    );
  }

  Widget _buildSendingState() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            return Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.redAccent.withOpacity(
                  0.2 * _pulseController.value,
                ),
                border: Border.all(color: Colors.redAccent, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.redAccent.withOpacity(0.5),
                    blurRadius: 20 * _pulseController.value,
                    spreadRadius: 5 * _pulseController.value,
                  ),
                ],
              ),
              child: const Icon(
                Icons.wifi_tethering,
                size: 80,
                color: Colors.redAccent,
              ),
            );
          },
        ),
        const SizedBox(height: 40),
        Text(
          _statusMessage,
          style: GoogleFonts.outfit(fontSize: 20, color: Colors.white),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 60),
        ElevatedButton(
          onPressed: _stopReporting,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.grey[800],
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
          ),
          child: Text(
            'STOP SENDING',
            style: GoogleFonts.outfit(fontSize: 18, color: Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _buildIdleState() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildBigButton(
          label: 'I AM SAFE',
          color: const Color(0xFF00E676), // Neon Green
          icon: Icons.check_circle_outline,
          onPressed: () => _startReporting(true),
        ),
        const SizedBox(height: 40),
        _buildBigButton(
          label: 'I NEED HELP',
          color: const Color(0xFFFF1744), // Neon Red
          icon: Icons.warning_amber_rounded,
          onPressed: _onHelpPressed,
        ),
      ],
    );
  }

  Widget _buildBigButton({
    required String label,
    required Color color,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Container(
      width: 300,
      height: 160,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          elevation: 0,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 48, color: Colors.black87),
            const SizedBox(height: 12),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
