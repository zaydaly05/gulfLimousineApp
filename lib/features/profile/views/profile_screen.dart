import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/auth_repository.dart';
import '../../../data/user_repository.dart';
import '../../../core/l10n/locale_service.dart';
import '../../auth/services/auth_navigation.dart';
import '../../../core/services/cloudinary_service.dart';
import '../services/user_profile_service.dart';
import '../../../core/utils/image_decode.dart';
import '../../../core/utils/safe_insets.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/biometric_settings_tile.dart';
import '../../../core/widgets/language_picker.dart';
import '../widgets/account_security_card.dart';
import '../widgets/profile_fields.dart';
import '../../../core/motion/motion.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final nationalIdController = TextEditingController();

  // Picked images are kept as bytes (not dart:io File) so this screen also
  // works in the web build.
  Uint8List? _profileImage;
  String? _profileImageUrl;

  Uint8List? _nationalIdImage;
  String? _nationalIdImageUrl;
  Uint8List? _licenseIdImage;
  String? _licenseIdImageUrl;

  final ImagePicker _picker = ImagePicker();
  final _cloudinary = CloudinaryService();

  final _auth = AuthRepository.instance;

  bool _isLoading = true;
  bool _saving = false;
  final _biometricKey = GlobalKey<BiometricSettingsTileState>();

  @override
  void initState() {
    super.initState();
    unawaited(_loadUserData());
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    nationalIdController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    final user = _auth.currentUser;
    if (user == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    final DocumentSnapshot<Map<String, dynamic>> doc;
    try {
      doc = await UserRepository.instance.getProfile(user.uid);
    } catch (e) {
      debugPrint('Could not load profile: $e');
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    if (doc.exists) {
      final data = doc.data()!;
      nameController.text = data['name'] ?? '';
      emailController.text = data['email'] ?? user.email ?? '';
      phoneController.text = data['phone'] ?? data['phone_number'] ?? '';
      nationalIdController.text = data['national_id'] ?? '';
      _profileImageUrl = data['profile_image_url']?.toString();
      _nationalIdImageUrl = data['national_id_url']?.toString();
      _licenseIdImageUrl = data['license_id_url']?.toString();
    }

    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _pickImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: Text(context.t('takePhoto')),
                onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: Text(context.t('chooseGallery')),
                onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
              ),
            ],
          ),
        );
      },
    );
    // Close the sheet first, then open the picker: popping afterwards could
    // close the wrong route if the sheet was dismissed meanwhile.
    if (source == null) return;
    final XFile? image = await _picker.pickImage(source: source);
    if (image == null) return;
    final bytes = await image.readAsBytes();
    if (mounted) setState(() => _profileImage = bytes);
  }

  /// Uploads a newly picked image, if any, and records its URL and
  /// Cloudinary id in [updates]. Returns the URL, or null when nothing
  /// was picked or the upload returned nothing.
  Future<String?> _uploadInto(
    Map<String, dynamic> updates,
    Uint8List? bytes, {
    required String filename,
    required String urlField,
    required String idField,
  }) async {
    if (bytes == null) return null;
    final uploaded = await _cloudinary.uploadBytes(bytes, filename: filename);
    if (uploaded == null) return null;
    updates[urlField] = uploaded['secure_url'];
    updates[idField] = uploaded['public_id'];
    return uploaded['secure_url'] as String?;
  }

  Future<void> _saveProfile() async {
    final user = _auth.currentUser;
    if (user == null) return;

    setState(() => _saving = true);
    try {
      final updates = <String, dynamic>{
        'name': nameController.text.trim(),
        'phone': phoneController.text.trim(),
        'phone_number': phoneController.text.trim(),
        'national_id': nationalIdController.text.trim(),
      };

      final profileUrl = await _uploadInto(
        updates,
        _profileImage,
        filename: 'profile_${user.uid}.jpg',
        urlField: 'profile_image_url',
        idField: 'profile_public_id',
      );
      if (profileUrl != null) _profileImageUrl = profileUrl;
      await _uploadInto(
        updates,
        _nationalIdImage,
        filename: 'national_id_${user.uid}.jpg',
        urlField: 'national_id_url',
        idField: 'national_id_public_id',
      );
      await _uploadInto(
        updates,
        _licenseIdImage,
        filename: 'license_id_${user.uid}.jpg',
        urlField: 'license_id_url',
        idField: 'license_id_public_id',
      );

      await UserProfileService.update(user.uid, updates);
      final biometricOk = await _biometricKey.currentState?.commit() ?? true;

      if (!mounted) return;
      if (!biometricOk) {
        ScaffoldMessenger.of(context)
            .showError(context.t('profileSavedBioFailed'));
        return;
      }

      ScaffoldMessenger.of(context).showSuccess(context.t('changesSaved'));
      await AuthNavigation.goToRoleHome(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showError(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    ImageProvider? avatar;
    if (_profileImage != null) {
      avatar = MemoryImage(_profileImage!);
    } else if (_profileImageUrl != null && _profileImageUrl!.isNotEmpty) {
      // Avatar is 100 px across (radius 50).
      avatar = ResizeImage(
        CachedNetworkImageProvider(_profileImageUrl!),
        width: decodeWidth(context, 100),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('myProfile')),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.black,
        actions: const [
          LanguageToggleButton(
            dark: true,
            showText: false,
            iconColor: Colors.black,
          ),
          SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadUserData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(20).withSafeBottom(context),
          child: EntranceCascade(
            children: [
              Semantics(
                button: true,
                label: context.t('tapChangePhoto'),
                child: GestureDetector(
                  onTap: _pickImage,
                  child: CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.orange,
                    backgroundImage: avatar,
                    child: avatar == null
                        ? const Icon(
                            Icons.person,
                            size: 60,
                            color: Colors.black,
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.t('tapChangePhoto'),
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
              const SizedBox(height: 20),
              ProfileTextField(context.t('fullName'), nameController),
              ProfileTextField(
                context.t('email'),
                emailController,
                enabled: false,
                ltr: true,
              ),
              ProfileTextField(context.t('phone'), phoneController, ltr: true),
              ProfileTextField(
                tr('nationalId'),
                nationalIdController,
                ltr: true,
              ),

              const SizedBox(height: 24),
              ProfileSectionHeader(Icons.security, tr('securityPrivacy')),
              const SizedBox(height: 12),
              AccountSecurityCard(biometricKey: _biometricKey),

              const SizedBox(height: 24),
              ProfileSectionHeader(
                Icons.document_scanner,
                tr('verificationDocuments'),
              ),
              const SizedBox(height: 12),
              DocumentPhotoTile(
                label: tr('nationalIdPhoto'),
                localFile: _nationalIdImage,
                remoteUrl: _nationalIdImageUrl,
                onTap: () => _pickImageForField(true),
              ),
              const SizedBox(height: 14),
              DocumentPhotoTile(
                label: tr('driverLicensePhoto'),
                localFile: _licenseIdImage,
                remoteUrl: _licenseIdImageUrl,
                onTap: () => _pickImageForField(false),
              ),
              const SizedBox(height: 24),
              ProfileSectionHeader(Icons.language, tr('regionalSettings')),
              const SizedBox(height: 12),
              const LanguagePicker(),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _saving ? null : _saveProfile,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                      : Text(context.t('saveChanges')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImageForField(bool isNationalId) async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;
    final bytes = await image.readAsBytes();
    if (!mounted) return;
    setState(() {
      if (isNationalId) {
        _nationalIdImage = bytes;
      } else {
        _licenseIdImage = bytes;
      }
    });
  }
}
