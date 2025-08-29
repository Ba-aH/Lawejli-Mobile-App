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