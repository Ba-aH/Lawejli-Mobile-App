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
import 'package:flutter/services.dart';
import '../widgets/business_card_share.dart';



class BusinessCardDetailScreen extends StatefulWidget {
  final BusinessCard businessCard;
  final Function(BusinessCard)? onCardUpdated; // Add this property

  const BusinessCardDetailScreen({
    Key? key, 
    required this.businessCard,
    this.onCardUpdated, // This parameter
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

  @override
  void initState() {
    super.initState();
    
    // Parse social links from website field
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

  // Complete replacement for your _launchUrl method
Future<void> _launchUrl(String url) async {
  try {
    print('Attempting to launch URL: $url');
    
    final Uri uri;
    
    // Handle different URL types with specific Android handling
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
      // Handle web URLs with better Android compatibility
      String formattedUrl = url.trim();
      
      // Clean up common URL issues
      if (!formattedUrl.startsWith('http://') && !formattedUrl.startsWith('https://')) {
        formattedUrl = formattedUrl.replaceAll(RegExp(r'^/+'), '');
        formattedUrl = 'https://$formattedUrl';
      }
      
      uri = Uri.parse(formattedUrl);
      print('Formatted URI: $uri');
    }

    // First attempt: Try with platformNonSpecific mode (works better on some Android devices)
    bool launched = false;
    
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(
          uri,
          mode: LaunchMode.platformDefault, // Changed from externalApplication
        );
        launched = true;
        print('Successfully launched with platformDefault mode');
      }
    } catch (e) {
      print('Platform default failed: $e');
    }

    // Second attempt: Try with external application mode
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

    // Third attempt: Try with external non-browser mode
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

    // Handle specific fallbacks
    if (!launched) {
      if (url.startsWith('mailto:')) {
        await _handleEmailFallback(uri.path);
      } else {
        await _handleWebUrlFallback(url);
      }
    }

  } catch (e) {
    print('Error in _launchUrl: $e');
    
    // Specific error handling
    if (url.startsWith('mailto:')) {
      await _handleEmailFallback(url.replaceFirst('mailto:', ''));
    } else {
      await _handleWebUrlFallback(url);
    }
  }
}

// Enhanced email fallback handling
Future<void> _handleEmailFallback(String email) async {
  print('Handling email fallback for: $email');
  
  // Try Gmail app
  try {
    final Uri gmailUri = Uri.parse('googlegmail://co?to=$email');
    if (await canLaunchUrl(gmailUri)) {
      await launchUrl(gmailUri, mode: LaunchMode.externalApplication);
      return;
    }
  } catch (e) {
    print('Gmail fallback failed: $e');
  }

  // Try generic email intent
  try {
    final Uri emailIntent = Uri.parse('android.intent.action.SENDTO:mailto:$email');
    if (await canLaunchUrl(emailIntent)) {
      await launchUrl(emailIntent, mode: LaunchMode.externalApplication);
      return;
    }
  } catch (e) {
    print('Email intent fallback failed: $e');
  }

  // Show options dialog
  _showEmailOptionsDialog(email);
}



// Generic web URL fallback
Future<void> _handleWebUrlFallback(String url) async {
  print('Handling web URL fallback for: $url');
  _showWebUrlFallbackDialog(url, 'Website');
}

// Show web URL fallback dialog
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

// Show dialog with email options when no email app is found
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

// Helper method for encoding query parameters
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
    // Create a new instance of the widget with updated data
    // This will force a complete rebuild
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

  // Add delete method
  Future<void> _deleteBusinessCard() async {
    try {
      // Show loading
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

      // Close loading dialog
      Navigator.pop(context);
      
      // Show success and go back
      _showSnackBar('Business card deleted successfully', Colors.green);
      Navigator.pop(context); // Go back to previous screen
    } catch (e) {
      // Close loading dialog
      Navigator.pop(context);
      
      // Show error
      _showSnackBar('Failed to delete business card: $e', Colors.red);
    }
  }

  // Add delete confirmation method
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
                  color: Colors.purple[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.qr_code, color: Colors.purple[600]),
              ),
              title: Text(
                'Generate QR Code',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              subtitle: Text('Create a QR code for easy sharing'),
              onTap: () {
                Navigator.pop(context);
                _showQRCode();
              },
            ),
            ListTile(
              leading: Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.download, color: Colors.green[600]),
              ),
              title: Text(
                'Export as vCard',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              subtitle: Text('Download as a contact file'),
              onTap: () {
                Navigator.pop(context);
                _showSnackBar('vCard export would happen here', Colors.green);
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
                      ),
                      child: Text(
                        'PROFESSIONAL',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2,
                        ),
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
                        letterSpacing: 0.5,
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
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.email_outlined, color: Colors.white70, size: 16),
                        SizedBox(width: 6),
                        Text(
                          widget.businessCard.email,
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                    Text(
                      'Tap to flip',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 10,
                        fontStyle: FontStyle.italic,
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
              Colors.teal[400]!,
              Colors.green[600]!,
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
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Icon(Icons.phone, color: Colors.white, size: 20),
                  SizedBox(width: 12),
                  Text(
                    widget.businessCard.phone,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.location_on, color: Colors.white, size: 20),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.businessCard.address,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  widget.businessCard.bio,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 12,
                    height: 1.4,
                  ),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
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
      margin: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            height: 55,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const DemoCardState(),
                  ),
                );
              },
              icon: Icon(Icons.credit_card, color: Colors.white),
              label: Text(
                'VIEW CARD DEMO',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurpleAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                elevation: 4,
              ),
            ),
          ),
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _saveToContacts(),
                  icon: Icon(Icons.person_add_outlined),
                  label: Text('Save Contact'),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _shareBusinessCard(),
                  icon: Icon(Icons.share_outlined),
                  label: Text('Share Card'),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }


