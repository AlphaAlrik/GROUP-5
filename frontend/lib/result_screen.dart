// lib/screens/result_screen.dart

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:plantdoctor/model.dart';
import 'package:plantdoctor/nearstore.dart';

class ResultScreen extends StatelessWidget {
  final String imagePath;
  final String label;
  final double confidence;
  final DiseaseDetailsResponse? diseaseDetails;

  const ResultScreen({
    super.key,
    required this.imagePath,
    required this.label,
    required this.confidence,
    this.diseaseDetails,
  });

  String get formattedLabel {
    return label.replaceAll('___', ' - ').replaceAll('_', ' ');
  }

  String get confidencePercentage {
    return '${(confidence * 100).toStringAsFixed(1)}%';
  }

  bool get isHealthy {
    return label.toLowerCase().contains('healthy');
  }

  // Green color scheme
  Color get primaryGreen => Colors.green.shade700;
  Color get lightGreen => Colors.green.shade50;
  Color get mediumGreen => Colors.green.shade100;
  Color get darkGreen => Colors.green.shade900;
  Color get accentGreen => Colors.green.shade600;
  Color get warningColor => Colors.orange.shade600;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [lightGreen, mediumGreen],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // IconButton(
                    //   icon: Icon(Icons.arrow_back, color: darkGreen),
                    //   onPressed: () => Navigator.pop(context),
                    // ),
                    const SizedBox(width: 8),
                    Text(
                      'Analysis Results',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: darkGreen,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => NearbyStoresScreen(),
                          ),
                        );
                      },
                      child: Container(
                        height: 45,
                        width: 46,
                        decoration: BoxDecoration(
                          color: const Color.fromARGB(255, 156, 219, 158),
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: Icon(Icons.store, color: primaryGreen, size: 32),
                      ),
                    ),
                  ],
                ),
              ),

              // Content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Image Preview
                      Center(child: _buildImageCard()),
                      const SizedBox(height: 24),

                      // Status Badge
                      _buildStatusBadge(),
                      const SizedBox(height: 24),

                      // Prediction Info
                      _buildPredictionCard(),
                      const SizedBox(height: 16),

                      // Confidence Score
                      _buildConfidenceCard(),
                      const SizedBox(height: 24),

                      // Disease Information
                      if (diseaseDetails != null) _buildDiseaseInfoCard(),
                    ],
                  ),
                ),
              ),

              // Action Button
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryGreen,
                    minimumSize: const Size(double.infinity, 56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Analyze Another Plant',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageCard() {
    return Container(
      height: 250,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: darkGreen.withOpacity(0.1),
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: kIsWeb
            ? Image.network(imagePath, fit: BoxFit.cover)
            : Image.file(File(imagePath), fit: BoxFit.cover),
      ),
    );
  }

  Widget _buildStatusBadge() {
    final statusColor = isHealthy ? primaryGreen : warningColor;
    final statusIcon = isHealthy ? Icons.check_circle : Icons.eco;
    final statusText = isHealthy ? 'Healthy Plant' : 'Needs Attention';

    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: statusColor,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: statusColor.withOpacity(0.3),
              blurRadius: 12,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(statusIcon, color: Colors.white, size: 28),
            const SizedBox(width: 12),
            Text(
              statusText,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPredictionCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: darkGreen.withOpacity(0.05),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.local_florist, color: primaryGreen, size: 28),
              const SizedBox(width: 12),
              Text(
                'Diagnosis',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: darkGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            formattedLabel,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: darkGreen,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfidenceCard() {
    final confidenceValue = confidence * 100;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: darkGreen.withOpacity(0.05),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Confidence Score',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: darkGreen,
                ),
              ),
              Text(
                confidencePercentage,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: primaryGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: confidenceValue / 100,
              minHeight: 12,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(accentGreen),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiseaseInfoCard() {
    final info = diseaseDetails!.info;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: darkGreen.withOpacity(0.05),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.eco, color: primaryGreen, size: 28),
              const SizedBox(width: 12),
              Text(
                'Plant Information',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: darkGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Name
          if (info.name.isNotEmpty) ...[
            _buildInfoSection('Plant Condition', info.name),
            const SizedBox(height: 16),
          ],

          // Cause
          if (info.cause.isNotEmpty) ...[
            _buildInfoSection('Cause', info.cause),
            const SizedBox(height: 16),
          ],

          // Cure/Treatment
          if (info.cure.isNotEmpty) ...[
            _buildInfoSection('Care Instructions', info.cure),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoSection(String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: darkGreen,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          content,
          style: TextStyle(
            fontSize: 15,
            color: Colors.grey.shade700,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}
