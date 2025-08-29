import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:nfc_manager/nfc_manager.dart';
import '../models/business_card.dart'; 
import 'package:nfc_manager/nfc_manager.dart';
import 'package:flutter_nfc_kit/flutter_nfc_kit.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:ndef/ndef.dart' as ndef;


class BusinessCardShareWidget extends StatefulWidget {
  final BusinessCard businessCard;
  
  const BusinessCardShareWidget({Key? key, required this.businessCard}) : super(key: key);

  @override
  State<BusinessCardShareWidget> createState() => _BusinessCardShareWidgetState();
}

class _BusinessCardShareWidgetState extends State<BusinessCardShareWidget> {
  bool _nfcAvailable = false;

  @override
  void initState() {
    super.initState();
    _checkNfcAvailability();
  }

  void _checkNfcAvailability() async {
    bool isAvailable = await NfcManager.instance.isAvailable();
    setState(() {
      _nfcAvailable = isAvailable;
    });
  }

  // Enhanced share function with multiple options
  void _shareBusinessCard() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Share Business Card',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 20),
              
              // Share via apps (WhatsApp, SMS, Email, etc.)
              ListTile(
                leading: const Icon(Icons.share, color: Colors.blue),
                title: const Text('Share via Apps'),
                subtitle: const Text('WhatsApp, SMS, Email, etc.'),
                onTap: () {
                  Navigator.pop(context);
                  _shareViaApps();
                },
              ),
              
              // QR Code
              ListTile(
                leading: const Icon(Icons.qr_code, color: Colors.green),
                title: const Text('Show QR Code'),
                subtitle: const Text('Let others scan your card'),
                onTap: () {
                  Navigator.pop(context);
                  _showQRCode();
                },
              ),
              
              // NFC (if available)
              if (_nfcAvailable)
                ListTile(
                  leading: const Icon(Icons.nfc, color: Colors.orange),
                  title: const Text('Share via NFC'),
                  subtitle: const Text('Tap phones together'),
                  onTap: () {
                    Navigator.pop(context);
                    _shareViaNFC();
                  },
                ),
              
              // Generate vCard file
              ListTile(
                leading: const Icon(Icons.contact_page, color: Colors.purple),
                title: const Text('Save as Contact'),
                subtitle: const Text('Download vCard file'),
                onTap: () {
                  Navigator.pop(context);
                  _shareVCard();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // Share via native apps
  void _shareViaApps() {
    final shareText = '''
${widget.businessCard.fullName}
${widget.businessCard.jobTitle} at ${widget.businessCard.company}

📧 ${widget.businessCard.email}
📱 ${widget.businessCard.phone}
🌐 ${widget.businessCard.website}
📍 ${widget.businessCard.address}

${widget.businessCard.bio}

---
Shared via Digital Business Card
    ''';
    
    Share.share(
      shareText,
      subject: '${widget.businessCard.fullName} - Business Card',
    );
  }

  // Show QR Code dialog
  void _showQRCode() {
    // Create vCard format for QR code (more compatible)
    final vCardData = _generateVCard();
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Scan QR Code'),
          content: SizedBox(
            width: 200,
            height: 200,
            child: QrImageView(
              data: vCardData,
              version: QrVersions.auto,
              size: 200.0,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                // Share QR code as image
                _shareQRCodeImage(vCardData);
              },
              child: const Text('Share QR'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  // Share via NFC
  void _shareViaNFC() async {
  if (!_nfcAvailable) {
    _showSnackBar('NFC is not available on this device', Colors.red);
    return;
  }

  final vCardData = _generateVCard();
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('NFC Sharing'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.nfc, size: 64, color: Colors.orange),
              const SizedBox(height: 16),
              const Text('Hold your phone close to another NFC-enabled device'),
              const SizedBox(height: 8),
              const Text('Tap "Stop" to cancel'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                NfcManager.instance.stopSession();
                Navigator.of(context).pop();
              },
              child: const Text('Stop'),
            ),
          ],
        );
      },
    );

    try {
      // Start NFC session
      NfcManager.instance.startSession(
        pollingOptions: {NfcPollingOption.iso14443}, // ✅ required parameter
        onDiscovered: (NfcTag tag) async {
          final ndef = Ndef.from(tag);
          if (ndef == null) return;

          final message = NdefMessage([
            NdefRecord.createText(vCardData),
          ]);

          await ndef.write(message);
          await NfcManager.instance.stopSession();
        },
      );
    } catch (e) {
      Navigator.of(context).pop();
      _showSnackBar('NFC error: $e', Colors.red);
    }
  }

  // Generate vCard format
  String _generateVCard() {
    return '''BEGIN:VCARD
VERSION:3.0
FN:${widget.businessCard.fullName}
ORG:${widget.businessCard.company}
TITLE:${widget.businessCard.jobTitle}
TEL:${widget.businessCard.phone}
EMAIL:${widget.businessCard.email}
URL:${widget.businessCard.website}
ADR:;;${widget.businessCard.address};;;;
NOTE:${widget.businessCard.bio}
END:VCARD''';
  }

  // Share vCard file
  void _shareVCard() async {
    final vCardData = _generateVCard();
    final fileName = '${widget.businessCard.fullName.replaceAll(' ', '_')}_contact.vcf';
    
    try {
      // Create temporary file and share
      await Share.shareXFiles([
        XFile.fromData(
          Uint8List.fromList(vCardData.codeUnits),
          name: fileName,
          mimeType: 'text/vcard',
        ),
      ], text: 'Contact: ${widget.businessCard.fullName}');
    } catch (e) {
      _showSnackBar('Failed to create vCard: $e', Colors.red);
    }
  }

  // Share QR code as image
  void _shareQRCodeImage(String data) async {
    try {
      // This would require additional image processing
      // For now, just share the data
      Share.share(data, subject: '${widget.businessCard.fullName} - Contact QR Code');
    } catch (e) {
      _showSnackBar('Failed to share QR code: $e', Colors.red);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: _shareBusinessCard,
      icon: const Icon(Icons.share),
      label: const Text('Share'),
    );
  }
}