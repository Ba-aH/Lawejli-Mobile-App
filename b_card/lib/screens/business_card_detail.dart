import 'package:b_card/screens/inspect_card_demo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/business_card.dart';
import 'package:url_launcher/url_launcher.dart';
import 'edit_business_card_screen.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../screens/qr_scanner_screen.dart';
import 'scanned_card_display_screen.dart';
import 'dart:typed_data';

class BusinessCardDetailScreen extends StatefulWidget {
  final BusinessCard businessCard;
  final Function(BusinessCard)? onCardUpdated;

  const BusinessCardDetailScreen({
    Key? key, 
    required this.businessCard,
    this.onCardUpdated,
  }) : super(key: key);

  @override
  _BusinessCardDetailScreenState createState() => _BusinessCardDetailScreenState();
}

class _BusinessCardDetailScreenState extends State<BusinessCardDetailScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late AnimationController _cardFlipController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;
  late Animation<double> _cardFlipAnimation;
  
  bool _isCardFlipped = false;
  List<String> _socialLinks = [];
  String? scannedData;

  @override
  void initState() {
    super.initState();
    
    _parseSocialLinks();
    
    _animationController = AnimationController(
      duration: Duration(milliseconds: 800),
      vsync: this,
    );
    
    _cardFlipController = AnimationController(
      duration: Duration(milliseconds: 600),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    
    _slideAnimation = Tween<double>(begin: 30.0, end: 0.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    
    _cardFlipAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _cardFlipController, curve: Curves.easeInOut),
    );
    
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _cardFlipController.dispose();
    super.dispose();
  }

  void _parseSocialLinks() {
    if (widget.businessCard.website.isNotEmpty) {
      _socialLinks = widget.businessCard.website.split(',')
          .where((link) => link.trim().isNotEmpty)
          .map((link) => link.trim())
          .toList();
    }
  }

  void _flipCard() {
    if (_isCardFlipped) {
      _cardFlipController.reverse();
    } else {
      _cardFlipController.forward();
    }
    setState(() {
      _isCardFlipped = !_isCardFlipped;
    });
  }

  Future<void> _launchUrl(String url) async {
    try {
      print('Attempting to launch URL: $url');
      
      final Uri uri;
      
      if (url.startsWith('mailto:')) {
        final email = url.replaceFirst('mailto:', '');
        uri = Uri(
          scheme: 'mailto',
          path: email,
          query: _encodeQueryParameters(<String, String>{
            'subject': 'Contact from ${widget.businessCard.fullName}',
            'body': 'Hello ${widget.businessCard.fullName},\n\nI got your contact information from your business card.\n\nBest regards,',
          }),
        );
      } else if (url.startsWith('tel:')) {
        uri = Uri.parse(url);
      } else if (url.startsWith('sms:')) {
        uri = Uri.parse(url);
      } else {
        String formattedUrl = url.trim();
        
        if (!formattedUrl.startsWith('http://') && !formattedUrl.startsWith('https://')) {
          formattedUrl = formattedUrl.replaceAll(RegExp(r'^/+'), '');
          formattedUrl = 'https://$formattedUrl';
        }
        
        uri = Uri.parse(formattedUrl);
        print('Formatted URI: $uri');
      }

      bool launched = false;
      
      try {
        if (await canLaunchUrl(uri)) {
          await launchUrl(
            uri,
            mode: LaunchMode.platformDefault,
          );
          launched = true;
          print('Successfully launched with platformDefault mode');
        }
      } catch (e) {
        print('Platform default failed: $e');
      }

      if (!launched) {
        try {
          if (await canLaunchUrl(uri)) {
            await launchUrl(
              uri,
              mode: LaunchMode.externalApplication,
            );
            launched = true;
            print('Successfully launched with externalApplication mode');
          }
        } catch (e) {
          print('External application failed: $e');
        }
      }

      if (!launched && !url.startsWith('mailto:') && !url.startsWith('tel:') && !url.startsWith('sms:')) {
        try {
          await launchUrl(
            uri,
            mode: LaunchMode.externalNonBrowserApplication,
          );
          launched = true;
          print('Successfully launched with externalNonBrowserApplication mode');
        } catch (e) {
          print('External non-browser failed: $e');
        }
      }

      if (!launched) {
        if (url.startsWith('mailto:')) {
          await _handleEmailFallback(uri.path);
        } else {
          await _handleWebUrlFallback(url);
        }
      }

    } catch (e) {
      print('Error in _launchUrl: $e');
      
      if (url.startsWith('mailto:')) {
        await _handleEmailFallback(url.replaceFirst('mailto:', ''));
      } else {
        await _handleWebUrlFallback(url);
      }
    }
  }

  Future<void> _handleEmailFallback(String email) async {
    print('Handling email fallback for: $email');
    
    try {
      final Uri gmailUri = Uri.parse('googlegmail://co?to=$email');
      if (await canLaunchUrl(gmailUri)) {
        await launchUrl(gmailUri, mode: LaunchMode.externalApplication);
        return;
      }
    } catch (e) {
      print('Gmail fallback failed: $e');
    }

    try {
      final Uri emailIntent = Uri.parse('android.intent.action.SENDTO:mailto:$email');
      if (await canLaunchUrl(emailIntent)) {
        await launchUrl(emailIntent, mode: LaunchMode.externalApplication);
        return;
      }
    } catch (e) {
      print('Email intent fallback failed: $e');
    }

    _showEmailOptionsDialog(email);
  }

  Future<void> _handleWebUrlFallback(String url) async {
    print('Handling web URL fallback for: $url');
    _showWebUrlFallbackDialog(url, 'Website');
  }

  void _showWebUrlFallbackDialog(String url, String type) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.language, color: Colors.orange),
              SizedBox(width: 12),
              Text('Open $type'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Unable to open the link automatically.'),
              SizedBox(height: 16),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.link, color: Colors.orange, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: SelectableText(
                        url,
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: Colors.orange[700],
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12),
              Text(
                'You can copy the link and paste it in your browser.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Close'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: url));
                Navigator.pop(context);
                _showSnackBar('Link copied to clipboard', Colors.green);
              },
              icon: Icon(Icons.copy, size: 16),
              label: Text('Copy Link'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        );
      },
    );
  }

  void _showEmailOptionsDialog(String email) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.email_outlined, color: Colors.blue),
              SizedBox(width: 12),
              Text('Send Email'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('No email app found on your device.'),
              SizedBox(height: 16),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.email, color: Colors.blue, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: SelectableText(
                        email,
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: Colors.blue[700],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12),
              Text(
                'You can copy the email address and use it in your preferred email app.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Close'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: email));
                Navigator.pop(context);
                _showSnackBar('Email address copied to clipboard', Colors.green);
              },
              icon: Icon(Icons.copy, size: 16),
              label: Text('Copy Email'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        );
      },
    );
  }

  String? _encodeQueryParameters(Map<String, String> params) {
    return params.entries
        .map((MapEntry<String, String> e) =>
            '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    _showSnackBar('$label copied to clipboard', Colors.green);
  }

  void _showSnackBar(String message, Color backgroundColor) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _editBusinessCard() async {
    final result = await Navigator.push<BusinessCard>(
      context,
      MaterialPageRoute(
        builder: (context) => EditBusinessCardScreen(
          businessCard: widget.businessCard,
          onUpdate: (updatedCard) async {
            return updatedCard;
          },
        ),
      ),
    );

    if (result != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => BusinessCardDetailScreen(
            businessCard: result,
            onCardUpdated: widget.onCardUpdated,
          ),
        ),
      );
      
      _showSnackBar('Business card updated successfully!', Colors.green);
    }
  }

  Future<void> _deleteBusinessCard() async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Deleting business card...'),
            ],
          ),
        ),
      );

      // Call your API service to delete the card
      // await ApiService().deleteBusinessCard(widget.businessCard.id.toString());

      Navigator.pop(context);
      
      _showSnackBar('Business card deleted successfully', Colors.green);
      Navigator.pop(context);
    } catch (e) {
      Navigator.pop(context);
      
      _showSnackBar('Failed to delete business card: $e', Colors.red);
    }
  }

  void _confirmDeleteCard() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.red),
            SizedBox(width: 12),
            Text('Delete Business Card'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Are you sure you want to delete this business card?'),
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red[100]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.red[600], size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This action cannot be undone.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.red[700],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _deleteBusinessCard();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _shareBusinessCard() {
  showModalBottomSheet(
    context: context,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => Container(
      padding: EdgeInsets.symmetric(vertical: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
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
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 20),
          ListTile(
            leading: Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.purple[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.qr_code, color: Colors.purple[600]),
            ),
            title: Text(
              'QR Code (Compact)',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: Text('Show QR code in a dialog'),
            onTap: () {
              Navigator.pop(context);
              _showQRCode();
            },
          ),
          ListTile(
            leading: Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.indigo[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.fullscreen, color: Colors.indigo[600]),
            ),
            title: Text(
              'QR Code (Full Screen)',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: Text('Show QR code in full screen'),
            onTap: () {
              Navigator.pop(context);
              _showFullScreenQR();
            },
          ),
          ListTile(
            leading: Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.share, color: Colors.blue[600]),
            ),
            title: Text(
              'Share as Text',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: Text('Share via messaging or social apps'),
            onTap: () {
              Navigator.pop(context);
              _shareAsText();
            },
          ),
          ListTile(
            leading: Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.contact_page, color: Colors.green[600]),
            ),
            title: Text(
              'vCard File',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: Text('Share as a contact file'),
            onTap: () {
              Navigator.pop(context);
              _shareVCard();
            },
          ),
        ],
      ),
    ),
  );
}

  void _showQRCode() {
  final vCardData = _generateVCard();
  
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.9,
            maxHeight: MediaQuery.of(context).size.height * 0.8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.purple.withOpacity(0.1),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.qr_code, color: Colors.purple, size: 24),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'QR Code',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[800],
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close, color: Colors.grey[600]),
                      padding: EdgeInsets.zero,
                      constraints: BoxConstraints(),
                    ),
                  ],
                ),
              ),
              
              // Content
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Scan this QR code to get my contact information',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(height: 20),
                      
                      // QR Code Container with proper constraints
                      Container(
                        width: double.infinity,
                        constraints: BoxConstraints(
                          maxWidth: 250,
                          maxHeight: 250,
                        ),
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 8,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: AspectRatio(
                          aspectRatio: 1.0,
                          child: QrImageView(
                            data: vCardData,
                            version: QrVersions.auto,
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                            errorCorrectionLevel: QrErrorCorrectLevel.M,
                            padding: EdgeInsets.all(8),
                          ),
                        ),
                      ),
                      
                      SizedBox(height: 16),
                      
                      // Info container
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: Colors.blue[600],
                              size: 20,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Contains contact information for\n${widget.businessCard.fullName}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      
                      SizedBox(height: 20),
                      
                      // Action buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(context),
                              style: OutlinedButton.styleFrom(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                side: BorderSide(color: Colors.grey[400]!),
                              ),
                              child: Text(
                                'Close',
                                style: TextStyle(color: Colors.grey[700]),
                              ),
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Share.share(
                                  vCardData,
                                  subject: '${widget.businessCard.fullName} - Contact Information'
                                );
                              },
                              icon: Icon(Icons.share, size: 16),
                              label: Text('Share'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.purple,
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
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

void _showFullScreenQR() {
  final vCardData = _generateVCard();
  
  Navigator.push(
    context,
    PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black87,
      pageBuilder: (context, _, __) => Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: EdgeInsets.all(20),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close, color: Colors.white, size: 28),
                    ),
                    Expanded(
                      child: Text(
                        'Scan QR Code',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    SizedBox(width: 48), // Balance the close button
                  ],
                ),
              ),
              
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // QR Code
                      Container(
                        padding: EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 20,
                              offset: Offset(0, 10),
                            ),
                          ],
                        ),
                        child: QrImageView(
                          data: vCardData,
                          version: QrVersions.auto,
                          size: 250,
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          errorCorrectionLevel: QrErrorCorrectLevel.M,
                        ),
                      ),
                      
                      SizedBox(height: 30),
                      
                      // Info
                      Container(
                        margin: EdgeInsets.symmetric(horizontal: 40),
                        padding: EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white.withOpacity(0.2)),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.qr_code_scanner,
                              color: Colors.white,
                              size: 32,
                            ),
                            SizedBox(height: 12),
                            Text(
                              widget.businessCard.fullName,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Business Card QR Code',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 14,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              // Bottom actions
              Padding(
                padding: EdgeInsets.all(20),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Share.share(
                        vCardData,
                        subject: '${widget.businessCard.fullName} - Contact Information'
                      );
                    },
                    icon: Icon(Icons.share),
                    label: Text('Share QR Code'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}


  void _shareAsText() {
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

  void _shareVCard() async {
  final vCardData = _generateVCard();
  final fileName = '${widget.businessCard.fullName.replaceAll(' ', '_').replaceAll(RegExp(r'[^\w\s-]'), '')}_contact.vcf';
  
  try {
    // Create the vCard file
    await Share.shareXFiles([
      XFile.fromData(
        Uint8List.fromList(vCardData.codeUnits),
        name: fileName,
        mimeType: 'text/vcard',
      ),
    ], 
    text: 'Contact information for ${widget.businessCard.fullName}',
    subject: '${widget.businessCard.fullName} - Contact Card'
    );
    
    _showSnackBar('vCard shared successfully!', Colors.green);
  } catch (e) {
    print('Error sharing vCard: $e');
    _showSnackBar('Failed to create vCard: $e', Colors.red);
    
    // Fallback: share as text
    Share.share(
      vCardData,
      subject: '${widget.businessCard.fullName} - Contact Information',
    );
  }
}
void _debugQRData() {
  final vCardData = _generateVCard();
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('QR Code Data Preview'),
      content: Container(
        width: double.maxFinite,
        height: 300,
        child: SingleChildScrollView(
          child: SelectableText(
            vCardData,
            style: TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: vCardData));
            _showSnackBar('vCard data copied to clipboard', Colors.green);
          },
          child: Text('Copy'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Close'),
        ),
      ],
    ),
  );
}
  String _generateVCard() {
  // Clean and format the data to ensure proper vCard format
  final fullName = widget.businessCard.fullName.trim();
  final company = widget.businessCard.company.trim();
  final jobTitle = widget.businessCard.jobTitle.trim();
  final phone = widget.businessCard.phone.trim();
  final email = widget.businessCard.email.trim();
  final website = widget.businessCard.website.trim();
  final address = widget.businessCard.address.trim();
  final bio = widget.businessCard.bio.trim();
  
  // Split name into first and last name for better compatibility
  List<String> nameParts = fullName.split(' ');
  String firstName = nameParts.isNotEmpty ? nameParts.first : '';
  String lastName = nameParts.length > 1 ? nameParts.skip(1).join(' ') : '';
  
  // Build vCard with proper escaping
  StringBuffer vCard = StringBuffer();
  vCard.writeln('BEGIN:VCARD');
  vCard.writeln('VERSION:3.0');
  
  // Full name
  if (fullName.isNotEmpty) {
    vCard.writeln('FN:$fullName');
  }
  
  // Structured name (Last;First)
  if (firstName.isNotEmpty || lastName.isNotEmpty) {
    vCard.writeln('N:$lastName;$firstName;;;');
  }
  
  // Organization and title
  if (company.isNotEmpty) {
    vCard.writeln('ORG:$company');
  }
  
  if (jobTitle.isNotEmpty) {
    vCard.writeln('TITLE:$jobTitle');
  }
  
  // Phone number
  if (phone.isNotEmpty) {
    vCard.writeln('TEL;TYPE=WORK,VOICE:$phone');
  }
  
  // Email
  if (email.isNotEmpty) {
    vCard.writeln('EMAIL;TYPE=WORK:$email');
  }
  
  // Website
  if (website.isNotEmpty) {
    // Ensure website has proper protocol
    String formattedWebsite = website;
    if (!website.startsWith('http://') && !website.startsWith('https://')) {
      formattedWebsite = 'https://$website';
    }
    vCard.writeln('URL:$formattedWebsite');
  }
  
  // Address
  if (address.isNotEmpty) {
    vCard.writeln('ADR;TYPE=WORK:;;$address;;;;');
  }
  
  // Note/Bio
  if (bio.isNotEmpty) {
    // Escape special characters in bio
    String escapedBio = bio.replaceAll('\n', '\\n').replaceAll(',', '\\,').replaceAll(';', '\\;');
    vCard.writeln('NOTE:$escapedBio');
  }
  
  vCard.writeln('END:VCARD');
  
  return vCard.toString();
}

  void _showMoreOptions() {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            SizedBox(height: 20),
            ListTile(
              leading: Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.edit, color: Colors.blue[600]),
              ),
              title: Text(
                'Edit Card',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              subtitle: Text('Update your business card information'),
              onTap: () {
                Navigator.pop(context);
                _editBusinessCard();
              },
            ),
            ListTile(
              leading: Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.qr_code_scanner, color: Colors.orange[600]),
              ),
              title: Text(
                'Scan QR Code',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              subtitle: Text('Scan another business card'),
              onTap: () {
                Navigator.pop(context);
                _startScan();
              },
            ),
            Divider(height: 40),
            ListTile(
              leading: Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.delete_outline, color: Colors.red[600]),
              ),
              title: Text(
                'Delete Card',
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: Colors.red[600],
                ),
              ),
              subtitle: Text('Permanently remove this card'),
              onTap: () {
                Navigator.pop(context);
                _confirmDeleteCard();
              },
            ),
          ],
        ),
      ),
    );
  }

 Future<void> _startScan() async {
  final result = await Navigator.push(
    context,
    MaterialPageRoute(builder: (context) => const QRScannerScreen()),
  );

  if (result != null && mounted) {
    if (result is BusinessCard) {
      // Parsed vCard - show the business card
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ScannedCardDisplayScreen(
            businessCard: result,
            sourceQR: 'vCard Data',
            scannedData: 'Parsed from QR code',
          ),
        ),
      );
    } else if (result is String) {
      // Raw QR data - try to parse or show as is
      setState(() {
        scannedData = result;
      });

      if (VCardParser.isVCard(result)) {
        try {
          final businessCard = VCardParser.parseVCard(result);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ScannedCardDisplayScreen(
                businessCard: businessCard,
                sourceQR: result,
                scannedData: result,
              ),
            ),
          );
        } catch (e) {
          _showSnackBar('Error parsing business card: $e', Colors.red);
        }
      } else {
        _showSnackBar('QR code does not contain valid business card data', Colors.orange);
      }
    }
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(),
          SliverToBoxAdapter(
            child: AnimatedBuilder(
              animation: _animationController,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, _slideAnimation.value),
                  child: Opacity(
                    opacity: _fadeAnimation.value,
                    child: Column(
                      children: [
                        _buildBusinessCard(),
                        _buildContactActions(),
                        _buildDetailsSections(),
                        _buildSocialLinksSection(),
                        _buildActionButtons(),
                        SizedBox(height: 30),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 120,
      floating: false,
      pinned: true,
      backgroundColor: Colors.white,
      foregroundColor: Colors.black87,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          'Business Card',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.blue.withOpacity(0.1),
                Colors.purple.withOpacity(0.1),
              ],
            ),
          ),
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.share),
          onPressed: () => _shareBusinessCard(),
        ),
        IconButton(
          icon: Icon(Icons.more_vert),
          onPressed: () => _showMoreOptions(),
        ),
      ],
    );
  }

  Widget _buildBusinessCard() {
    return Container(
      margin: EdgeInsets.all(20),
      height: 220,
      child: GestureDetector(
        onTap: _flipCard,
        child: AnimatedBuilder(
          animation: _cardFlipAnimation,
          builder: (context, child) {
            final isShowingFront = _cardFlipAnimation.value < 0.5;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.001)
                ..rotateY(_cardFlipAnimation.value * 3.14159),
              child: isShowingFront ? _buildCardFront() : _buildCardBack(),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCardFront() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.deepPurple[400]!,
            Colors.blue[600]!,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: CardPatternPainter(),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.white.withOpacity(0.2),
                      child: CircleAvatar(
                        radius: 28,
                        backgroundColor: Colors.white,
                        child: Text(
                          widget.businessCard.fullName[0].toUpperCase(),
                          style: TextStyle(
                            color: Colors.deepPurple[600],
                            fontWeight: FontWeight.bold,
                            fontSize: 24,
                          ),
                        ),
                      ),
                    ),
                    Spacer(),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.touch_app,
                            color: Colors.white,
                            size: 16,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Tap to flip',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.businessCard.fullName,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      widget.businessCard.jobTitle,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      widget.businessCard.company,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardBack() {
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()..rotateY(3.14159),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              Colors.blue[600]!,
              Colors.deepPurple[400]!,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 20,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Contact Info',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.contact_page,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),
              _buildBackCardInfo(Icons.email, widget.businessCard.email),
              SizedBox(height: 12),
              _buildBackCardInfo(Icons.phone, widget.businessCard.phone),
              SizedBox(height: 12),
              _buildBackCardInfo(Icons.language, widget.businessCard.website),
              SizedBox(height: 12),
              _buildBackCardInfo(Icons.location_on, widget.businessCard.address),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBackCardInfo(IconData icon, String text) {
    if (text.isEmpty) return SizedBox.shrink();
    
    return Row(
      children: [
        Icon(
          icon,
          color: Colors.white.withOpacity(0.8),
          size: 16,
        ),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 13,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildContactActions() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: _buildActionButton(
              icon: Icons.phone,
              label: 'Call',
              color: Colors.green,
              onTap: () => _launchUrl('tel:${widget.businessCard.phone}'),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: _buildActionButton(
              icon: Icons.email,
              label: 'Email',
              color: Colors.blue,
              onTap: () => _launchUrl('mailto:${widget.businessCard.email}'),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: _buildActionButton(
              icon: Icons.message,
              label: 'SMS',
              color: Colors.orange,
              onTap: () => _launchUrl('sms:${widget.businessCard.phone}'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

 Widget _buildDetailsSections() {
    return Container(
      margin: EdgeInsets.all(20),
      child: Column(
        children: [
          _buildDetailCard(
            'Professional Information',
            Icons.work_outline,
            Colors.purple,
            [
              _buildDetailRow(Icons.person_outline, 'Full Name', widget.businessCard.fullName),
              _buildDetailRow(Icons.work_outline, 'Job Title', widget.businessCard.jobTitle),
              _buildDetailRow(Icons.business_outlined, 'Company', widget.businessCard.company),
            ],
          ),
          SizedBox(height: 16),
          _buildDetailCard(
            'Contact Information',
            Icons.contact_phone_outlined,
            Colors.green,
            [
              _buildDetailRow(Icons.email_outlined, 'Email', widget.businessCard.email, copyable: true),
              _buildDetailRow(Icons.phone_outlined, 'Phone', widget.businessCard.phone, copyable: true),
              _buildDetailRow(Icons.location_on_outlined, 'Address', widget.businessCard.address, copyable: true),
            ],
          ),
          SizedBox(height: 16),
          _buildDetailCard(
            'About',
            Icons.info_outline,
            Colors.blue,
            [
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Text(
                  widget.businessCard.bio,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: Colors.grey[700],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailCard(
    String title,
    IconData icon,
    Color accentColor,
    List<Widget> children,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.1),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: accentColor, size: 20),
                ),
                SizedBox(width: 12),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[800],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value, {bool copyable = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.blue[600]),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[600],
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[800],
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (copyable)
            IconButton(
              icon: Icon(Icons.copy, size: 18, color: Colors.grey[500]),
              onPressed: () => _copyToClipboard(value, label),
              tooltip: 'Copy $label',
            ),
        ],
      ),
    );
  }



  Widget _buildSocialLinksSection() {
    if (_socialLinks.isEmpty) return SizedBox.shrink();

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.indigo.withOpacity(0.1),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.indigo.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.share, color: Colors.indigo, size: 20),
                ),
                SizedBox(width: 12),
                Text(
                  'Social Links & Website',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[800],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              children: _socialLinks.asMap().entries.map((entry) {
                final index = entry.key;
                final link = entry.value;
                return Column(
                  children: [
                    _buildSocialLinkTile(link),
                    if (index < _socialLinks.length - 1)
                      Divider(height: 24, color: Colors.grey[200]),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
Widget _buildSocialLinkTile(String link) {
    final platform = _detectPlatform(link);
    return InkWell(
      onTap: () => _launchUrl(link),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: platform['color'].withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: platform['color'].withOpacity(0.2)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: platform['color'].withOpacity(0.1),
              radius: 20,
              child: Icon(
                platform['icon'],
                color: platform['color'],
                size: 20,
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    platform['name'],
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                      color: Colors.grey[800],
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    link,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[600],
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(Icons.copy, color: Colors.grey[500], size: 18),
                  onPressed: () => _copyToClipboard(link, platform['name']),
                  tooltip: 'Copy Link',
                ),
                Icon(Icons.open_in_new, color: Colors.grey[400], size: 18),
              ],
            ),
          ],
        ),
      ),
    );
  }

 Map<String, dynamic> _detectPlatform(String url) {
  final lowerUrl = url.toLowerCase();
  
  if (lowerUrl.contains('linkedin')) {
    return {'name': 'LinkedIn', 'icon': FontAwesomeIcons.linkedin, 'color': Colors.blue[700]};
  } else if (lowerUrl.contains('instagram')) {
    return {'name': 'Instagram', 'icon': FontAwesomeIcons.instagram, 'color': Colors.purple};
  } else if (lowerUrl.contains('twitter') || lowerUrl.contains('x.com')) {
    return {'name': 'X', 'icon': FontAwesomeIcons.xTwitter, 'color': Colors.black};
  } else if (lowerUrl.contains('facebook')) {
    return {'name': 'Facebook', 'icon': FontAwesomeIcons.facebook, 'color': Colors.blue[800]};
  } else if (lowerUrl.contains('youtube')) {
    return {'name': 'YouTube', 'icon': FontAwesomeIcons.youtube, 'color': Colors.red};
  } else if (lowerUrl.contains('tiktok')) {
    return {'name': 'TikTok', 'icon': FontAwesomeIcons.tiktok, 'color': Colors.black};
  } else if (lowerUrl.contains('github')) {
    return {'name': 'GitHub', 'icon': FontAwesomeIcons.github, 'color': Colors.grey[800]};
  } else {
    return {'name': 'Website', 'icon': FontAwesomeIcons.globe, 'color': Colors.green};
  }
}

  Widget _buildActionButtons() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => _addToContacts(),
              icon: Icon(Icons.person_add_outlined, size: 20),
              label: Text('Add to Contacts'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue[600],
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
              ),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _shareBusinessCard(),
              icon: Icon(Icons.share_outlined, size: 20),
              label: Text('Share Card'),
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                side: BorderSide(color: Colors.blue[600]!),
                foregroundColor: Colors.blue[600],
              ),
            ),
          ),
        ],
      ),
    );
  }

 

  Future<void> _addToContacts() async {
    final permission = await Permission.contacts.request();
    if (!permission.isGranted) {
      _showSnackBar('Contacts permission denied', Colors.red);
      return;
    }

    try {
      final contact = Contact()
        ..name.first = widget.businessCard.fullName.split(' ').first
        ..name.last = widget.businessCard.fullName.split(' ').length > 1 
            ? widget.businessCard.fullName.split(' ').last 
            : ''
        ..phones = [Phone(widget.businessCard.phone)]
        ..emails = [Email(widget.businessCard.email)]
        ..organizations = [Organization(company: widget.businessCard.company, title: widget.businessCard.jobTitle)]
        ..addresses = [Address(widget.businessCard.address)]
        ..websites = widget.businessCard.website.isNotEmpty ? [Website(widget.businessCard.website)] : []
        ..notes = [Note(widget.businessCard.bio)];

      await FlutterContacts.insertContact(contact);
      _showSnackBar('Contact saved successfully!', Colors.green);
    } catch (e) {
      _showSnackBar('Failed to save contact: $e', Colors.red);
    }
  }
}
// Custom painter for card pattern
class CardPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..style = PaintingStyle.fill;

    // Draw some decorative circles
    canvas.drawCircle(
      Offset(size.width * 0.8, size.height * 0.2),
      40,
      paint,
    );
    
    canvas.drawCircle(
      Offset(size.width * 0.9, size.height * 0.7),
      25,
      paint,
    );

    // Draw some lines
    final linePaint = Paint()
      ..color = Colors.white.withOpacity(0.08)
      ..strokeWidth = 2;

    canvas.drawLine(
      Offset(size.width * 0.7, 0),
      Offset(size.width, size.height * 0.3),
      linePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}