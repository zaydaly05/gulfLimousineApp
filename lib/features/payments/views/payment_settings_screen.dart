import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/utils/safe_insets.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/dark_form_fields.dart';
import '../utils/payment_validation.dart';
import '../view_models/payment_settings_view_model.dart';

/// Admin: switch each payment method on or off and set where manual
/// transfers go. Saved to `config/payments`; checkout hides switched-off
/// methods and payments_server refuses them.
class PaymentSettingsScreen extends StatefulWidget {
  const PaymentSettingsScreen({super.key});

  @override
  State<PaymentSettingsScreen> createState() => _PaymentSettingsScreenState();
}

class _PaymentSettingsScreenState extends State<PaymentSettingsScreen> {
  // Title and subtitle are translation keys.
  static const _labels = <String, (String, String, IconData)>{
    'card': ('card', 'onlineViaPaymob', Icons.credit_card),
    'walletOnline': ('walletInstant', 'onlineViaPaymob', Icons.bolt),
    'walletTransfer': (
      'walletTransfer',
      'walletTransferHint',
      Icons.account_balance_wallet,
    ),
    'instapay': ('instapay', 'instapayAdminHint', Icons.phone_android),
    'cash': ('cashPickup', 'cashCollectedHint', Icons.money),
  };

  final _vm = PaymentSettingsViewModel();
  final _formKey = GlobalKey<FormState>();
  final _instapay = TextEditingController();
  final _wallet = TextEditingController();
  final _walletName = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _vm.dispose();
    _instapay.dispose();
    _wallet.dispose();
    _walletName.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final details = await _vm.load();
    if (details == null || !mounted) return;
    _instapay.text = details.instapay;
    _wallet.text = details.walletNumber;
    _walletName.text = details.walletName;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    if (!_vm.anyEnabled) {
      messenger.showInfo(tr('keepAtLeastOnePayment'));
      return;
    }
    try {
      await _vm.save(
        instapay: _instapay.text,
        walletNumber: _wallet.text,
        walletName: _walletName.text,
      );
      messenger.showInfo(tr('paymentSettingsSaved'));
    } catch (e) {
      messenger.showError(e);
    }
  }

  InputDecoration _decoration(String label, {String? hint}) => InputDecoration(
    labelText: label,
    hintText: hint,
    labelStyle: const TextStyle(color: Colors.white70),
    errorStyle: darkErrorStyle,
    hintStyle: const TextStyle(color: Colors.white38),
    enabledBorder: OutlineInputBorder(
      borderSide: BorderSide(color: Colors.grey.shade700),
    ),
    focusedBorder: const OutlineInputBorder(
      borderSide: BorderSide(color: Colors.orange),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(tr('paymentMethods')),
      ),
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => _vm.error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    _vm.error!,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              )
            : _vm.isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Colors.orange),
              )
            : Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(16).withSafeBottom(context),
                  // Not a lazy list: a field scrolled out of view must still be
                  // validated on save.
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: cascadeIn([
                      Text(
                        tr('customersOnlySeeTheMethods'),
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 12),
                      for (final key in _vm.methodKeys)
                        Card(
                          color: Colors.grey.shade900,
                          margin: const EdgeInsets.only(bottom: 8),
                          child: SwitchListTile(
                            value: _vm.isEnabled(key),
                            onChanged: (on) => _vm.setEnabled(key, on),
                            activeThumbColor: Colors.orange,
                            secondary: Icon(
                              _labels[key]!.$3,
                              color: Colors.orange,
                            ),
                            title: Text(
                              tr(_labels[key]!.$1),
                              style: const TextStyle(color: Colors.white),
                            ),
                            subtitle: Text(
                              tr(_labels[key]!.$2),
                              style: TextStyle(color: Colors.grey.shade400),
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                      Text(
                        tr('whereManualTransfersGo'),
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _instapay,
                        style: const TextStyle(color: Colors.white),
                        decoration: _decoration(
                          tr('instapayAddress'),
                          hint: tr('nameInstapay'),
                        ),
                        validator: (v) {
                          final value = (v ?? '').trim();
                          if (value.isEmpty) {
                            return _vm.isEnabled('instapay')
                                ? tr('neededInstapayOn')
                                : null;
                          }
                          return isValidInstapayAddress(value)
                              ? null
                              : tr('enterValidInstapay');
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _wallet,
                        keyboardType: TextInputType.phone,
                        inputFormatters: const [WesternDigitsFormatter()],
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(color: Colors.white),
                        decoration: _decoration(
                          tr('walletNumber'),
                          hint: tr('t01xxxxxxxxx'),
                        ),
                        validator: (v) {
                          final value = (v ?? '').trim();
                          if (value.isEmpty) {
                            return _vm.isEnabled('walletTransfer')
                                ? tr('neededWalletOn')
                                : null;
                          }
                          return normalizeEgyptianMobile(value) == null
                              ? tr('enterEgyptianMobile')
                              : null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _walletName,
                        style: const TextStyle(color: Colors.white),
                        decoration: _decoration(tr('walletNameOptional')),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _vm.isBusy ? null : _save,
                        child: _vm.isBusy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : Text(tr('save')),
                      ),
                    ]),
                  ),
                ),
              ),
      ),
    );
  }
}
