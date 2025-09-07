import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/business_card.dart';
import 'dart:io';
import 'package:http_parser/http_parser.dart';
import 'package:flutter/foundation.dart';

class QRCodeResponse {
  final String qrCode; // Base64 encoded image
  final String vCardData;
  final BusinessCard card;

  QRCodeResponse({
    required this.qrCode,
    required this.vCardData,
    required this.card,
  });

  factory QRCodeResponse.fromJson(Map<String, dynamic> json) {
    return QRCodeResponse(
      qrCode: json['qr_code'],
      vCardData: json['vcard_data'],
      card: BusinessCard.fromJson(json['card']),
    );
  }
}

class ShareDataResponse {
  final BusinessCard card;
  final String shareText;
  final String vCardData;
  final String qrCodeUrl;
  final String qrDownloadUrl;
  final String vCardDownloadUrl;

  ShareDataResponse({
    required this.card,
    required this.shareText,
    required this.vCardData,
    required this.qrCodeUrl,
    required this.qrDownloadUrl,
    required this.vCardDownloadUrl,
  });

  factory ShareDataResponse.fromJson(Map<String, dynamic> json) {
    return ShareDataResponse(
      card: BusinessCard.fromJson(json['card']),
      shareText: json['share_text'],
      vCardData: json['vcard_data'],
      qrCodeUrl: json['qr_code_url'],
      qrDownloadUrl: json['qr_download_url'],
      vCardDownloadUrl: json['vcard_download_url'],
    );
  }
}

class ApiService {
  // Dynamic base URL based on platform
  static String get _baseUrl {
    if (kIsWeb) {
      // For web/chrome - use localhost
      return 'http://127.0.0.1:8000/cards/';
    } else if (Platform.isAndroid) {
      // For Android emulator - use special IP that maps to host's localhost
      return 'http://10.0.2.2:8000/cards/';
    } else if (Platform.isIOS) {
      // For iOS simulator - use localhost
      return 'http://127.0.0.1:8000/cards/';
    } else {
      // Default fallback
      return 'http://127.0.0.1:8000/cards/';
    }
  }
  
  static const Duration _timeout = Duration(seconds: 10);

  Future<List<BusinessCard>> fetchBusinessCards() async {
    try {
      print('Fetching from: $_baseUrl'); // Debug log
      
      final response = await http.get(Uri.parse(_baseUrl))
          .timeout(_timeout);
      
      if (response.statusCode == 200) {
        List<dynamic> jsonList = json.decode(response.body);
        return jsonList.map((json) => BusinessCard.fromJson(json)).toList();
      } else {
        throw _handleError(response);
      }
    } catch (e) {
      print('API Error: $e'); // Debug log
      throw Exception('Network error: ${e.toString()}');
    }
  }

