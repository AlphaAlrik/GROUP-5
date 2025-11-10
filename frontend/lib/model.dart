import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'dart:convert';

/// Model class for disease prediction response
class DiseasePrediction {
  final String label;
  final double confidence;
  final String cause;
  final String cure;

  DiseasePrediction({
    required this.label,
    required this.confidence,
    required this.cause,
    required this.cure,
  });

  factory DiseasePrediction.fromJson(Map<String, dynamic> json) {
    final prediction = json['prediction'] ?? {};
    return DiseasePrediction(
      label: prediction['disease_name'] ?? 'Unknown',
      confidence: 1.0,
      cause: prediction['cause'] ?? 'No cause information available',
      cure: prediction['cure'] ?? 'No cure information available',
    );
  }
}

/// Model class for disease details (compatibility with existing code)
class DiseaseInfo {
  final String name;
  final String cause;
  final String cure;

  DiseaseInfo({required this.name, required this.cause, required this.cure});

  factory DiseaseInfo.fromPrediction(DiseasePrediction prediction) {
    return DiseaseInfo(
      name: prediction.label,
      cause: prediction.cause,
      cure: prediction.cure,
    );
  }
}

class DiseaseDetailsResponse {
  final DiseaseInfo info;

  DiseaseDetailsResponse({required this.info});

  factory DiseaseDetailsResponse.fromPrediction(DiseasePrediction prediction) {
    return DiseaseDetailsResponse(info: DiseaseInfo.fromPrediction(prediction));
  }
}

/// Service class to handle API calls
class PlantDiseaseApiService {
  static const String baseUrl =
      'http://10.250.134.204:8000'; // Fixed URL format

  /// Check if the server is healthy
  Future<bool> checkHealth() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (e) {
      print('Health check failed: $e');
      return false;
    }
  }

  /// Predict plant disease from XFile image
  Future<DiseasePrediction> predictDisease(XFile imageFile) async {
    try {
      // First check if server is reachable
      final isHealthy = await checkHealth();
      if (!isHealthy) {
        throw Exception(
          'Server is not reachable. Please make sure the backend is running.',
        );
      }

      final uri = Uri.parse('$baseUrl/predict/with-image');

      // Create multipart request
      var request = http.MultipartRequest('POST', uri);

      // Read file as bytes
      final bytes = await imageFile.readAsBytes();
      final filename = imageFile.name.split('/').last;

      // Add image file to request
      request.files.add(
        http.MultipartFile.fromBytes(
          'img',
          bytes,
          filename: filename.isEmpty ? 'image.jpg' : filename,
        ),
      );

      // Send request
      var streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
      );

      // Get response
      var response = await http.Response.fromStream(streamedResponse);

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        if (response.body.isEmpty) {
          throw Exception('Empty response from server');
        }

        try {
          final jsonData = json.decode(response.body);
          return DiseasePrediction.fromJson(jsonData);
        } catch (e) {
          throw Exception('Invalid JSON response: $e');
        }
      } else {
        // Try to parse error message
        try {
          final errorData = json.decode(response.body);
          throw Exception(
            errorData['error'] ??
                'Prediction failed with status ${response.statusCode}',
          );
        } catch (e) {
          throw Exception(
            'Prediction failed with status ${response.statusCode}. Response: ${response.body}',
          );
        }
      }
    } on http.ClientException catch (e) {
      throw Exception('Network error: $e');
    } on SocketException catch (e) {
      throw Exception(
        'Connection failed: $e. Please check if the server is running.',
      );
    } on FormatException catch (e) {
      throw Exception('Invalid response format: $e');
    } catch (e) {
      if (e.toString().contains('TimeoutException')) {
        throw Exception('Request timeout. Please check your connection.');
      }
      throw Exception('Failed to predict disease: $e');
    }
  }

  /// Get disease details (compatibility wrapper)
  Future<DiseaseDetailsResponse> getDiseaseDetails(String diseaseName) async {
    throw Exception('Disease details are included in prediction response');
  }

  /// Get full image URL from relative path
  String getFullImageUrl(String relativeUrl) {
    if (relativeUrl.startsWith('/')) {
      return '$baseUrl$relativeUrl';
    }
    return '$baseUrl/$relativeUrl';
  }
}
