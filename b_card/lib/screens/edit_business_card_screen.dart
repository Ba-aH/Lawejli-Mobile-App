import 'package:flutter/material.dart';
import '../models/business_card.dart';
import '../services/api_service.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';


class EditBusinessCardScreen extends StatefulWidget {
  final BusinessCard businessCard;
  final Function(BusinessCard) onUpdate;

  const EditBusinessCardScreen({
    Key? key, 
    required this.businessCard,
    required this.onUpdate,
  }) : super(key: key);

  @override
  _EditBusinessCardScreenState createState() => _EditBusinessCardScreenState();
}

class _EditBusinessCardScreenState extends State<EditBusinessCardScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _apiService = ApiService();
  
  // Form controllers
  late TextEditingController _fullNameController;
  late TextEditingController _jobTitleController;
  late TextEditingController _companyController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  late TextEditingController _bioController;
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  
  Map<String, String> _socialLinks = {};
  bool _isLoading = false;
  bool _hasChanges = false;

  final List<SocialPlatform> _availablePlatforms = [
    SocialPlatform('LinkedIn', FontAwesomeIcons.linkedin, Colors.blue[700]!),
    SocialPlatform('Instagram', FontAwesomeIcons.instagram, Colors.purple),
    SocialPlatform('X', FontAwesomeIcons.xTwitter, Colors.black),
    SocialPlatform('Facebook', FontAwesomeIcons.facebook, Colors.blue[800]!),
    SocialPlatform('YouTube', FontAwesomeIcons.youtube, Colors.red),
    SocialPlatform('TikTok', FontAwesomeIcons.tiktok, Colors.black),
    SocialPlatform('Website', FontAwesomeIcons.globe, Colors.green),
    SocialPlatform('GitHub', FontAwesomeIcons.github, Colors.grey[800]!),
  ];

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    _parseSocialLinks();
    _setupAnimations();
    _setupChangeListeners();
  }

  void _initializeControllers() {
    _fullNameController = TextEditingController(text: widget.businessCard.fullName);
    _jobTitleController = TextEditingController(text: widget.businessCard.jobTitle);
    _companyController = TextEditingController(text: widget.businessCard.company);
    _emailController = TextEditingController(text: widget.businessCard.email);
    _phoneController = TextEditingController(text: widget.businessCard.phone);
    _addressController = TextEditingController(text: widget.businessCard.address);
    _bioController = TextEditingController(text: widget.businessCard.bio);
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      duration: Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();
  }

  void _setupChangeListeners() {
    _fullNameController.addListener(_onFieldChanged);
    _jobTitleController.addListener(_onFieldChanged);
    _companyController.addListener(_onFieldChanged);
    _emailController.addListener(_onFieldChanged);
    _phoneController.addListener(_onFieldChanged);
    _addressController.addListener(_onFieldChanged);
    _bioController.addListener(_onFieldChanged);
  }

  void _onFieldChanged() {
    if (!_hasChanges) {
      setState(() {
        _hasChanges = true;
      });
    }
  }

  void _parseSocialLinks() {
    if (widget.businessCard.website.isNotEmpty) {
      final links = widget.businessCard.website.split(',');
      for (final link in links) {
        if (link.trim().isNotEmpty) {
          final platform = _detectPlatformName(link.trim());
          _socialLinks[platform] = link.trim();
        }
      }
    }
  }

  String _detectPlatformName(String url) {
    final lowerUrl = url.toLowerCase();
    if (lowerUrl.contains('linkedin')) return 'LinkedIn';
    if (lowerUrl.contains('instagram')) return 'Instagram';
    if (lowerUrl.contains('twitter')) return 'Twitter';
    if (lowerUrl.contains('facebook')) return 'Facebook';
    if (lowerUrl.contains('youtube')) return 'YouTube';
    if (lowerUrl.contains('tiktok')) return 'TikTok';
    if (lowerUrl.contains('github')) return 'GitHub';
    return 'Website';
  }

  @override
  void dispose() {
    _animationController.dispose();
    _fullNameController.dispose();
    _jobTitleController.dispose();
    _companyController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _addSocialLink(SocialPlatform platform) {
    showDialog(
      context: context,
      builder: (context) => _SocialLinkDialog(
        platform: platform,
        onAdd: (link) {
          setState(() {
            _socialLinks[platform.name] = link;
            _hasChanges = true;
          });
        },
        existingLink: _socialLinks[platform.name],
      ),
    );
  }

  void _removeSocialLink(String platform) {
    setState(() {
      _socialLinks.remove(platform);
      _hasChanges = true;
    });
  }

  String _formatSocialLinksForWebsite() {
    if (_socialLinks.isEmpty) return '';
    return _socialLinks.values.join(',');
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final updatedCard = BusinessCard(
        id: widget.businessCard.id,
        fullName: _fullNameController.text.trim(),
        jobTitle: _jobTitleController.text.trim(),
        company: _companyController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        bio: _bioController.text.trim(),
        website: _formatSocialLinksForWebsite(),
      );

      final savedCard = await _apiService.updateBusinessCard(updatedCard);
      
      await widget.onUpdate(savedCard);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 12),
              Text('Business card updated successfully!'),
            ],
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      
      setState(() {
        _hasChanges = false;
      });
      
      Navigator.pop(context, savedCard);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.error, color: Colors.white),
              SizedBox(width: 12),
              Expanded(child: Text('Failed to update card: $e')),
            ],
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<bool> _onWillPop() async {
    if (!_hasChanges) return true;

    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.orange),
            SizedBox(width: 12),
            Text('Unsaved Changes'),
          ],
        ),
        content: Text('You have unsaved changes. Do you want to discard them?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text('Discard'),
          ),
        ],
      ),
    ) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          title: Text(
            'Edit Business Card',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          elevation: 0,
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Container(
              height: 1,
              color: Colors.grey[200],
            ),
          ),
          actions: [
            if (_hasChanges)
              Container(
                margin: EdgeInsets.only(right: 8, top: 8, bottom: 8),
                child: TextButton.icon(
                  onPressed: _isLoading ? null : _saveChanges,
                  icon: _isLoading 
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(Icons.save, size: 18),
                  label: Text(_isLoading ? 'Saving...' : 'Save'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.blue[600],
                    backgroundColor: Colors.blue[50],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: FadeTransition(
          opacity: _fadeAnimation,
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                // Changes indicator
                if (_hasChanges)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    color: Colors.orange[50],
                    child: Row(
                      children: [
                        Icon(Icons.edit, color: Colors.orange[700], size: 16),
                        SizedBox(width: 8),
                        Text(
                          'You have unsaved changes',
                          style: TextStyle(
                            color: Colors.orange[700],
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Spacer(),
                        TextButton(
                          onPressed: _saveChanges,
                          child: Text('Save Now'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.orange[700],
                            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          ),
                        ),
                      ],
                    ),
                  ),
                
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header Section
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.green[600]!, Colors.teal[400]!],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.green.withOpacity(0.3),
                                blurRadius: 20,
                                offset: Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.edit,
                                size: 48,
                                color: Colors.white,
                              ),
                              SizedBox(height: 12),
                              Text(
                                'Edit Your Professional Card',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Update your information to keep your card current',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                        
                        SizedBox(height: 30),
                        
                        // Personal Information Section
                        _buildSectionTitle('Personal Information', Icons.person),
                        SizedBox(height: 16),
                        _buildTextField(
                          controller: _fullNameController,
                          label: 'Full Name',
                          icon: Icons.person,
                          validator: (value) =>
                              value?.isEmpty == true ? 'Full name is required' : null,
                        ),
                        SizedBox(height: 16),
                        _buildTextField(
                          controller: _jobTitleController,
                          label: 'Job Title',
                          icon: Icons.work,
                          validator: (value) =>
                              value?.isEmpty == true ? 'Job title is required' : null,
                        ),
                        SizedBox(height: 16),
                        _buildTextField(
                          controller: _companyController,
                          label: 'Company',
                          icon: Icons.business,
                          validator: (value) =>
                              value?.isEmpty == true ? 'Company is required' : null,
                        ),
                        
                        SizedBox(height: 30),
                        
                        // Contact Information Section
                        _buildSectionTitle('Contact Information', Icons.contact_phone),
                        SizedBox(height: 16),
                        _buildTextField(
                          controller: _emailController,
                          label: 'Email Address',
                          icon: Icons.email,
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if (value?.isEmpty == true) return 'Email is required';
                            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                                .hasMatch(value!)) {
                              return 'Enter a valid email address';
                            }
                            return null;
                          },
                        ),
                        SizedBox(height: 16),
                        _buildTextField(
                          controller: _phoneController,
                          label: 'Phone Number',
                          icon: Icons.phone,
                          keyboardType: TextInputType.phone,
                          validator: (value) =>
                              value?.isEmpty == true ? 'Phone number is required' : null,
                        ),
                        SizedBox(height: 16),
                        _buildTextField(
                          controller: _addressController,
                          label: 'Address',
                          icon: Icons.location_on,
                          maxLines: 2,
                          validator: (value) =>
                              value?.isEmpty == true ? 'Address is required' : null,
                        ),
                        
                        SizedBox(height: 30),
                        
                        // Bio Section
                        _buildSectionTitle('About', Icons.description),
                        SizedBox(height: 16),
                        _buildTextField(
                          controller: _bioController,
                          label: 'Bio / Description',
                          icon: Icons.description,
                          maxLines: 4,
                          validator: (value) =>
                              value?.isEmpty == true ? 'Bio is required' : null,
                        ),
                        
                        SizedBox(height: 30),
                        
                        // Social Links Section
                        _buildSectionTitle('Social Links & Website', Icons.share),
                        SizedBox(height: 8),
                        Text(
                          'Update your social media profiles and website links',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                        SizedBox(height: 16),
                        _buildSocialLinksSection(),
                        
                        SizedBox(height: 100), // Space for floating button
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        floatingActionButton: Container(
          width: double.infinity,
          margin: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: FloatingActionButton.extended(
            onPressed: _isLoading ? null : _saveChanges,
            backgroundColor: _isLoading 
              ? Colors.grey 
              : _hasChanges 
                ? Colors.green[600] 
                : Colors.blue[600],
            icon: _isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Icon(
                    _hasChanges ? Icons.save : Icons.check_circle,
                    color: Colors.white,
                  ),
            label: Text(
              _isLoading
                ? 'Updating Card...'
                : _hasChanges
                  ? 'Update Business Card'
                  : 'Card Up to Date',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.green[50],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.green[600], size: 20),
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
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: Colors.green[600]),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }

  Widget _buildSocialLinksSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Added social links
          if (_socialLinks.isNotEmpty) ...[
            Padding(
              padding: EdgeInsets.only(top: 16, left: 16, right: 16),
              child: Row(
                children: [
                  Icon(Icons.link, color: Colors.green[600], size: 18),
                  SizedBox(width: 8),
                  Text(
                    'Current Links (${_socialLinks.length})',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: _socialLinks.length,
              itemBuilder: (context, index) {
                final entry = _socialLinks.entries.elementAt(index);
                final platform = _availablePlatforms
                    .firstWhere((p) => p.name == entry.key, orElse: () => 
                    SocialPlatform('Website', Icons.language, Colors.green));
                
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: platform.color.withOpacity(0.1),
                    child: Icon(platform.icon, color: platform.color, size: 18),
                  ),
                  title: Text(
                    entry.key,
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    entry.value,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(Icons.edit_outlined, color: Colors.green[600], size: 20),
                        onPressed: () => _addSocialLink(platform),
                        tooltip: 'Edit Link',
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline, color: Colors.red, size: 20),
                        onPressed: () => _removeSocialLink(entry.key),
                        tooltip: 'Delete Link',
                      ),
                    ],
                  ),
                );
              },
            ),
            Divider(height: 1),
          ],
          
          // Add social link button
          Padding(
            padding: EdgeInsets.all(16),
            child: InkWell(
              onTap: () => _showAddSocialDialog(),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.green[200]!),
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.green[50],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add, color: Colors.green[600]),
                    SizedBox(width: 8),
                    Text(
                      _socialLinks.isEmpty ? 'Add Social Link or Website' : 'Add Another Link',
                      style: TextStyle(
                        color: Colors.green[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddSocialDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Add Social Link'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Choose a platform to add:'),
            SizedBox(height: 16),
            SizedBox(
              height: 300,
              width: 300,
              child: GridView.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: _availablePlatforms.length,
                itemBuilder: (context, index) {
                  final platform = _availablePlatforms[index];
                  final isAdded = _socialLinks.containsKey(platform.name);
                  
                  return InkWell(
                    onTap: () {
                      Navigator.pop(context);
                      _addSocialLink(platform);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: isAdded 
                            ? Colors.grey[100] 
                            : platform.color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isAdded 
                              ? Colors.grey[300]! 
                              : platform.color.withOpacity(0.3),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            platform.icon,
                            color: isAdded ? Colors.grey[600] : platform.color,
                            size: 32,
                          ),
                          SizedBox(height: 8),
                          Text(
                            platform.name,
                            style: TextStyle(
                              color: isAdded ? Colors.grey[600] : Colors.black87,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          if (isAdded) ...[
                            SizedBox(height: 4),
                            Text(
                              'Added',
                              style: TextStyle(
                                color: Colors.grey[500],
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
        ],
      ),
    );
  }
}

class SocialPlatform {
  final String name;
  final IconData icon;
  final Color color;

  SocialPlatform(this.name, this.icon, this.color);
}

class _SocialLinkDialog extends StatefulWidget {
  final SocialPlatform platform;
  final Function(String) onAdd;
  final String? existingLink;

  const _SocialLinkDialog({
    required this.platform,
    required this.onAdd,
    this.existingLink,
  });

  @override
  __SocialLinkDialogState createState() => __SocialLinkDialogState();
}

class __SocialLinkDialogState extends State<_SocialLinkDialog> {
  late TextEditingController _controller;
  final _linkFormKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.existingLink ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _getPlaceholder() {
    switch (widget.platform.name) {
      case 'LinkedIn':
        return 'https://linkedin.com/in/username';
      case 'Instagram':
        return 'https://instagram.com/username';
      case 'Twitter':
        return 'https://twitter.com/username';
      case 'Facebook':
        return 'https://facebook.com/username';
      case 'YouTube':
        return 'https://youtube.com/channel/...';
      case 'TikTok':
        return 'https://tiktok.com/@username';
      case 'Website':
        return 'https://your-website.com';
      case 'GitHub':
        return 'https://github.com/username';
      default:
        return 'Enter your profile URL';
    }
  }

  String? _validateUrl(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter a URL';
    }
    
    String url = value.trim();
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      return 'URL must start with http:// or https://';
    }
    
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          CircleAvatar(
            backgroundColor: widget.platform.color.withOpacity(0.1),
            child: Icon(widget.platform.icon, color: widget.platform.color),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              widget.existingLink != null 
                  ? 'Edit ${widget.platform.name} Link' 
                  : 'Add ${widget.platform.name} Link',
            ),
          ),
        ],
      ),
      content: Form(
        key: _linkFormKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _controller,
              validator: _validateUrl,
              decoration: InputDecoration(
                labelText: '${widget.platform.name} URL',
                hintText: _getPlaceholder(),
                prefixIcon: Icon(Icons.link),
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.url,
              autofocus: true,
            ),
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green[100]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.green[600], size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Enter the full URL to your ${widget.platform.name} profile',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.green[700],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_linkFormKey.currentState!.validate()) {
              widget.onAdd(_controller.text.trim());
              Navigator.pop(context);
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green[600],
            foregroundColor: Colors.white,
          ),
          child: Text(widget.existingLink != null ? 'Update' : 'Add Link'),
        ),
      ],
    );
  }
}