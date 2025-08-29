import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/business_card.dart';
import 'dart:io';
import 'package:http_parser/http_parser.dart';
import 'package:flutter/foundation.dart';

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