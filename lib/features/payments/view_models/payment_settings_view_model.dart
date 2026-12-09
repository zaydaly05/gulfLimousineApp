import 'package:flutter/foundation.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/mvvm/view_model.dart';
import '../../../core/services/app_config_service.dart';
import '../../../data/payment_repository.dart';
import '../utils/payment_validation.dart';

/// Where manual transfers go, as saved.
typedef TransferDetails = ({
  String instapay,
  String walletNumber,
  String walletName,
});

/// Admin: which payment methods are on, and where manual transfers go.
class PaymentSettingsViewModel extends ViewModel {
  PaymentSettingsViewModel({
    PaymentRepository? repository,
    VoidCallback? onSaved,
  }) : _repository = repository ?? PaymentRepository.instance,
       _onSaved = onSaved ?? AppConfigService.instance.refresh;

  final PaymentRepository _repository;
  final VoidCallback _onSaved;

  List<String> get methodKeys => AppConfig.methodKeys;
  final Map<String, bool> _enabled = {
    for (final k in AppConfig.methodKeys) k: true,
  };

  bool isEnabled(String key) => _enabled[key] ?? false;
  bool get anyEnabled => _enabled.values.any((on) => on);

  void setEnabled(String key, bool on) {
    _enabled[key] = on;
    notifyListeners();
  }

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  /// Reads the settings and returns the transfer details for the form, or
  /// null (with [error] set) when they could not be read.
  Future<TransferDetails?> load() async {
    try {
      final data = await _repository.loadSettings();
      final methods = data['methods'] is Map ? data['methods'] as Map : {};
      for (final k in AppConfig.methodKeys) {
        _enabled[k] = methods[k] != false;
      }
      _isLoading = false;
      notifyListeners();
      return (
        instapay: data['instapayAddress']?.toString() ?? '',
        walletNumber: data['walletNumber']?.toString() ?? '',
        walletName: data['walletName']?.toString() ?? '',
      );
    } catch (e) {
      _error = '${tr('couldNotLoadSettings')} ${friendlyError(e)}';
      notifyListeners();
      return null;
    }
  }

  Future<void> save({
    required String instapay,
    required String walletNumber,
    required String walletName,
  }) => runBusy(() async {
    final wallet = walletNumber.trim();
    await _repository.saveSettings({
      'methods': {..._enabled},
      'instapayAddress': instapay.trim(),
      'walletNumber': wallet.isEmpty ? '' : normalizeEgyptianMobile(wallet),
      'walletName': walletName.trim(),
    });
    _onSaved();
  });
}