Future<void> _saveToContacts() async {
  print('🔵 Starting _saveToContacts()');
  
  try {
    // Step 1: Check permission
    print('🔵 Requesting contacts permission...');
    bool hasPermission = await FlutterContacts.requestPermission(readonly: false);
    print('🔵 Permission granted: $hasPermission');
    
    if (!hasPermission) {
      print('🔴 Permission denied');
      _showSnackBar('Contacts permission denied', Colors.red);
      return;
    }

    // Step 2: Show confirmation dialog
    print('🔵 Showing confirmation dialog...');
    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Save to Contacts'),
        content: Text('Do you want to save ${widget.businessCard.fullName} to your contacts?'),
        actions: [
          TextButton(
            onPressed: () {
              print('🔵 User cancelled');
              Navigator.pop(context, false);
            },
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              print('🔵 User confirmed save');
              Navigator.pop(context, true);
            },
            child: Text('Save'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
          ),
        ],
      ),
    );

    print('🔵 Should save: $shouldSave');
    if (shouldSave != true) {
      print('🔵 Save cancelled by user');
      return;
    }

    // Step 3: Show loading dialog
    print('🔵 Showing loading dialog...');
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Saving contact...'),
          ],
        ),
      ),
    );

    // Step 4: Create contact
    print('🔵 Creating contact object...');
    final contact = Contact(
      name: Name(
        first: _extractFirstName(widget.businessCard.fullName),
        last: _extractLastName(widget.businessCard.fullName),
      ),
      organizations: widget.businessCard.company?.isNotEmpty == true || 
                    widget.businessCard.jobTitle?.isNotEmpty == true
        ? [Organization(
            company: widget.businessCard.company ?? '',
            title: widget.businessCard.jobTitle ?? '',
          )]
        : [],
      emails: widget.businessCard.email?.isNotEmpty == true
        ? [Email(widget.businessCard.email!, label: EmailLabel.work)]
        : [],
      phones: widget.businessCard.phone?.isNotEmpty == true
        ? [Phone(widget.businessCard.phone!, label: PhoneLabel.work)]
        : [],
    );
    
    print('🔵 Contact created:');
    print('   Name: ${contact.name.first} ${contact.name.last}');
    print('   Email: ${contact.emails.isNotEmpty ? contact.emails.first.address : 'none'}');
    print('   Phone: ${contact.phones.isNotEmpty ? contact.phones.first.number : 'none'}');

    // Step 5: Save the contact
    print('🔵 Attempting to save contact...');
    final savedContact = await FlutterContacts.insertContact(contact);
    print('🔵 Contact saved successfully! ID: ${savedContact.id}');

    // Step 6: Verify the contact was saved
    print('🔵 Verifying contact was saved...');
    final allContacts = await FlutterContacts.getContacts(withProperties: true);
    final foundContact = allContacts.where((c) => 
      c.name.first == contact.name.first && 
      c.name.last == contact.name.last
    ).toList();
    print('🔵 Found ${foundContact.length} matching contacts');

    // Close loading dialog
    Navigator.pop(context);
    
    // Show success message
    _showSnackBar('Contact saved successfully! Check your Contacts app.', Colors.green);
    print('🔵 Success message shown');

  } catch (e, stackTrace) {
    print('🔴 Error in _saveToContacts(): $e');
    print('🔴 Stack trace: $stackTrace');
    
    // Close loading dialog if it's open
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
    
    _showSnackBar('Error saving contact: $e', Colors.red);
  }
}

// Also add these helper methods if you don't have them:
String _extractFirstName(String fullName) {
  final parts = fullName.trim().split(' ');
  return parts.isNotEmpty ? parts.first : '';
}

String _extractLastName(String fullName) {
  final parts = fullName.trim().split(' ');
  return parts.length > 1 ? parts.skip(1).join(' ') : '';
}

Future<void> _showOpenSettingsDialog() async {
  return showDialog<void>(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: Text('Permission Required'),
        content: Text(
          'Contacts permission has been permanently denied. Please enable it in Settings to save contacts.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await openAppSettings();
            },
            child: Text('Open Settings'),
          ),
        ],
      );
    },
  );
}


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
            
            ListTile(
              leading: const Icon(Icons.share, color: Colors.blue),
              title: const Text('Share via Apps'),
              subtitle: const Text('WhatsApp, SMS, Email, etc.'),
              onTap: () {
                Navigator.pop(context);
                _shareViaApps();
              },
            ),
            
            ListTile(
              leading: const Icon(Icons.qr_code, color: Colors.green),
              title: const Text('Show QR Code'),
              subtitle: const Text('Let others scan your card'),
              onTap: () {
                Navigator.pop(context);
                _showQRCode();
              },
            ),
            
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

void _showQRCode() {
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
              Share.share(vCardData, subject: '${widget.businessCard.fullName} - Contact QR Code');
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
}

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
