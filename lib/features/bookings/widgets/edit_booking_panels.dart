import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';

/// Dark rounded box with an orange icon + bold title, used for the admin
/// booking editor's info panels.
class AdminPanelBox extends StatelessWidget {
  const AdminPanelBox({
    super.key,
    required this.icon,
    required this.title,
    required this.children,
    this.background,
    this.borderColor,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;
  final Color? background;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background ?? Colors.grey.shade900,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor ?? Colors.grey.shade700),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.orange, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

/// Remote engine kill-switch status with its toggle.
class ImmobilizerPanel extends StatelessWidget {
  const ImmobilizerPanel({
    super.key,
    required this.immobilized,
    required this.onChanged,
  });

  final bool immobilized;

  /// Null while a toggle is in flight (disables the switch).
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return AdminPanelBox(
      icon: Icons.security,
      title: tr('securityAntiTheft'),
      background: immobilized ? Colors.red.shade900 : Colors.grey.shade900,
      borderColor: immobilized ? Colors.red : Colors.grey.shade700,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    immobilized
                        ? tr('vehicleImmobilized')
                        : tr('vehicleActive'),
                    style: TextStyle(
                      color: immobilized ? Colors.red : Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    tr('remoteEngineKillSwitchStatus'),
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            Switch(
              value: immobilized,
              onChanged: onChanged,
              activeThumbColor: Colors.red,
            ),
          ],
        ),
      ],
    );
  }
}

/// How the booking was paid and its transaction reference, if any.
class PaymentInfoPanel extends StatelessWidget {
  const PaymentInfoPanel({
    super.key,
    required this.method,
    required this.reference,
  });

  final String method;
  final String reference;

  @override
  Widget build(BuildContext context) {
    return AdminPanelBox(
      icon: Icons.payment,
      title: tr('paymentInformation'),
      children: [
        _InfoRow(tr('method'), paymentMethodLabel(method)),
        if (reference.isNotEmpty) ...[
          const SizedBox(height: 8),
          _InfoRow(tr('referenceTxn'), reference, color: Colors.orange),
        ],
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value, {this.color = Colors.white70});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        Text(
          value,
          style: TextStyle(color: color, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

/// Full-width outlined button with an orange leading icon, used for the
/// editor's date and location pickers.
class PickerButton extends StatelessWidget {
  const PickerButton({
    super.key,
    required this.icon,
    required this.text,
    required this.onTap,
  });

  final IconData icon;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: BorderSide(color: Colors.grey.shade700),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        ),
        onPressed: onTap,
        child: Row(
          children: [
            Icon(icon, size: 18, color: Colors.orange),
            const SizedBox(width: 10),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
  }
}
