import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/localized_names.dart';
import '../../core/utils/qibla_calculator.dart';
import '../../core/widgets/blob_background.dart';
import '../../core/widgets/glass_card.dart';
import '../../l10n/app_localizations.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

enum _QiblaStatus {
  loading,
  permissionDenied,
  locationServiceDisabled,
  locationUnavailable,
  noSensor,
  ready,
}

class _QiblaScreenState extends State<QiblaScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  _QiblaStatus _status = _QiblaStatus.loading;
  double _qiblaBearing = 0;
  double _heading = 0;
  bool _isAligned = false;
  bool _wasAligned = false;
  bool _isInitializing = false;
  bool _permissionDeniedForever = false;
  bool _usingLastKnownLocation = false;
  StreamSubscription<CompassEvent>? _compassSub;
  late final AnimationController _glowAnim;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _glowAnim = AnimationController(vsync: this, duration: AppMotion.ambient)
      ..repeat(reverse: true);
    unawaited(_init());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_compassSub?.cancel());
    _glowAnim.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        (_status == _QiblaStatus.permissionDenied ||
            _status == _QiblaStatus.locationServiceDisabled ||
            _status == _QiblaStatus.locationUnavailable)) {
      unawaited(_init());
    }
  }

  Future<void> _init() async {
    if (_isInitializing) return;
    _isInitializing = true;

    try {
      await _compassSub?.cancel();
      _compassSub = null;
      if (!mounted) return;

      setState(() {
        _status = _QiblaStatus.loading;
        _isAligned = false;
        _wasAligned = false;
        _usingLastKnownLocation = false;
      });

      final compassEvents = FlutterCompass.events;
      if (compassEvents == null) {
        setState(() => _status = _QiblaStatus.noSensor);
        return;
      }

      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!mounted) return;
      if (!serviceEnabled) {
        setState(() => _status = _QiblaStatus.locationServiceDisabled);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!mounted) return;

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          _permissionDeniedForever =
              permission == LocationPermission.deniedForever;
          _status = _QiblaStatus.permissionDenied;
        });
        return;
      }

      Position? position;
      var usingLastKnownLocation = false;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 10),
          ),
        );
      } catch (_) {
        try {
          position = await Geolocator.getLastKnownPosition();
          usingLastKnownLocation = position != null;
        } catch (_) {
          position = null;
        }
      }
      if (!mounted) return;

      if (position == null) {
        setState(() => _status = _QiblaStatus.locationUnavailable);
        return;
      }

      final qiblaBearing = calculateQiblaBearing(
        position.latitude,
        position.longitude,
      );

      _compassSub = compassEvents.listen(
        (event) {
          if (!mounted || event.heading == null) return;
          final heading = event.heading!;
          final qiblaAngle = (qiblaBearing - heading + 360) % 360;
          final aligned = qiblaAngle < 5 || qiblaAngle > 355;

          // Single haptic pulse on transition to aligned
          if (aligned && !_wasAligned) {
            unawaited(HapticFeedback.mediumImpact());
          }
          _wasAligned = aligned;

          setState(() {
            _heading = heading;
            _isAligned = aligned;
          });
        },
        onError: (_) {
          if (mounted) setState(() => _status = _QiblaStatus.noSensor);
        },
      );

      setState(() {
        _qiblaBearing = qiblaBearing;
        _usingLastKnownLocation = usingLastKnownLocation;
        _permissionDeniedForever = false;
        _status = _QiblaStatus.ready;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _status = _QiblaStatus.locationUnavailable);
      }
    } finally {
      _isInitializing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white70),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          AppLocalizations.of(context).qibla,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: BlobBackground()),
          _buildBody(),
        ],
      ),
    );
  }

  Widget _buildBody() {
    return switch (_status) {
      _QiblaStatus.loading => _buildLoading(),
      _QiblaStatus.permissionDenied => _buildError(
        icon: Icons.location_off_rounded,
        message: _permissionDeniedForever
            ? AppLocalizations.of(context).locationOpenSettings
            : AppLocalizations.of(context).locationPermissionNeeded,
        buttonLabel: _permissionDeniedForever
            ? AppLocalizations.of(context).openSettings
            : AppLocalizations.of(context).grantPermission,
        onTap: _permissionDeniedForever
            ? () async => Geolocator.openAppSettings()
            : _init,
      ),
      _QiblaStatus.locationServiceDisabled => _buildError(
        icon: Icons.location_disabled_rounded,
        message: AppLocalizations.of(context).locationServiceOff,
        buttonLabel: AppLocalizations.of(context).openSettings,
        onTap: () async => Geolocator.openLocationSettings(),
      ),
      _QiblaStatus.locationUnavailable => _buildError(
        icon: Icons.gps_off_rounded,
        message: AppLocalizations.of(context).qiblaLocationUnavailable,
        buttonLabel: AppLocalizations.of(context).retry,
        onTap: _init,
      ),
      _QiblaStatus.noSensor => _buildError(
        icon: Icons.sensors_off_rounded,
        message: AppLocalizations.of(context).noMagnetometer,
        buttonLabel: null,
        onTap: null,
      ),
      _QiblaStatus.ready => _buildCompass(),
    };
  }

  Widget _buildLoading() {
    return const Center(
      child: CircularProgressIndicator(color: AppTheme.primaryGreen),
    );
  }

  Widget _buildError({
    required IconData icon,
    required String message,
    required String? buttonLabel,
    required VoidCallback? onTap,
  }) {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.topCenter,
          radius: 1.6,
          colors: [Color(0xFF112219), Color(0xFF07120C)],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 64, color: Colors.white38),
              const SizedBox(height: 20),
              Text(
                message,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: Colors.white60,
                  fontSize: 15,
                  height: 1.6,
                ),
              ),
              if (buttonLabel != null && onTap != null) ...[
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: onTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: Text(
                    buttonLabel,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompass() {
    final rotation = -_heading * pi / 180;

    return SizedBox(
      width: double.infinity,
      height: double.infinity,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final availH = constraints.maxHeight;
            // Scale compass to fit — max 320, min 180
            final compassSize = (availH * 0.45).clamp(180.0, 320.0);
            final gap = (availH * 0.05).clamp(8.0, 36.0);
            final glowExtra = compassSize * 0.06;

            return SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: availH),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Bearing display
                    _buildBearingDisplay(compact: compassSize < 260),

                    SizedBox(height: gap),

                    // Compass with glow
                    AnimatedBuilder(
                      animation: _glowAnim,
                      builder: (context, _) {
                        final pulse = _isAligned ? _glowAnim.value : 0.0;
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            // Outer glow ring (animated)
                            if (_isAligned)
                              Container(
                                width: compassSize + glowExtra * 2 + 8 * pulse,
                                height: compassSize + glowExtra * 2 + 8 * pulse,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppTheme.primaryGreen.withValues(
                                        alpha: 0.15 + 0.20 * pulse,
                                      ),
                                      blurRadius: 40,
                                      spreadRadius: 12,
                                    ),
                                  ],
                                ),
                              ),

                            // Compass disc
                            SizedBox(
                              width: compassSize,
                              height: compassSize,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Transform.rotate(
                                    angle: rotation,
                                    child: CustomPaint(
                                      size: Size(compassSize, compassSize),
                                      painter: _CompassPainter(
                                        qiblaBearing: _qiblaBearing,
                                        isAligned: _isAligned,
                                        glowValue: pulse,
                                        langCode: Localizations.localeOf(
                                          context,
                                        ).languageCode,
                                      ),
                                    ),
                                  ),
                                  // Center pivot
                                  Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: _isAligned
                                          ? AppTheme.primaryGreen
                                          : const Color(0xFFCCCCCC),
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: _isAligned
                                              ? AppTheme.primaryGreen
                                                    .withValues(alpha: 0.6)
                                              : Colors.black45,
                                          blurRadius: 8,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),

                    SizedBox(height: gap),

                    // Status badge
                    _buildStatusBadge(),

                    SizedBox(height: gap * 0.35),
                    if (_usingLastKnownLocation)
                      _buildLocationWarning()
                    else
                      Text(
                        '${AppLocalizations.of(context).kaabaMecca}  21.42°N  39.82°E',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: Colors.white24,
                          letterSpacing: 0.5,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildLocationWarning() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 330),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.amber.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.amber.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.location_history_rounded,
              color: Colors.amber,
              size: 18,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                AppLocalizations.of(context).qiblaLastKnownLocationWarning,
                style: GoogleFonts.poppins(
                  fontSize: 10.5,
                  height: 1.35,
                  color: Colors.white60,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBearingDisplay({bool compact = false}) {
    return GlassCard(
      radius: 22,
      blur: 14,
      borderColor: Colors.white.withValues(alpha: 0.18),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 24 : 32,
        vertical: compact ? 12 : 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${_qiblaBearing.toStringAsFixed(1)}°',
            style: GoogleFonts.spaceGrotesk(
              fontSize: compact ? 32 : 46,
              fontWeight: FontWeight.w300,
              color: Colors.white,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            AppLocalizations.of(context).kaabaDirection,
            style: GoogleFonts.poppins(
              fontSize: compact ? 9 : 11,
              color: AppTheme.lightGreen,
              letterSpacing: 4,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge() {
    return AnimatedContainer(
      duration: AppMotion.standard,
      curve: AppMotion.curve,
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 13),
      decoration: BoxDecoration(
        color: _isAligned
            ? AppTheme.primaryGreen.withValues(alpha: 0.18)
            : Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(40),
        border: Border.all(
          color: _isAligned
              ? AppTheme.primaryGreen
              : Colors.white.withValues(alpha: 0.15),
          width: 1.5,
        ),
        boxShadow: _isAligned
            ? [
                BoxShadow(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.25),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ]
            : [],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSwitcher(
            duration: AppMotion.standard,
            switchInCurve: AppMotion.curve,
            switchOutCurve: AppMotion.exitCurve,
            transitionBuilder: (child, animation) =>
                AppMotion.fadeScaleTransition(
                  animation: animation,
                  child: child,
                ),
            child: Icon(
              _isAligned
                  ? Icons.check_circle_rounded
                  : Icons.screen_rotation_rounded,
              key: ValueKey(_isAligned),
              color: _isAligned ? AppTheme.lightGreen : Colors.white38,
              size: 19,
            ),
          ),
          const SizedBox(width: 9),
          AnimatedSwitcher(
            duration: AppMotion.standard,
            switchInCurve: AppMotion.curve,
            switchOutCurve: AppMotion.exitCurve,
            transitionBuilder: (child, animation) =>
                AppMotion.fadeScaleTransition(
                  animation: animation,
                  child: child,
                ),
            child: Text(
              _isAligned
                  ? AppLocalizations.of(context).facingQibla
                  : AppLocalizations.of(context).rotatePhone,
              key: ValueKey(_isAligned),
              style: GoogleFonts.poppins(
                color: _isAligned ? AppTheme.lightGreen : Colors.white38,
                fontSize: 15,
                fontWeight: _isAligned ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Compass painter ───────────────────────────────────────────────────────────

class _CompassPainter extends CustomPainter {
  final double qiblaBearing;
  final bool isAligned;
  final double glowValue;
  final String langCode;

  const _CompassPainter({
    required this.qiblaBearing,
    required this.isAligned,
    required this.glowValue,
    required this.langCode,
  });

  static const _kGreen = Color(0xFF2EA85D);
  static const _kGreenBright = Color(0xFF4CAF50);
  static const _kRed = Color(0xFFEF5350);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    _drawBackground(canvas, center, radius);
    _drawRings(canvas, center, radius);
    _drawTicks(canvas, center, radius);
    _drawCardinalLabels(canvas, center, radius);
    _drawQiblaLine(canvas, center, radius);
    _drawNorthNeedle(canvas, center, radius * 0.40);
    _drawQiblaMarker(canvas, center, radius);
  }

  void _drawBackground(Canvas canvas, Offset center, double radius) {
    // Dark disc with subtle radial gradient
    final paint = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xFF1C3828), Color(0xFF0B1D12)],
        stops: [0.0, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius - 1, paint);
  }

  void _drawRings(Canvas canvas, Offset center, double radius) {
    // Outer border
    canvas.drawCircle(
      center,
      radius - 1,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    // Inner guide ring
    canvas.drawCircle(
      center,
      radius - 26,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.05)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  void _drawTicks(Canvas canvas, Offset center, double radius) {
    for (int i = 0; i < 360; i += 5) {
      final angle = i * pi / 180 - pi / 2;
      final isMajor = i % 45 == 0;
      final isMid = i % 15 == 0;
      final len = isMajor
          ? 14.0
          : isMid
          ? 9.0
          : 5.0;
      final alpha = isMajor
          ? 0.85
          : isMid
          ? 0.55
          : 0.25;
      final sw = isMajor ? 2.0 : 1.2;

      final outer = radius - 3;
      final inner = outer - len;
      canvas.drawLine(
        center + Offset(cos(angle) * inner, sin(angle) * inner),
        center + Offset(cos(angle) * outer, sin(angle) * outer),
        Paint()
          ..color = Colors.white.withValues(alpha: alpha)
          ..strokeWidth = sw
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _drawCardinalLabels(Canvas canvas, Offset center, double radius) {
    const labelR = 0.77; // fraction of radius
    _label(
      canvas,
      center,
      radius * labelR,
      compassLabel(langCode, 'N'),
      -pi / 2,
      _kRed,
      15,
      FontWeight.w800,
    );
    _label(
      canvas,
      center,
      radius * labelR,
      compassLabel(langCode, 'S'),
      pi / 2,
      Colors.white70,
      13,
      FontWeight.w600,
    );
    _label(
      canvas,
      center,
      radius * labelR,
      compassLabel(langCode, 'E'),
      0,
      Colors.white70,
      13,
      FontWeight.w600,
    );
    _label(
      canvas,
      center,
      radius * labelR,
      compassLabel(langCode, 'W'),
      pi,
      Colors.white70,
      13,
      FontWeight.w600,
    );
    _label(
      canvas,
      center,
      radius * 0.76,
      compassLabel(langCode, 'NE'),
      -pi / 4,
      Colors.white38,
      9,
      FontWeight.w500,
    );
    _label(
      canvas,
      center,
      radius * 0.76,
      compassLabel(langCode, 'SE'),
      pi / 4,
      Colors.white38,
      9,
      FontWeight.w500,
    );
    _label(
      canvas,
      center,
      radius * 0.76,
      compassLabel(langCode, 'SW'),
      3 * pi / 4,
      Colors.white38,
      9,
      FontWeight.w500,
    );
    _label(
      canvas,
      center,
      radius * 0.76,
      compassLabel(langCode, 'NW'),
      -3 * pi / 4,
      Colors.white38,
      9,
      FontWeight.w500,
    );
  }

  void _label(
    Canvas canvas,
    Offset center,
    double dist,
    String text,
    double angle,
    Color color,
    double fontSize,
    FontWeight weight,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: fontSize, fontWeight: weight),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final pos = center + Offset(cos(angle) * dist, sin(angle) * dist);
    tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
  }

  void _drawNorthNeedle(Canvas canvas, Offset center, double length) {
    const angle = -pi / 2;
    final tip = center + Offset(cos(angle) * length, sin(angle) * length);
    final tail =
        center + Offset(cos(angle + pi) * length, sin(angle + pi) * length);
    final lv = Offset(cos(angle + pi / 2) * 9, sin(angle + pi / 2) * 9);
    final rv = Offset(cos(angle - pi / 2) * 9, sin(angle - pi / 2) * 9);

    // Red north half
    final nPath = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(center.dx + lv.dx, center.dy + lv.dy)
      ..lineTo(center.dx, center.dy)
      ..lineTo(center.dx + rv.dx, center.dy + rv.dy)
      ..close();
    canvas.drawPath(nPath, Paint()..color = _kRed);
    canvas.drawPath(
      nPath,
      Paint()
        ..color = Colors.black26
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5,
    );

    // White south half
    final sPath = Path()
      ..moveTo(tail.dx, tail.dy)
      ..lineTo(center.dx + lv.dx, center.dy + lv.dy)
      ..lineTo(center.dx, center.dy)
      ..lineTo(center.dx + rv.dx, center.dy + rv.dy)
      ..close();
    canvas.drawPath(
      sPath,
      Paint()..color = Colors.white.withValues(alpha: 0.25),
    );
  }

  void _drawQiblaLine(Canvas canvas, Offset center, double radius) {
    final angle = qiblaBearing * pi / 180 - pi / 2;
    final endPos =
        center + Offset(cos(angle) * (radius - 28), sin(angle) * (radius - 28));

    // Subtle glow line
    canvas.drawLine(
      center,
      endPos,
      Paint()
        ..color = (isAligned ? _kGreenBright : _kGreen).withValues(alpha: 0.25)
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    // Main line
    canvas.drawLine(
      center,
      endPos,
      Paint()
        ..color = (isAligned ? _kGreenBright : _kGreen).withValues(alpha: 0.80)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawQiblaMarker(Canvas canvas, Offset center, double radius) {
    final angle = qiblaBearing * pi / 180 - pi / 2;
    final markerPos =
        center + Offset(cos(angle) * (radius - 18), sin(angle) * (radius - 18));
    final green = isAligned ? _kGreenBright : _kGreen;

    // Outer glow (animated)
    if (isAligned) {
      canvas.drawCircle(
        markerPos,
        17 + 4 * glowValue,
        Paint()
          ..color = green.withValues(alpha: 0.15 + 0.15 * glowValue)
          ..style = PaintingStyle.fill,
      );
    }

    // Outer ring
    canvas.drawCircle(
      markerPos,
      15,
      Paint()
        ..color = green.withValues(alpha: isAligned ? 0.35 : 0.20)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      markerPos,
      15,
      Paint()
        ..color = green
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // Kaaba emoji
    final tp = TextPainter(
      text: const TextSpan(text: '🕋', style: TextStyle(fontSize: 15)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, markerPos - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_CompassPainter old) =>
      old.qiblaBearing != qiblaBearing ||
      old.isAligned != isAligned ||
      old.glowValue != glowValue ||
      old.langCode != langCode;
}
