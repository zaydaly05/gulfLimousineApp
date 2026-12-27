import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_feedback.dart';
import '../view_models/review_booking_view_model.dart';

class ReviewBookingScreen extends StatefulWidget {
  final String bookingId;
  final Map<String, dynamic> bookingData;

  const ReviewBookingScreen({
    super.key,
    required this.bookingId,
    required this.bookingData,
  });

  @override
  State<ReviewBookingScreen> createState() => _ReviewBookingScreenState();
}

class _ReviewBookingScreenState extends State<ReviewBookingScreen> {
  late final _vm = ReviewBookingViewModel(widget.bookingId, widget.bookingData);
  final _comment = TextEditingController();

  @override
  void dispose() {
    _vm.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    try {
      await _vm.submit(_comment.text);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showInfo(tr('thanksForYourReview'));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final car =
        (widget.bookingData['carName'] ??
                widget.bookingData['car_name'] ??
                tr('carFallback'))
            .toString();

    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(tr('rateYourTrip'))),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: cascadeIn([
              Text(
                car,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(tr('howWasYourExperience')),
              const SizedBox(height: 8),
              Row(
                children: List.generate(5, (i) {
                  final star = i + 1;
                  return IconButton(
                    tooltip: tr('starsCount', args: {'n': '$star'}),
                    onPressed: () => _vm.rating = star,
                    icon: Icon(
                      star <= _vm.rating ? Icons.star : Icons.star_border,
                      color: AppTheme.accent,
                      size: 36,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _comment,
                maxLines: 4,
                maxLength: 500,
                decoration: InputDecoration(
                  labelText: tr('commentOptional'),
                  border: OutlineInputBorder(),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _vm.isBusy ? null : _submit,
                  child: _vm.isBusy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tr('submitReview')),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
