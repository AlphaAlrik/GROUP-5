// lib/screens/scanning_screen.dart

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class ScanningScreen extends StatefulWidget {
  final XFile imageFile;
  final Future<void> Function() onAnalyze;

  const ScanningScreen({
    Key? key,
    required this.imageFile,
    required this.onAnalyze,
  }) : super(key: key);

  @override
  State<ScanningScreen> createState() => _ScanningScreenState();
}

class _ScanningScreenState extends State<ScanningScreen>
    with TickerProviderStateMixin {
  late AnimationController _scanController;
  late AnimationController _fadeController;
  late Animation<double> _scanAnimation;

  int _currentStep = 0;
  final List<String> _steps = [
    'Analyzing image',
    'Detecting leaves',
    'Identifying plant',
  ];

  @override
  void initState() {
    super.initState();

    // Scanning line animation
    _scanController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat();

    _scanAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _scanController, curve: Curves.easeInOut),
    );

    // Fade animation
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    )..forward();

    _startAnalysis();
  }

  Future<void> _startAnalysis() async {
    // Show minimum scanning animation for 7 seconds
    // Each step takes approximately 2.3 seconds (7 seconds / 3 steps)
    for (int i = 0; i < _steps.length; i++) {
      await Future.delayed(const Duration(milliseconds: 2300));
      if (mounted) {
        setState(() => _currentStep = i);
      }
    }

    // Small delay before starting actual analysis
    await Future.delayed(const Duration(milliseconds: 100));

    // Perform actual analysis
    await widget.onAnalyze();
  }

  @override
  void dispose() {
    _scanController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 107, 172, 140),
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeController,
          child: Column(
            children: [
              const SizedBox(height: 40),

              // Image with scanning effect
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Image
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: FutureBuilder<Uint8List>(
                            future: widget.imageFile.readAsBytes(),
                            builder: (context, snapshot) {
                              if (snapshot.hasData) {
                                return Image.memory(
                                  snapshot.data!,
                                  fit: BoxFit.contain,
                                );
                              }
                              return const SizedBox();
                            },
                          ),
                        ),

                        // Scanning frame corners
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: CustomPaint(
                              painter: ScannerCornersPainter(),
                            ),
                          ),
                        ),

                        // Animated scanning line
                        AnimatedBuilder(
                          animation: _scanAnimation,
                          builder: (context, child) {
                            return Positioned(
                              top:
                                  MediaQuery.of(context).size.height * 0.15 +
                                  (_scanAnimation.value *
                                      MediaQuery.of(context).size.height *
                                      0.5),
                              left: 24,
                              right: 24,
                              child: Container(
                                height: 3,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.transparent,
                                      Colors.greenAccent.withOpacity(0.3),
                                      Colors.greenAccent,
                                      Colors.greenAccent.withOpacity(0.3),
                                      Colors.transparent,
                                    ],
                                    stops: const [0.0, 0.3, 0.5, 0.7, 1.0],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.greenAccent.withOpacity(
                                        0.6,
                                      ),
                                      blurRadius: 10,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 40),

              // Scanning text
              Text(
                'Scanning...',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [
                    Shadow(
                      color: Colors.greenAccent.withOpacity(0.5),
                      blurRadius: 10,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Subtitle
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  'We are checking your plant\njust wait a second 🧐',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey.shade300,
                    height: 1.5,
                  ),
                ),
              ),

              const SizedBox(height: 40),

              // Progress steps
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Column(
                  children: List.generate(_steps.length, (index) {
                    return _buildProgressStep(
                      _steps[index],
                      index < _currentStep,
                      index == _currentStep,
                    );
                  }),
                ),
              ),

              const SizedBox(height: 60),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressStep(String text, bool completed, bool active) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          // Icon
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: completed
                  ? Colors.greenAccent
                  : active
                  ? Colors.greenAccent.withOpacity(0.3)
                  : Colors.grey.shade700,
              border: Border.all(
                color: completed || active
                    ? Colors.greenAccent
                    : Colors.grey.shade600,
                width: 2,
              ),
            ),
            child: completed
                ? const Icon(Icons.check, size: 16, color: Colors.black)
                : active
                ? Center(
                    child: SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.greenAccent,
                        ),
                      ),
                    ),
                  )
                : null,
          ),

          const SizedBox(width: 16),

          // Text
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 16,
                color: completed || active
                    ? Colors.white
                    : Colors.grey.shade500,
                fontWeight: active ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Custom painter for scanner corners
class ScannerCornersPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    const cornerLength = 40.0;
    const cornerRadius = 20.0;

    // Top-left corner
    canvas.drawPath(
      Path()
        ..moveTo(0, cornerLength)
        ..lineTo(0, cornerRadius)
        ..quadraticBezierTo(0, 0, cornerRadius, 0)
        ..lineTo(cornerLength, 0),
      paint,
    );

    // Top-right corner
    canvas.drawPath(
      Path()
        ..moveTo(size.width - cornerLength, 0)
        ..lineTo(size.width - cornerRadius, 0)
        ..quadraticBezierTo(size.width, 0, size.width, cornerRadius)
        ..lineTo(size.width, cornerLength),
      paint,
    );

    // Bottom-left corner
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - cornerLength)
        ..lineTo(0, size.height - cornerRadius)
        ..quadraticBezierTo(0, size.height, cornerRadius, size.height)
        ..lineTo(cornerLength, size.height),
      paint,
    );

    // Bottom-right corner
    canvas.drawPath(
      Path()
        ..moveTo(size.width - cornerLength, size.height)
        ..lineTo(size.width - cornerRadius, size.height)
        ..quadraticBezierTo(
          size.width,
          size.height,
          size.width,
          size.height - cornerRadius,
        )
        ..lineTo(size.width, size.height - cornerLength),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
