import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../themes/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final isDark = AdminColors.isDark(context);

    return Scaffold(
      backgroundColor: AdminColors.pageBg(context),
      body: Stack(
        children: [
          // Background Geography/Border Graphics
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _animController,
              builder: (context, child) => CustomPaint(
                painter: _GeographyPainter(
                  animationValue: _animController.value,
                  lineColor: AdminColors.blue.withValues(alpha: isDark ? 0.15 : 0.08),
                  accentColor: AdminColors.green.withValues(alpha: isDark ? 0.3 : 0.2),
                ),
              ),
            ),
          ),
          
          // Gradient overlay to fade edges
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    Colors.transparent,
                    AdminColors.pageBg(context).withValues(alpha: 0.8),
                    AdminColors.pageBg(context),
                  ],
                  stops: const [0.4, 0.8, 1.0],
                  radius: 1.2,
                ),
              ),
            ),
          ),

          // Central Card
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 400),
                decoration: BoxDecoration(
                  color: AdminColors.surface(context),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AdminColors.border(context), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: AdminColors.blue.withValues(alpha: isDark ? 0.15 : 0.05),
                      blurRadius: 40,
                      spreadRadius: 4,
                      offset: const Offset(0, 16),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    children: [
                      // Subtle card top gradient
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 120,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                AdminColors.gradientMid.withValues(alpha: 0.08),
                                AdminColors.surface(context).withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                      
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Icon / Logo
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AdminColors.blue.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AdminColors.blue.withValues(alpha: 0.3),
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.map_rounded,
                                size: 48,
                                color: AdminColors.blue,
                              ),
                            ),
                            const SizedBox(height: 24),
                            
                            // Title
                            Text(
                              'Smart Checkpoint',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                color: AdminColors.textPrimary(context),
                                letterSpacing: -0.5,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 12),
                            
                            // Subtitle
                            Text(
                              'Real-time geographical tracking, border status, and operational oversight.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                color: AdminColors.textSecondary(context),
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 48),
                            
                            // Error Message
                            if (provider.error != null) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: AdminColors.red.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AdminColors.red.withValues(alpha: 0.3)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.error_outline, color: AdminColors.red, size: 20),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        provider.error!,
                                        style: const TextStyle(
                                          color: AdminColors.red,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                            ],
                            
                            // Sign in Button
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: provider.isLoading ? null : () => provider.signInWithGoogle(),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AdminColors.textPrimary(context),
                                  foregroundColor: AdminColors.surface(context),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: provider.isLoading
                                    ? SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          valueColor: AlwaysStoppedAnimation<Color>(
                                            AdminColors.surface(context),
                                          ),
                                        ),
                                      )
                                    : Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.login_rounded, color: AdminColors.surface(context)),
                                          const SizedBox(width: 12),
                                          const Text(
                                            'Authorize Access',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Background Geography Painter ──────────────────────────────────────────────

class _GeographyPainter extends CustomPainter {
  final double animationValue;
  final Color lineColor;
  final Color accentColor;

  _GeographyPainter({
    required this.animationValue,
    required this.lineColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final accentPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;

    // Draw grid
    const double gridSize = 60.0;
    
    // Pan the grid slowly based on animation
    final double offsetX = (animationValue * gridSize * 2) % gridSize;
    final double offsetY = (animationValue * gridSize) % gridSize;

    for (double x = -gridSize + offsetX; x < size.width + gridSize; x += gridSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = -gridSize + offsetY; y < size.height + gridSize; y += gridSize) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    // Draw some stylized "border" lines or topological curves
    final path = Path();
    final baseY = size.height * 0.4;
    
    path.moveTo(0, baseY);
    
    // Create a smooth wavy line representing a geographical border
    for (double x = 0; x <= size.width; x += 20) {
      final y = baseY + 
                math.sin((x / size.width * math.pi * 2) + (animationValue * math.pi * 4)) * 40 +
                math.cos((x / size.width * math.pi * 3) - (animationValue * math.pi * 2)) * 60;
      path.lineTo(x, y);
    }

    final borderPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    // Draw glow for border
    final glowPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);

    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, borderPaint);

    // Draw some pulsating "checkpoints" on the intersections
    final points = [
      Offset(size.width * 0.2, size.height * 0.3),
      Offset(size.width * 0.7, size.height * 0.6),
      Offset(size.width * 0.8, size.height * 0.2),
      Offset(size.width * 0.3, size.height * 0.8),
    ];

    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      // Pulse different points at different phases
      final phase = i * (math.pi / 2);
      final pulse = (math.sin(animationValue * math.pi * 8 + phase) + 1) / 2; // 0 to 1
      
      canvas.drawCircle(p, 4 + (pulse * 4), accentPaint);
      
      final ringPaint = Paint()
        ..color = accentColor.withValues(alpha: 1.0 - pulse)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
        
      canvas.drawCircle(p, 8 + (pulse * 16), ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GeographyPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
           oldDelegate.lineColor != lineColor ||
           oldDelegate.accentColor != accentColor;
  }
}
