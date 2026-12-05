/// Cloudinary service for the Computer Shop app.
///
/// Handles image upload to Cloudinary cloud storage using signed uploads.
/// Credentials are loaded from --dart-define at compile time (like Firebase),
/// with optional .env file fallback for local development.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

/// Service for uploading images to Cloudinary.
class CloudinaryService {
  CloudinaryService._();

  static final CloudinaryService _instance = CloudinaryService._();

  /// Singleton instance.
  static CloudinaryService get instance => _instance;

  String? _cloudName;
  String? _apiKey;
  String? _apiSecret;
  bool _initialized = false;
  String? _initError;

  /// Initializes the service with credentials.
  ///
  /// Priority:
  /// 1. --dart-define compile-time constants (CLOUDINARY_CLOUD_NAME, CLOUDINARY_API_KEY, CLOUDINARY_API_SECRET)
  /// 2. .env file (if exists)
  ///
  /// Returns true if successful, false if credentials not configured.
  /// Does not throw - call [ensureInitialized] before using [uploadImage].
  Future<bool> initialize() async {
    if (_initialized) return _initError == null;

    // 1. Try compile-time constants first (from --dart-define)
    _cloudName = const String.fromEnvironment('CLOUDINARY_CLOUD_NAME', defaultValue: '');
    _apiKey = const String.fromEnvironment('CLOUDINARY_API_KEY', defaultValue: '');
    _apiSecret = const String.fromEnvironment('CLOUDINARY_API_SECRET', defaultValue: '');

    // 2. Fallback to .env file if not set via dart-define
    if (_cloudName!.isEmpty || _apiKey!.isEmpty || _apiSecret!.isEmpty) {
      try {
        await dotenv.load(fileName: '.env');
        _cloudName = _cloudName!.isEmpty ? dotenv.env['CLOUDINARY_CLOUD_NAME'] : _cloudName;
        _apiKey = _apiKey!.isEmpty ? dotenv.env['CLOUDINARY_API_KEY'] : _apiKey;
        _apiSecret = _apiSecret!.isEmpty ? dotenv.env['CLOUDINARY_API_SECRET'] : _apiSecret;
      } catch (e) {
        // .env file not found - this is OK
      }
    }

    // 3. Validate credentials
    if (_cloudName == null || _cloudName!.isEmpty ||
        _apiKey == null || _apiKey!.isEmpty ||
        _apiSecret == null || _apiSecret!.isEmpty) {
      _initError = 'Cloudinary credentials not configured.\n'
          'Option 1: Add to .vscode/launch.json with --dart-define:\n'
          '  --dart-define=CLOUDINARY_CLOUD_NAME=your_cloud_name\n'
          '  --dart-define=CLOUDINARY_API_KEY=your_api_key\n'
          '  --dart-define=CLOUDINARY_API_SECRET=your_api_secret\n'
          'Option 2: Create .env file with:\n'
          '  CLOUDINARY_CLOUD_NAME=your_cloud_name\n'
          '  CLOUDINARY_API_KEY=your_api_key\n'
          '  CLOUDINARY_API_SECRET=your_api_secret';
      _initialized = true;
      return false;
    }

    _initialized = true;
    return true;
  }

  /// Ensures the service is initialized, throws if not configured.
  void ensureInitialized() {
    if (!_initialized) {
      throw Exception('CloudinaryService not initialized. Call initialize() first.');
    }
    if (_initError != null) {
      throw Exception(_initError);
    }
  }

  /// Uploads an image file to Cloudinary using signed upload.
  ///
  /// [file] - The image file to upload.
  /// [folder] - Optional folder path in Cloudinary (default: 'products').
  ///
  /// Returns the secure URL of the uploaded image.
  /// Throws [Exception] if upload fails or service not configured.
  Future<String> uploadImage({
    required File file,
    String folder = 'products',
  }) async {
    ensureInitialized();

    final uri = Uri.parse('https://api.cloudinary.com/v1_1/$_cloudName/image/upload');

    // Generate timestamp for signature (Unix seconds)
    final timestamp = (DateTime.now().millisecondsSinceEpoch / 1000).floor().toString();

    // Create signature for signed upload
    // Parameters to sign: folder, timestamp
    // IMPORTANT: Must match exactly what Cloudinary expects
    final paramsToSign = <String, String>{
      'folder': folder,
      'timestamp': timestamp,
    };

    final sortedKeys = paramsToSign.keys.toList()..sort();
    final stringToSign = sortedKeys
        .map((key) => '$key=${paramsToSign[key]}')
        .join('&');

    final signature = _generateSignature(paramsToSign);

    // Debug: Print what we're signing and sending
    debugPrint('=== Cloudinary Upload Debug ===');
    debugPrint('Cloud Name: $_cloudName');
    debugPrint('API Key: $_apiKey');
    debugPrint('Timestamp: $timestamp');
    debugPrint('Folder: $folder');
    debugPrint('Params to sign: $paramsToSign');
    debugPrint('String to sign: $stringToSign');
    debugPrint('Generated signature: $signature');

    final request = http.MultipartRequest('POST', uri)
      ..fields['api_key'] = _apiKey!
      ..fields['timestamp'] = timestamp
      ..fields['folder'] = folder
      ..fields['signature'] = signature
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    debugPrint('Response status: ${response.statusCode}');
    debugPrint('Response body: ${response.body}');

    if (response.statusCode != 200) {
      throw Exception('Failed to upload image (${response.statusCode}): ${response.body}');
    }

    final data = json.decode(response.body) as Map<String, dynamic>;
    final secureUrl = data['secure_url'] as String?;

    if (secureUrl == null || secureUrl.isEmpty) {
      throw Exception('Invalid response from Cloudinary: no secure_url');
    }

    debugPrint('Upload successful: $secureUrl');
    return secureUrl;
  }

  /// Generates Cloudinary signature using SHA-1 hash of (params_string + api_secret).
  ///
  /// Cloudinary expects: SHA1(params_string + api_secret)
  /// where params_string = sorted_params_joined_by_ampersand
  String _generateSignature(Map<String, String> params) {
    // 1. Sort parameters alphabetically by key
    final sortedKeys = params.keys.toList()..sort();
    final stringToSign = sortedKeys
        .map((key) => '$key=${params[key]}')
        .join('&');

    // 2. Append api_secret directly to the string (NOT HMAC)
    final payload = '$stringToSign$_apiSecret';

    // 3. Generate standard SHA-1 hash
    final digest = sha1.convert(utf8.encode(payload));

    return digest.toString();
  }
}