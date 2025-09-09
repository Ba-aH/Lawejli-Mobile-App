import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import '../models/business_card.dart';

class ScannedCardDisplayScreen extends StatefulWidget {
  final BusinessCard businessCard;
  final String sourceQR;

  const ScannedCardDisplayScreen({
    Key? key,
    required this.businessCard,
    required this.sourceQR, required String scannedData,
  }) : super(key: key);

  @override
  State<ScannedCardDisplayScreen> createState() => _ScannedCardDisplayScreenState();
}

class _ScannedCardDisplayScreenState extends State<ScannedCardDisplayScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;

  @override
  void initState() {
    super.initState();
    
    _animationController = AnimationController(
      duration: Duration(milliseconds: 800),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    
    _slideAnimation = Tween<double>(begin: 30.0, end: 0.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _launchUrl(String url) async {
    try {
      final Uri uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (e) {
      _showSnackBar('Could not launch $url', Colors.red);
    }
  }

  Future<void> _saveToContacts() async {
    try {
      bool hasPermission = await FlutterContacts.requestPermission(readonly: false);
      
      if (!hasPermission) {
        _showSnackBar('Contacts permission denied', Colors.red);
        return;
      }

      final contact = Contact(
        name: Name(
          first: _extractFirstName(widget.businessCard.fullName),
          last: _extractLastName(widget.businessCard.fullName),
        ),
        organizations: widget.businessCard.company.isNotEmpty || 
                      widget.businessCard.jobTitle.isNotEmpty
          ? [Organization(
              company: widget.businessCard.company,
              title: widget.businessCard.jobTitle,
            )]
          : [],
        emails: widget.businessCard.email.isNotEmpty
          ? [Email(widget.businessCard.email, label: EmailLabel.work)]
          : [],
        phones: widget.businessCard.phone.isNotEmpty
          ? [Phone(widget.businessCard.phone, label: PhoneLabel.work)]
          : [],
      );
      
      await FlutterContacts.insertContact(contact);
      _showSnackBar('Contact saved successfully!', Colors.green);
    } catch (e) {
      _showSnackBar('Error saving contact: $e', Colors.red);
    }
  }

  String _extractFirstName(String fullName) {
    final parts = fullName.trim().split(' ');
    return parts.isNotEmpty ? parts.first : '';
  }

  String _extractLastName(String fullName) {
    final parts = fullName.trim().split(' ');
    return parts.length > 1 ? parts.skip(1).join(' ') : '';
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text('Scanned Business Card'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          Container(
            margin: EdgeInsets.only(right: 16),
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.qr_code, size: 16, color: Colors.green),
                SizedBox(width: 4),
                Text(
                  'SCANNED',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.green,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, _slideAnimation.value),
            child: Opacity(
              opacity: _fadeAnimation.value,
              child: SingleChildScrollView(
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    _buildBusinessCard(),
                    SizedBox(height: 30),
                    _buildContactActions(),
                    SizedBox(height: 30),
                    _buildContactDetails(),
                    SizedBox(height: 30),
                    _buildActionButtons(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBusinessCard() {
    return Container(
      width: double.infinity,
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
          // Background pattern
          Positioned.fill(
            child: CustomPaint(
              painter: CardPatternPainter(),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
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
                          widget.businessCard.fullName.isNotEmpty
                              ? widget.businessCard.fullName[0].toUpperCase()
                              : '?',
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
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.qr_code, size: 12, color: Colors.white),
                          SizedBox(width: 4),
                          Text(
                            'VIA QR',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 30),
                Text(
                  widget.businessCard.fullName,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
                if (widget.businessCard.jobTitle.isNotEmpty) ...[
                  SizedBox(height: 4),
                  Text(
                    widget.businessCard.jobTitle,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                if (widget.businessCard.company.isNotEmpty) ...[
                  SizedBox(height: 2),
                  Text(
                    widget.businessCard.company,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
                SizedBox(height: 20),
                if (widget.businessCard.email.isNotEmpty)
                  Row(
                    children: [
                      Icon(Icons.email_outlined, color: Colors.white70, size: 16),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          widget.businessCard.email,
                          style: TextStyle(color: Colors.white70, fontSize: 12),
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

  Widget _buildContactActions() {
    return Row(
      children: [
        if (widget.businessCard.phone.isNotEmpty)
          Expanded(
            child: _buildActionButton(
              icon: Icons.phone,
              label: 'Call',
              color: Colors.green,
              onTap: () => _launchUrl('tel:${widget.businessCard.phone}'),
            ),
          ),
        if (widget.businessCard.phone.isNotEmpty && widget.businessCard.email.isNotEmpty)
          SizedBox(width: 12),
        if (widget.businessCard.email.isNotEmpty)
          Expanded(
            child: _buildActionButton(
              icon: Icons.email,
              label: 'Email',
              color: Colors.blue,
              onTap: () => _launchUrl('mailto:${widget.businessCard.email}'),
            ),
          ),
        if (widget.businessCard.phone.isNotEmpty)
          SizedBox(width: 12),
        if (widget.businessCard.phone.isNotEmpty)
          Expanded(
            child: _buildActionButton(
              icon: Icons.message,
              label: 'SMS',
              color: Colors.orange,
              onTap: () => _launchUrl('sms:${widget.businessCard.phone}'),
            ),
          ),
      ],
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

  Widget _buildContactDetails() {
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
              color: Colors.blue.withOpacity(0.1),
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
                    color: Colors.blue.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.contact_page, color: Colors.blue, size: 20),
                ),
                SizedBox(width: 12),
                Text(
                  'Contact Information',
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
              children: [
                if (widget.businessCard.phone.isNotEmpty)
                  _buildDetailRow(Icons.phone_outlined, 'Phone', widget.businessCard.phone),
                if (widget.businessCard.website.isNotEmpty)
                  _buildDetailRow(Icons.language, 'Website', widget.businessCard.website),
                if (widget.businessCard.address.isNotEmpty)
                  _buildDetailRow(Icons.location_on_outlined, 'Address', widget.businessCard.address),
                if (widget.businessCard.bio.isNotEmpty) ...[
                  SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'About',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[600],
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          widget.businessCard.bio,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.5,
                            color: Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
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
          IconButton(
            icon: Icon(Icons.copy, size: 18, color: Colors.grey[500]),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              _showSnackBar('$label copied to clipboard', Colors.green);
            },
            tooltip: 'Copy $label',
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 55,
          child: ElevatedButton.icon(
            onPressed: _saveToContacts,
            icon: Icon(Icons.person_add, color: Colors.white),
            label: Text(
              'SAVE TO CONTACTS',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              elevation: 4,
            ),
          ),
        ),
        SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () {
            // Show QR data info
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: Text('QR Code Data'),
                content: SingleChildScrollView(
                  child: SelectableText(widget.sourceQR),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: widget.sourceQR));
                      Navigator.pop(context);
                      _showSnackBar('QR data copied', Colors.green);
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
          },
          icon: Icon(Icons.qr_code_outlined),
          label: Text('View QR Data'),
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }
}

// Custom painter for card background pattern
class CardPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..strokeWidth = 1;

    for (int i = 0; i < size.width; i += 30) {
      for (int j = 0; j < size.height; j += 30) {
        canvas.drawCircle(Offset(i.toDouble(), j.toDouble()), 1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}