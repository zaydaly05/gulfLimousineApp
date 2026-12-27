import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/utils/image_decode.dart';
import '../../../core/utils/safe_insets.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/biometric_settings_tile.dart';
import '../../../core/widgets/language_picker.dart';
import '../../auth/services/auth_navigation.dart';
import '../view_models/profile_view_model.dart';
import '../widgets/account_security_card.dart';
import '../widgets/profile_fields.dart';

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

  final _vm = ProfileViewModel();
  final _formKey = GlobalKey<FormState>();
  bool _hadPhone = false;
  bool _hadNationalId = false;
  final ImagePicker _picker = ImagePicker();
  final _biometricKey = GlobalKey<BiometricSettingsTileState>();

  @override
  void initState() {
    super.initState();
    unawaited(_loadUserData());
  }

  @override
  void dispose() {
    _vm.dispose();
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    nationalIdController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    final details = await _vm.load();
    if (details == null || !mounted) return;
    nameController.text = details.name;
    emailController.text = details.email;
    phoneController.text = details.phone;
    nationalIdController.text = details.nationalId;
    _hadPhone = details.phone.trim().isNotEmpty;
    _hadNationalId = details.nationalId.trim().isNotEmpty;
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
    _vm.pick(ProfilePhoto.avatar, await image.readAsBytes());
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      // The fields are at the top; Save is at the bottom of a long page.
      ScaffoldMessenger.of(context).showInfo(tr('checkHighlightedFields'));
      return;
    }
    try {
      await _vm.save(
        name: nameController.text,
        phone: phoneController.text,
        nationalId: nationalIdController.text,
      );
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
      if (mounted) ScaffoldMessenger.of(context).showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
    if (_vm.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    ImageProvider? avatar;
    final picked = _vm.pickedOf(ProfilePhoto.avatar);
    final avatarUrl = _vm.urlOf(ProfilePhoto.avatar);
    if (picked != null) {
      avatar = MemoryImage(picked);
    } else if (avatarUrl != null) {
      // Avatar is 100 px across (radius 50).
      avatar = ResizeImage(
        CachedNetworkImageProvider(avatarUrl),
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
          child: Form(
            key: _formKey,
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
                ProfileTextField(
                  context.t('fullName'),
                  nameController,
                  validator: validateName,
                ),
                ProfileTextField(
                  context.t('email'),
                  emailController,
                  enabled: false,
                  ltr: true,
                ),
                ProfileTextField(
                  context.t('phone'),
                  phoneController,
                  ltr: true,
                  keyboardType: TextInputType.phone,
                  // Can't be cleared once saved; older profiles without one
                  // can still save their other changes.
                  validator: (v) => validatePhone(v, required: _hadPhone),
                ),
                ProfileTextField(
                  tr('nationalId'),
                  nationalIdController,
                  ltr: true,
                  validator: (v) =>
                      validateNationalId(v, required: _hadNationalId),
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
                  localFile: _vm.pickedOf(ProfilePhoto.nationalId),
                  remoteUrl: _vm.urlOf(ProfilePhoto.nationalId),
                  onTap: () => _pickImageForField(true),
                ),
                const SizedBox(height: 14),
                DocumentPhotoTile(
                  label: tr('driverLicensePhoto'),
                  localFile: _vm.pickedOf(ProfilePhoto.license),
                  remoteUrl: _vm.urlOf(ProfilePhoto.license),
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
                    onPressed: _vm.isBusy ? null : _saveProfile,
                    child: _vm.isBusy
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
      ),
    );
  }

  Future<void> _pickImageForField(bool isNationalId) async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;
    _vm.pick(
      isNationalId ? ProfilePhoto.nationalId : ProfilePhoto.license,
      await image.readAsBytes(),
    );
  }
}
