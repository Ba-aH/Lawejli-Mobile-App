import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'dart:convert';
import 'dart:typed_data';
import '../models/business_card.dart';
import '../services/api_service.dart';
import '../screens/qr_scanner_screen.dart';

class EnhancedBusinessCardShareWidget extends StatefulWidget {
  final BusinessCard businessCard;
  
  const EnhancedBusinessCardShareWidget({Key? key, required this.businessCard}) : super(key: key);

  @override
  State<EnhancedBusinessCardShareWidget> createState() => _EnhancedBusinessCardShareWidgetState();
}

class _EnhancedBusinessCardShareWidgetState extends State<EnhancedBusinessCardShareWidget> {
  String _selectedFormat = 'json'; // 'json', 'vcard', 'web_link'
  bool _isLoading = false;

  // Enhanced share function with multiple options
  void _shareBusinessCard() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(20),
          height: MediaQuery.of(context).size.height * 0.7,
          child: Column(
            children: [
              // Handle bar
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(height: 20),
              
              Text(
                'Share Business Card',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 30),
              
              // QR Code sharing options
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.qr_code, color: Colors.blue),
                        SizedBox(width: 8),
                        Text(
                          'QR Code Sharing',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.blue[800],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Generate QR codes that can be scanned to view your business card',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20),
              
              // QR Format Selection
              _buildQRFormatSelection(),
              SizedBox(height: 20),
              
              // Share options
              Expanded(
                child: ListView(
                  children: [
                    _buildShareOption(
                      icon: Icons.qr_code,
                      title: 'Show QR Code',
                      subtitle: 'Display QR code for scanning',
                      color: Colors.green,
                      onTap: () {
                        Navigator.pop(context);
                        _showQRCode();
                      },
                    ),
                    
                    _buildShareOption(
                      icon: Icons.qr_code_scanner,
                      title: 'Scan QR Code',
                      subtitle: 'Scan someone else\'s business card',
                      color: Colors.purple,
                      onTap: () {
                        Navigator.pop(context);
                        _openQRScanner();
                      },
                    ),
                    
                    _buildShareOption(
                      icon: Icons.share,
                      title: 'Share via Apps',
                      subtitle: 'WhatsApp, SMS, Email, etc.',
                      color: Colors.blue,
                      onTap: () {
                        Navigator.pop(context);
                        _shareViaApps();
                      },
                    ),
                    
                    _buildShareOption(
                      icon: Icons.contact_page,
                      title: 'Share as vCard',
                      subtitle: 'Download contact file',
                      color: Colors.orange,
                      onTap: () {
                        Navigator.pop(context);
                        _shareVCard();
                      },
                    ),
                    
                    _buildShareOption(
                      icon: Icons.download,
                      title: 'Download QR Code',
                      subtitle: 'Save QR code image',
                      color: Colors.teal,
                      onTap: () {
                        Navigator.pop(context);
                        _downloadQRCode();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQRFormatSelection() {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'QR Code Format',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.grey[700],
            ),
          ),
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildFormatOption(
                  'json',
                  'JSON',
                  'App compatible',
                  Icons.code,
                  Colors.orange,
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: _buildFormatOption(
                  'vcard',
                  'vCard',
                  'Universal',
                  Icons.contact_page,
                  Colors.green,
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: _buildFormatOption(
                  'web_link',
                  'Web Link',
                  'Browser',
                  Icons.link,
                  Colors.blue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFormatOption(String format, String title, String subtitle, IconData icon, Color color) {
    final isSelected = _selectedFormat == format;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFormat = format;
        });
      },
      child: Container(
        padding: EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? color : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? color : Colors.grey[600],
              size: 20,
            ),
            SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? color : Colors.grey[700],
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 10,
                color: isSelected ? color : Colors.grey[500],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShareOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        title: Text(
          title,
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(subtitle),
        trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        tileColor: Colors.grey[50],
      ),
    );
  }

  void _openQRScanner() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => QRScannerScreen(),
      ),
    );
  }

  // Generate QR data based on selected format
  String _generateQRData() {
    switch (_selectedFormat) {
      case 'json':
        return _generateJsonData();
      case 'vcard':
        return _generateVCard();
      case 'web_link':
        return _generateWebLink();
      default:
        return _generateJsonData();
    }
  }

  String _generateJsonData() {
    final cardData = {
      'type': 'business_card',
      'version': '1.0',
      'name': widget.businessCard.fullName,
      'title': widget.businessCard.jobTitle,
      'company': widget.businessCard.company,
      'email': widget.businessCard.email,
      'phone': widget.businessCard.phone,
      'website': widget.businessCard.website,
      'address': widget.businessCard.address,
      'bio': widget.businessCard.bio,
      'id': widget.businessCard.id.toString(),
    };
    return json.encode(cardData);
  }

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

  String _generateWebLink() {
    // This should point to your web app or a sharing endpoint
    final baseUrl = 'https://yourapp.com/card'; // Replace with your domain
    return '$baseUrl/${widget.businessCard.id}';
  }

  // Show QR Code dialog
  void _showQRCode() {
    final qrData = _generateQRData();
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Scan QR Code',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getFormatColor().withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _getFormatLabel(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: _getFormatColor(),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 20),
                
                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: QrImageView(
                    data: qrData,
                    version: QrVersions.auto,
                    size: 250.0,
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                  ),
                ),
                
                SizedBox(height: 20),
                Text(
                  'Let others scan this QR code to view your business card',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 20),
                
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: qrData));
                          _showSnackBar('QR data copied to clipboard', Colors.green);
                        },
                        icon: Icon(Icons.copy, size: 18),
                        label: Text('Copy Data'),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _shareQRCodeImage(qrData);
                        },
                        icon: Icon(Icons.share, size: 18),
                        label: Text('Share QR'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _getFormatColor(),
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                
                SizedBox(height: 12),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('Close'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _getFormatColor() {
    switch (_selectedFormat) {
      case 'json':
        return Colors.orange;
      case 'vcard':
        return Colors.green;
      case 'web_link':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  String _getFormatLabel() {
    switch (_selectedFormat) {
      case 'json':
        return 'JSON';
      case 'vcard':
        return 'vCard';
      case 'web_link':
        return 'Web Link';
      default:
        return 'Unknown';
    }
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

  // Share vCard file
  void _shareVCard() async {
    final vCardData = _generateVCard();
    final fileName = '${widget.businessCard.fullName.replaceAll(' ', '_')}_contact.vcf';
    
    try {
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

  // Download QR code as image
  Future<void> _downloadQRCode() async {
    try {
      setState(() {
        _isLoading = true;
      });

      // Use the API service to get QR code
      final apiService = ApiService();
      final qrResponse = await apiService.generateQRCode(widget.businessCard.id);
      
      // Extract base64 image data
      final base64Data = qrResponse.qrCode.split(',')[1];
      final bytes = base64.decode(base64Data);
      
      await Share.shareXFiles([
        XFile.fromData(
          bytes,
          name: '${widget.businessCard.fullName.replaceAll(' ', '_')}_qr.png',
          mimeType: 'image/png',
        ),
      ]);

      _showSnackBar('QR code shared successfully!', Colors.green);
      
    } catch (e) {
      _showSnackBar('Failed to generate QR code: $e', Colors.red);
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Share QR code as image
  void _shareQRCodeImage(String data) async {
    try {
      final qrData = _generateQRData();
      Share.share(qrData, subject: '${widget.businessCard.fullName} - QR Code');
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
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _isLoading
        ? Container(
            padding: EdgeInsets.all(12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 8),
                Text('Loading...'),
              ],
            ),
          )
        : ElevatedButton.icon(
            onPressed: _shareBusinessCard,
            icon: const Icon(Icons.qr_code),
            label: const Text('Share QR'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
  }
}