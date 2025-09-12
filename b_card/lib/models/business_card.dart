class BusinessCard {
  final int id;
  final String fullName;
  final String jobTitle;
  final String company;
  final String email;
  final String phone;
  final String website;
  final String address;
  final String bio;

  BusinessCard({
    required this.id,
    required this.fullName,
    required this.jobTitle,
    required this.company,
    required this.email,
    required this.phone,
    required this.website,
    required this.address,
    required this.bio,
  });

  factory BusinessCard.fromJson(Map<String, dynamic> json) {
    return BusinessCard(
      id: json['id'],
      fullName: json['full_name'],
      jobTitle: json['job_title'],
      company: json['company'],
      email: json['email'],
      phone: json['phone'],
      website: json['website'],
      address: json['address'],
      bio: json['bio'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'full_name': fullName,
      'job_title': jobTitle,
      'company': company,
      'email': email,
      'phone': phone,
      'website': website,
      'address': address,
      'bio': bio,
    };
  }
}

class VCardParser {
  static BusinessCard parseVCard(String vCardData) {
    final lines = vCardData.split('\n');
    
    String fullName = '';
    String company = '';
    String jobTitle = '';
    String phone = '';
    String email = '';
    String website = '';
    String address = '';
    String bio = '';
    
    for (String line in lines) {
      line = line.trim();
      if (line.isEmpty) continue;
      
      if (line.startsWith('FN:')) {
        fullName = line.substring(3).trim();
      } else if (line.startsWith('ORG:')) {
        company = line.substring(4).trim();
      } else if (line.startsWith('TITLE:')) {
        jobTitle = line.substring(6).trim();
      } else if (line.startsWith('TEL')) {
        // Handle various phone formats: TEL:, TEL;TYPE=WORK:, etc.
        int colonIndex = line.indexOf(':');
        if (colonIndex != -1) {
          phone = line.substring(colonIndex + 1).trim();
        }
      } else if (line.startsWith('EMAIL')) {
        // Handle various email formats: EMAIL:, EMAIL;TYPE=WORK:, etc.
        int colonIndex = line.indexOf(':');
        if (colonIndex != -1) {
          email = line.substring(colonIndex + 1).trim();
        }
      } else if (line.startsWith('URL:')) {
        website = line.substring(4).trim();
      } else if (line.startsWith('ADR')) {
        // Handle address format: ADR;TYPE=WORK:;;street;;;;
        int colonIndex = line.indexOf(':');
        if (colonIndex != -1) {
          String addrData = line.substring(colonIndex + 1);
          // Split by semicolons and take the street address (usually 3rd field)
          List<String> addrParts = addrData.split(';');
          if (addrParts.length > 2 && addrParts[2].isNotEmpty) {
            address = addrParts[2].trim();
          } else {
            // Fallback: join all non-empty parts
            address = addrParts.where((part) => part.isNotEmpty).join(', ');
          }
        }
      } else if (line.startsWith('NOTE:')) {
        bio = line.substring(5).trim();
        // Unescape common vCard escaped characters
        bio = bio.replaceAll('\\n', '\n').replaceAll('\\,', ',').replaceAll('\\;', ';');
      }
    }
    
    return BusinessCard(
      id: DateTime.now().millisecondsSinceEpoch, // Generate a temporary ID
      fullName: fullName,
      company: company,
      jobTitle: jobTitle,
      phone: phone,
      email: email,
      website: website,
      address: address,
      bio: bio,
    );
  }
  
  // Helper method to detect if scanned data is a vCard
  static bool isVCard(String data) {
    return data.trim().toUpperCase().startsWith('BEGIN:VCARD') && 
           data.trim().toUpperCase().contains('END:VCARD');
  }
}
