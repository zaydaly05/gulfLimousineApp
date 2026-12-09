import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/utils/navigation.dart';
import '../models/app_user.dart';
import '../views/edit_user_screen.dart';

/// One user in the admin list: name, sign-in method, details and actions.
class UserCard extends StatelessWidget {
  const UserCard({super.key, required this.user, required this.onDelete});

  final AppUser user;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final createdAt = user.createdAt;
    final formattedDate = createdAt != null
        ? DateFormat('yyyy-MM-dd HH:mm').format(createdAt)
        : 'N/A';
    final isGoogle = user.isGoogle;
    final providerColor = isGoogle ? Colors.lightBlueAccent : Colors.orange;

    return Card(
      color: Colors.grey.shade900,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(bottom: 16),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        leading: CircleAvatar(
          backgroundColor: Colors.orange.withValues(alpha: 0.15),
          child: Icon(
            isGoogle ? Icons.g_mobiledata : Icons.person,
            color: Colors.orange,
            size: isGoogle ? 30 : 24,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                user.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: (isGoogle ? Colors.blue : Colors.orange).withValues(
                  alpha: 0.15,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                isGoogle ? 'Google' : tr('email'),
                style: TextStyle(
                  color: providerColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        // Actions sit under the details (as on Manage Bookings), so the
        // details get the card's full width.
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr(
                  'roleCreated',
                  args: {
                    't': context.t('email'),
                    'useremail': ltr(user.email),
                    't2': context.t('phone'),
                    'v3': ltr(user.phone),
                    'userrole': roleLabel(user.role),
                    'formattedDate': ltr(formattedDate),
                  },
                ),
                style: TextStyle(color: Colors.grey.shade400, height: 1.4),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: context.t('edit'),
                    icon: const Icon(Icons.edit, color: Colors.blue),
                    onPressed: () => openPage(
                      context,
                      EditUserScreen(userId: user.id, userData: user.data),
                    ),
                  ),
                  IconButton(
                    tooltip: context.t('delete'),
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: onDelete,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
