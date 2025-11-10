// lib/screens/image_picker_screen.dart

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:plantdoctor/model.dart';
import 'result_screen.dart';
import 'scanning.dart';

class ImagePickerScreen extends StatefulWidget {
  const ImagePickerScreen({super.key});

  @override
  State<ImagePickerScreen> createState() => _ImagePickerScreenState();
}

class _ImagePickerScreenState extends State<ImagePickerScreen>
    with SingleTickerProviderStateMixin {
  XFile? _selectedImage;
  final ImagePicker _picker = ImagePicker();
  final PlantDiseaseApiService _apiService = PlantDiseaseApiService();

  bool _isGalleryLoading = false;
  bool _isCameraLoading = false;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _checkServerHealth();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _checkServerHealth() async {
    try {
      bool isHealthy = await _apiService.checkHealth();
      if (!isHealthy && mounted) {
        _showWarningSnackbar(
          'Server connection issue. Please ensure the backend is running at ${PlantDiseaseApiService.baseUrl}',
        );
      }
    } catch (e) {
      print('Health check error: $e');
    }
  }

  Future<void> _pickImageFromGallery() async {
    setState(() => _isGalleryLoading = true);
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1920,
      );
      if (image != null) {
        print('Gallery image selected: ${image.path}');
        print('Image size: ${await image.length()} bytes');
        setState(() {
          _selectedImage = image;
        });
        _animationController.forward(from: 0.0);
      }
    } catch (e) {
      print('Gallery picker error: $e');
      _showErrorSnackbar('Failed to pick image: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => _isGalleryLoading = false);
      }
    }
  }

  Future<void> _pickImageFromCamera() async {
    if (kIsWeb) {
      _showErrorSnackbar('Camera is not available on web platform');
      return;
    }

    setState(() => _isCameraLoading = true);
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1920,
        preferredCameraDevice: CameraDevice.rear,
      );

      if (image != null) {
        print('Camera image captured: ${image.path}');
        print('Image size: ${await image.length()} bytes');
        setState(() {
          _selectedImage = image;
        });
        _animationController.forward(from: 0.0);
      }
    } catch (e) {
      print('Camera error: $e');
      if (e.toString().contains('camera_access_denied') ||
          e.toString().contains('Permission')) {
        _showErrorSnackbar(
          'Camera permission denied. Please enable it in settings.',
        );
      } else {
        _showErrorSnackbar('Failed to open camera. Please check permissions.');
      }
    } finally {
      if (mounted) {
        setState(() => _isCameraLoading = false);
      }
    }
  }

  void _showErrorSnackbar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'OK',
          textColor: Colors.white,
          onPressed: () {},
        ),
      ),
    );
  }

  void _showWarningSnackbar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.orange.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _clearImage() {
    setState(() {
      _selectedImage = null;
    });
  }

  Future<void> _analyzeImage() async {
    if (_selectedImage == null) {
      _showErrorSnackbar('Please select an image first');
      return;
    }

    // Navigate to scanning screen with animation
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ScanningScreen(
          imageFile: _selectedImage!,
          onAnalyze: () async {
            try {
              print('Starting analysis for: ${_selectedImage!.path}');

              // Make prediction - API returns everything in one call
              DiseasePrediction predictionResult = await _apiService
                  .predictDisease(_selectedImage!);

              print('Prediction received: ${predictionResult.label}');
              print('Cause: ${predictionResult.cause}');
              print('Cure: ${predictionResult.cure}');

              if (!mounted) return;

              // Create disease details from prediction result
              DiseaseDetailsResponse diseaseDetails =
                  DiseaseDetailsResponse.fromPrediction(predictionResult);

              // Pop scanning screen and navigate to result screen
              if (mounted) {
                Navigator.pop(context); // Close scanning screen

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ResultScreen(
                      imagePath: _selectedImage!.path,
                      label: predictionResult.label,
                      confidence: predictionResult.confidence,
                      diseaseDetails: diseaseDetails,
                    ),
                  ),
                );
              }
            } catch (e) {
              print('Analysis error: $e');

              if (mounted) {
                Navigator.pop(context); // Close scanning screen

                if (e.toString().contains('No internet connection') ||
                    e.toString().contains('Cannot connect') ||
                    e.toString().contains('timeout')) {
                  _showErrorSnackbar(
                    'Cannot connect to server. Please ensure the backend is running at ${PlantDiseaseApiService.baseUrl}',
                  );
                } else {
                  _showErrorSnackbar('Analysis failed: ${e.toString()}');
                }
              }
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.green.shade50, Colors.green.shade100],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.shade700,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.green.shade300.withOpacity(0.5),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.local_florist,
                        size: 48,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Plant Doctor',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade900,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Upload a photo to diagnose your plant',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.green.shade700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              // Image Display Area
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: _selectedImage == null
                      ? _buildEmptyState()
                      : _buildImagePreview(),
                ),
              ),

              // Action Buttons
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: _selectedImage == null
                    ? _buildImagePickerButtons()
                    : _buildActionButtons(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.green.shade200.withOpacity(0.3),
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_photo_alternate_outlined,
              size: 100,
              color: Colors.green.shade300,
            ),
            const SizedBox(height: 24),
            Text(
              'No image selected',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.green.shade700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Choose an option below to get started',
              style: TextStyle(fontSize: 14, color: Colors.green.shade600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePreview() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.green.shade200.withOpacity(0.3),
              blurRadius: 15,
              spreadRadius: 2,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              Center(
                child: FutureBuilder<Uint8List>(
                  future: _selectedImage!.readAsBytes(),
                  builder: (context, snapshot) {
                    if (snapshot.hasData) {
                      return Image.memory(snapshot.data!, fit: BoxFit.contain);
                    }
                    return Center(
                      child: CircularProgressIndicator(
                        color: Colors.green.shade700,
                      ),
                    );
                  },
                ),
              ),
              Positioned(
                top: 16,
                right: 16,
                child: GestureDetector(
                  onTap: _clearImage,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.red.shade400,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 24,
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

  Widget _buildImagePickerButtons() {
    return Column(
      children: [
        _buildPickerButton(
          icon: Icons.photo_library_rounded,
          label: 'Choose from Gallery',
          onTap: _pickImageFromGallery,
          isLoading: _isGalleryLoading,
          gradient: LinearGradient(
            colors: [Colors.green.shade600, Colors.green.shade700],
          ),
        ),
        const SizedBox(height: 16),
        _buildPickerButton(
          icon: Icons.camera_alt_rounded,
          label: 'Take a Photo',
          onTap: _pickImageFromCamera,
          isLoading: _isCameraLoading,
          gradient: LinearGradient(
            colors: [Colors.green.shade700, Colors.green.shade800],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        _buildPickerButton(
          icon: Icons.analytics_rounded,
          label: 'Analyze Plant',
          onTap: _analyzeImage,
          isLoading: false,
          gradient: LinearGradient(
            colors: [Colors.green.shade600, Colors.green.shade700],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSecondaryButton(
                icon: Icons.photo_library_rounded,
                label: 'Gallery',
                onTap: _pickImageFromGallery,
                isLoading: _isGalleryLoading,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSecondaryButton(
                icon: Icons.camera_alt_rounded,
                label: 'Camera',
                onTap: _pickImageFromCamera,
                isLoading: _isCameraLoading,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPickerButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Gradient gradient,
    required bool isLoading,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isLoading ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.green.shade300.withOpacity(0.4),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: isLoading
              ? const Center(
                  child: SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 3,
                    ),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: Colors.white, size: 28),
                    const SizedBox(width: 12),
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildSecondaryButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required bool isLoading,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isLoading ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.green.shade300, width: 2),
          ),
          child: isLoading
              ? Center(
                  child: SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: Colors.green.shade700,
                      strokeWidth: 2,
                    ),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: Colors.green.shade700, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.green.shade700,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
