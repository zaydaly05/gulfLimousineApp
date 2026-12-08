import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/utils/safe_insets.dart';
import '../view_models/condition_video_view_model.dart';

enum ConditionCaptureMode { pickup, returnMode }

class CarConditionCaptureScreen extends StatefulWidget {
  final String bookingId;
  final ConditionCaptureMode mode;

  const CarConditionCaptureScreen({
    super.key,
    required this.bookingId,
    required this.mode,
  });

  @override
  State<CarConditionCaptureScreen> createState() =>
      _CarConditionCaptureScreenState();
}

class _CarConditionCaptureScreenState extends State<CarConditionCaptureScreen> {
  final _picker = ImagePicker();
  late final _vm = ConditionVideoViewModel(
    widget.bookingId,
    isPickup: _isPickup,
  );

  /// UI only: plays back the chosen video.
  VideoPlayerController? _videoController;

  bool get _isPickup => widget.mode == ConditionCaptureMode.pickup;

  String get _title =>
      _isPickup ? tr('recordConditionPickup') : tr('recordConditionReturn');

  @override
  void dispose() {
    _vm.dispose();
    unawaited(_videoController?.dispose());
    super.dispose();
  }

  Future<void> _captureVideo(ImageSource source) async {
    _vm.error = null;
    final video = await _picker.pickVideo(
      source: source,
      maxDuration: const Duration(minutes: 2),
    );

    if (video == null || !mounted) return;

    final file = File(video.path);
    final controller = VideoPlayerController.file(file);
    try {
      await controller.initialize();
    } catch (e) {
      await controller.dispose();
      _vm.error = '${tr('couldNotOpenVideo')} ${friendlyError(e)}';
      return;
    }
    if (!mounted) {
      await controller.dispose();
      return;
    }

    unawaited(_videoController?.dispose());
    _videoController = controller;
    _vm.video = file;
  }

  void _showCaptureOptions() {
    unawaited(
      showModalBottomSheet(
        context: context,
        builder: (sheetContext) => SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.videocam),
                title: Text(tr('recordVideo')),
                onTap: () {
                  Navigator.pop(sheetContext);
                  unawaited(_captureVideo(ImageSource.camera));
                },
              ),
              ListTile(
                leading: const Icon(Icons.video_library),
                title: Text(tr('chooseFromGallery')),
                onTap: () {
                  Navigator.pop(sheetContext);
                  unawaited(_captureVideo(ImageSource.gallery));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (await _vm.submit() && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(_title)),
        body: SingleChildScrollView(
          padding: EdgeInsets.all(16).withSafeBottom(context),
          child: EntranceCascade(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr('pleaseRecordAVideoAround'),
                style: TextStyle(color: Colors.grey.shade700),
              ),
              const SizedBox(height: 16),
              Semantics(
                button: true,
                label: tr('recordOrSelectVideo'),
                child: GestureDetector(
                  onTap: _vm.isBusy ? null : _showCaptureOptions,
                  child: Container(
                    height: 300,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade400),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child:
                        _videoController != null &&
                            _videoController!.value.isInitialized
                        ? Stack(
                            alignment: Alignment.center,
                            children: [
                              AspectRatio(
                                aspectRatio:
                                    _videoController!.value.aspectRatio,
                                child: VideoPlayer(_videoController!),
                              ),
                              IconButton(
                                tooltip: _videoController!.value.isPlaying
                                    ? tr('pause')
                                    : tr('play'),
                                icon: Icon(
                                  _videoController!.value.isPlaying
                                      ? Icons.pause
                                      : Icons.play_arrow,
                                  size: 50,
                                  color: Colors.white,
                                ),
                                onPressed: () {
                                  setState(() {
                                    unawaited(
                                      _videoController!.value.isPlaying
                                          ? _videoController!.pause()
                                          : _videoController!.play(),
                                    );
                                  });
                                },
                              ),
                            ],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.videocam,
                                size: 64,
                                color: Colors.grey.shade500,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                tr('tapToRecordOrSelect'),
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              if (_vm.error != null) ...[
                Text(_vm.error!, style: const TextStyle(color: Colors.red)),
                const SizedBox(height: 12),
              ],
              ElevatedButton.icon(
                onPressed: _vm.isBusy ? null : _submit,
                icon: _vm.isBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cloud_upload),
                label: Text(tr('submitVideo')),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
