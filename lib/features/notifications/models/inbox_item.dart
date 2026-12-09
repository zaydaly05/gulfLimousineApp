import '../../../core/l10n/notification_text.dart';

/// One notification in the user's inbox, in their language.
class InboxItem {
  InboxItem(this.id, Map<String, dynamic> data)
    : read = data['read'] == true,
      _text = notificationText(data);

  final String id;
  final bool read;
  final (String, String) _text;

  String get title => _text.$1;
  String get body => _text.$2;
}
