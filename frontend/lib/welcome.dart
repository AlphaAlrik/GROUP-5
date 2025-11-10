import 'package:flutter/material.dart';
import 'package:plantdoctor/imagepikker.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Full Screen Background Image
          Container(
            width: 400,
            height: 500,
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/pd.jpeg'),
                fit: BoxFit.cover,
              ),
            ),
          ),

          // Gradient Overlay for better text readability
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
              ),
            ),
          ),

          // Content
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // App Logo/Title Section
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Row(
                    //   children: [
                    //     Icon(
                    //       Icons.medical_services,
                    //       color: Colors.white,
                    //       size: 32,
                    //     ),
                    //     SizedBox(width: 12),
                    //     Text(
                    //       'PLANTDOCTOR',
                    //       style: TextStyle(
                    //         fontSize: 28,
                    //         fontWeight: FontWeight.bold,
                    //         color: Colors.white,
                    //         letterSpacing: 1.5,
                    //       ),
                    //     ),
                    //   ],
                    // ),
                    SizedBox(height: 8),
                    // Text(
                    //   'AI Plant Health Specialist',
                    //   style: TextStyle(
                    //     fontSize: 18,
                    //     color: Colors.white.withOpacity(0.9),
                    //     fontWeight: FontWeight.w300,
                    //   ),
                    // ),
                  ],
                ),

                SizedBox(height: 30),

                // Features List
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFeatureItem('🔍 Identify plant diseases instantly'),
                    _buildFeatureItem('🌱 Get expert care recommendations'),
                    _buildFeatureItem('📱 AI-powered health analysis'),
                  ],
                ),

                SizedBox(height: 40),

                // Get Started Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ImagePickerScreen(),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green[700],
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      elevation: 6,
                      shadowColor: Colors.green[900],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Scan Your Plant',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(width: 10),
                        Icon(Icons.arrow_forward, size: 20),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 20),

                // Additional Info Text
                Center(
                  child: Text(
                    'Free • Instant • Accurate',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 14,
                    ),
                  ),
                ),
                SizedBox(height: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Helper method for feature items
  Widget _buildFeatureItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: Colors.green[400],
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