  Future<BusinessCard> createBusinessCard(BusinessCard card) async {
    try {
      print('Creating card at: $_baseUrl'); // Debug log
      
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(card.toJson()),
      ).timeout(_timeout);

      if (response.statusCode == 201) {
        return BusinessCard.fromJson(json.decode(response.body));
      } else {
        throw _handleError(response);
      }
    } catch (e) {
      print('API Error: $e'); // Debug log
      throw Exception('Network error: ${e.toString()}');
    }
  }

  // Update business card function
  Future<BusinessCard> updateBusinessCard(BusinessCard card) async {
    try {
      final response = await http.put(
        Uri.parse('$_baseUrl${card.id}/'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(card.toJson()),
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        return BusinessCard.fromJson(json.decode(response.body));
      } else {
        throw _handleError(response);
      }
    } catch (e) {
      throw Exception('Update error: ${e.toString()}');
    }
  }

  // Partial update business card function (PATCH)
  Future<BusinessCard> partialUpdateBusinessCard(int cardId, Map<String, dynamic> updates) async {
    try {
      final response = await http.patch(
        Uri.parse('$_baseUrl$cardId/'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(updates),
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        return BusinessCard.fromJson(json.decode(response.body));
      } else {
        throw _handleError(response);
      }
    } catch (e) {
      throw Exception('Partial update error: ${e.toString()}');
    }
  }

  // Get single business card
  Future<BusinessCard> getBusinessCard(int cardId) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl$cardId/'),
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        return BusinessCard.fromJson(json.decode(response.body));
      } else {
        throw _handleError(response);
      }
    } catch (e) {
      throw Exception('Fetch card error: ${e.toString()}');
    }
  }

  Future<void> deleteBusinessCard(String cardId) async {
    try {
      final response = await http.delete(
        Uri.parse('$_baseUrl$cardId/'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(_timeout);

      if (response.statusCode == 204 || response.statusCode == 200) {
        // Successfully deleted
        return;
      } else {
        throw _handleError(response);
      }
    } catch (e) {
      throw Exception('Delete error: ${e.toString()}');
    }
  }

  // NEW: Generate QR Code
  Future<QRCodeResponse> generateQRCode(int cardId) async {
    try {
      final response = await http.get(
        Uri.parse('${_baseUrl}$cardId/qr/'),
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        return QRCodeResponse.fromJson(json.decode(response.body));
      } else {
        throw _handleError(response);
      }
    } catch (e) {
      throw Exception('QR Code generation error: ${e.toString()}');
    }
  }

  // NEW: Get share data (includes QR, vCard, and share text)
  Future<ShareDataResponse> getShareData(int cardId) async {
    try {
      final response = await http.get(
        Uri.parse('${_baseUrl}$cardId/share/'),
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        return ShareDataResponse.fromJson(json.decode(response.body));
      } else {
        throw _handleError(response);
      }
    } catch (e) {
      throw Exception('Share data error: ${e.toString()}');
    }
  }

  // NEW: Track card share
  Future<void> trackCardShare(int cardId, {
    String sharedVia = 'direct_link',
    String shareSource = '',
    String shareCampaign = '',
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${_baseUrl}$cardId/share/track/'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'shared_via': sharedVia,
          'share_source': shareSource,
          'share_campaign': shareCampaign,
        }),
      ).timeout(_timeout);

      if (response.statusCode != 200) {
        throw _handleError(response);
      }
    } catch (e) {
      // Don't throw error for tracking - just log it
      print('Share tracking error: ${e.toString()}');
    }
  }

  // NEW: Download QR Code as PNG file
  Future<Uint8List> downloadQRCode(int cardId) async {
    try {
      final response = await http.get(
        Uri.parse('${_baseUrl}$cardId/qr/download/'),
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        return response.bodyBytes;
      } else {
        throw _handleError(response);
      }
    } catch (e) {
      throw Exception('QR download error: ${e.toString()}');
    }
  }

  // NEW: Download vCard file
  Future<String> downloadVCard(int cardId) async {
    try {
      final response = await http.get(
        Uri.parse('${_baseUrl}$cardId/vcard/download/'),
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        return response.body;
      } else {
        throw _handleError(response);
      }
    } catch (e) {
      throw Exception('vCard download error: ${e.toString()}');
    }
  }

  Exception _handleError(http.Response response) {
    switch (response.statusCode) {
      case 400:
        return Exception('Bad request: ${response.body}');
      case 401:
        return Exception('Unauthorized');
      case 403:
        return Exception('Forbidden');
      case 404:
        return Exception('Not found');
      case 500:
        return Exception('Server error');
      default:
        return Exception('Request failed with status: ${response.statusCode}');
    }
  }

  Future<void> uploadPdf(File pdfFile) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${_baseUrl}upload_pdf/'), // Your Django endpoint
      );

      // Add the PDF file
      request.files.add(
        await http.MultipartFile.fromPath(
          'pdf', // Field name expected by your Django API
          pdfFile.path,
          contentType: MediaType('application', 'pdf'),
        ),
      );

      final response = await request.send();
      final responseString = await response.stream.bytesToString();

      if (response.statusCode != 201) {
        throw Exception('Failed to upload PDF: $responseString');
      }
    } catch (e) {
      throw Exception('PDF upload error: ${e.toString()}');
    }
  }
}