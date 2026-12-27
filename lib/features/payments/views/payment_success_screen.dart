import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/check_mark.dart';
import '../../../core/motion/motion.dart';
import '../../../core/motion/page_transitions.dart';
import '../../../core/theme/app_theme.dart';
import '../../home/views/dashboard_screen.dart';

/// The end of a payment. [celebrate] is for confirmed payments (card,
/// cash): the check draws itself and a firmer haptic lands. Pending
/// transfers and ticket payments get the calm variant: a static check and
/// a light tick.
class PaymentSuccessScreen extends StatefulWidget {
  final String? title;
  final String? message;
  final bool celebrate;

  const PaymentSuccessScreen({
    super.key,
    this.title,
    this.message,
    this.celebrate = false,
  });

  @override
  State<PaymentSuccessScreen> createState() => _PaymentSuccessScreenState();
}

class _PaymentSuccessScreenState extends State<PaymentSuccessScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(widget.celebrate ? Haptics.success() : Haptics.selection());
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.title;
    final message = widget.message;
    final textDuration = widget.celebrate
        ? MotionTokens.signature
        : MotionTokens.medium;
    return Scaffold(
      backgroundColor: AppTheme.accent,
      body: Stack(
        children: [
          // Behind the text, so it stays readable.
          if (widget.celebrate)
            const Positioned.fill(
              child: Confetti(
                colors: [Colors.white, Colors.black, Color(0xFFFFE2B0)],
                origin: Alignment(0, -0.35),
              ),
            ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _badge(),
                    const SizedBox(height: 30),
                    // Black on orange: white fell below 4.5:1 here.
                    FadeSlideIn(
                      index: 1,
                      duration: textDuration,
                      child: Text(
                        title ?? tr('paymentSuccessful'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    FadeSlideIn(
                      index: 2,
                      duration: textDuration,
                      child: Text(
                        message ?? tr('thanksBooked'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          // Orange text on white is under 3:1; black reads.
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pushAndRemoveUntil(
                            context,
                            fadeThroughRoute((_) => const DashboardScreen()),
                            (route) => false,
                          );
                        },
                        child: Text(
                          tr('continueToDashboard'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The check in its white circle; rings of light spread from it when the
  /// payment is confirmed.
  Widget _badge() {
    final badge = Container(
      height: 120,
      width: 120,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: AnimatedCheckMark(
        size: 84,
        color: AppTheme.accent,
        animate: widget.celebrate,
      ),
    );
    if (!widget.celebrate) return badge;
    return PulseHalo(
      color: Colors.white,
      radius: 60,
      pulses: 2,
      spread: 60,
      child: badge,
    );
  }
}
