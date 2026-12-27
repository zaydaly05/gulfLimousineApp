import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/image_decode.dart';
import '../../../core/utils/validators.dart';

/// Orange icon + bold title above a profile section.
class ProfileSectionHeader extends StatelessWidget {
  const ProfileSectionHeader(this.icon, this.title, {super.key});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.orange),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }
}

/// A document photo (ID, licence): the newly picked bytes, else the saved
/// image, else an "add photo" placeholder. Tapping picks a new one.
class DocumentPhotoTile extends StatelessWidget {
  const DocumentPhotoTile({
    super.key,
    required this.label,
    required this.localFile,
    required this.remoteUrl,
    required this.onTap,
  });

  final String label;
  final Uint8List? localFile;
  final String? remoteUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final localFile = this.localFile;
    final remoteUrl = this.remoteUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Semantics(
          button: true,
          label: label,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              height: 120,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade400),
              ),
              child: localFile != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        localFile,
                        fit: BoxFit.cover,
                        excludeFromSemantics: true,
                      ),
                    )
                  : (remoteUrl != null && remoteUrl.isNotEmpty)
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      // Inside a labelled button; no separate image node.
                      child: ExcludeSemantics(
                        child: CachedNetworkImage(
                          imageUrl: remoteUrl,
                          memCacheWidth: screenDecodeWidth(context),
                          fit: BoxFit.cover,
                          placeholder: (context, url) =>
                              const Center(child: CircularProgressIndicator()),
                          // Without this a failed load spins forever.
                          errorWidget: (context, url, error) => const Center(
                            child: Icon(Icons.broken_image, color: Colors.grey),
                          ),
                        ),
                      ),
                    )
                  : const Center(
                      child: Icon(Icons.add_a_photo, color: Colors.grey),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Outlined text field with the profile form's spacing.
class ProfileTextField extends StatelessWidget {
  const ProfileTextField(
    this.label,
    this.controller, {
    super.key,
    this.enabled = true,
    this.ltr = false,
    this.keyboardType,
    this.validator,
  });

  final String label;
  final TextEditingController controller;
  final bool enabled;

  /// Emails, phone and ID numbers read left to right in Arabic too.
  final bool ltr;
  final TextInputType? keyboardType;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        inputFormatters: ltr ? const [WesternDigitsFormatter()] : null,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        validator: validator,
        // Emails, phone and ID numbers read left to right in Arabic too.
        textDirection: ltr ? TextDirection.ltr : null,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
