import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../app/dependencies.dart';
import '../../services/camera.dart';
import '../../services/document_picker.dart';
import '../../services/secure_image_store.dart';
import '../common/result_layout.dart';
import 'camera_host.dart';
import 'identity_flow_controller.dart';
import 'liveness_step.dart';

/// Flow B: Document (4) > Liveness (5) > [Liveness failed] > Review (6) >
/// Submitted. One route; the body follows the controller's step.
class IdentityFlow extends StatefulWidget {
  const IdentityFlow({super.key});

  static Route<void> route() => MaterialPageRoute<void>(builder: (_) => const IdentityFlow(), fullscreenDialog: true);

  static Future<void> start(BuildContext context) => Navigator.of(context).push(route());

  @override
  State<IdentityFlow> createState() => _IdentityFlowState();
}

class _IdentityFlowState extends State<IdentityFlow> {
  late final IdentityFlowController _c;
  static const _steps = ['Identity document', 'Liveness', 'Review'];

  @override
  void initState() {
    super.initState();
    final deps = AppScope.of(context);
    _c = IdentityFlowController(images: deps.images, account: deps.account);
  }

  @override
  void dispose() {
    // However we leave (close, back, system back, route replaced), any
    // photos not yet submitted are deleted.
    _c.discard();
    _c.dispose();
    super.dispose();
  }

  Future<void> _confirmLeave() async {
    final leave = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(WmSpace.screen, 0, WmSpace.screen, WmSpace.x16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text('Stop verifying?', style: WmType.title.copyWith(color: context.wm.textPrimary)),
              ),
              const SizedBox(height: WmSpace.x8),
              Text(
                'Any photos you took will be deleted from this phone. You can start again any time from Home.',
                style: WmType.body.copyWith(color: context.wm.textSecondary),
              ),
              const SizedBox(height: WmSpace.x24),
              WmButton(label: 'Keep going', onPressed: () => Navigator.pop(context, false)),
              WmButton.text(label: 'Stop and delete photos', onPressed: () => Navigator.pop(context, true)),
            ],
          ),
        ),
      ),
    );
    if (leave == true && mounted) {
      await _c.discard();
      if (mounted) Navigator.of(context).pop();
    }
  }

  void _back() {
    if (_c.step == IdentityStep.submitted) {
      Navigator.of(context).popUntil((r) => r.isFirst);
      return;
    }
    if (!_c.back()) _confirmLeave();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final step = _c.step;
        final title = switch (step) {
          IdentityStep.document => 'Verify identity',
          IdentityStep.liveness || IdentityStep.livenessFailed => 'Selfie check',
          IdentityStep.review => 'Check your photos',
          IdentityStep.submitted => 'Verify identity',
        };
        final showIndicator = step != IdentityStep.submitted && step != IdentityStep.livenessFailed;
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _back();
          },
          child: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              leading: step == IdentityStep.liveness || step == IdentityStep.submitted
                  ? null
                  : WmIconButton(icon: WmIcons.back, semanticLabel: 'Back', onPressed: _back),
              title: Padding(
                padding: EdgeInsets.only(
                  left: step == IdentityStep.liveness || step == IdentityStep.submitted ? WmSpace.screen : 0,
                ),
                child: Text(title),
              ),
              actions: [
                if (step == IdentityStep.liveness)
                  WmIconButton(icon: WmIcons.close, semanticLabel: 'Close verification', onPressed: _confirmLeave),
                const SizedBox(width: WmSpace.x8),
              ],
            ),
            body: SafeArea(
              child: Column(
                children: [
                  if (showIndicator)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(WmSpace.screen, 0, WmSpace.screen, WmSpace.x12),
                      child: StepIndicator(steps: _steps, current: _c.indicatorIndex),
                    ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: WmMotion.of(context),
                      switchInCurve: WmMotion.curve,
                      child: KeyedSubtree(
                        key: ValueKey(step),
                        child: switch (step) {
                          IdentityStep.document => _DocumentStep(c: _c),
                          IdentityStep.liveness => LivenessStep(c: _c),
                          IdentityStep.livenessFailed => LivenessFailedView(c: _c, onLeave: _confirmLeave),
                          IdentityStep.review => _ReviewStep(c: _c),
                          IdentityStep.submitted => _SubmittedView(
                            onDone: () => Navigator.of(context).popUntil((r) => r.isFirst),
                          ),
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Screen 4.
class _DocumentStep extends StatefulWidget {
  const _DocumentStep({required this.c});

  final IdentityFlowController c;

  @override
  State<_DocumentStep> createState() => _DocumentStepState();
}

class _DocumentStepState extends State<_DocumentStep> {
  final _camera = CameraHostController();

  /// The photo just taken or picked, waiting for "Use this photo".
  Uint8List? _pending;
  String? _pendingName;
  bool _pendingIsPdf = false;
  String? _uploadError;
  bool _busy = false;

  Future<void> _capture() async {
    if (_busy) return;
    setState(() => _busy = true);
    final bytes = await _camera.capture();
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (bytes != null) {
        _pending = bytes;
        _pendingIsPdf = false;
        _pendingName = null;
        _uploadError = null;
      }
    });
    if (bytes != null) _announce('Photo taken. Check it is clear, then use it or retake.');
  }

  Future<void> _upload() async {
    final result = await AppScope.of(context).documentPicker.pick();
    if (!mounted) return;
    switch (result) {
      case PickCancelled():
        return;
      case PickRejected(:final message):
        setState(() => _uploadError = message);
        _announce(message);
      case PickedDocument(:final name, :final bytes, :final isPdf):
        setState(() {
          _pending = bytes;
          _pendingName = name;
          _pendingIsPdf = isPdf;
          _uploadError = null;
        });
    }
  }

  void _retake() => setState(() {
    _pending = null;
    _pendingName = null;
  });

  Future<void> _use() async {
    final bytes = _pending;
    if (bytes == null) return;
    setState(() => _busy = true);
    await widget.c.saveDocument(bytes, isPdf: _pendingIsPdf);
    // Drop our plain copy as soon as the encrypted one is written.
    _pending = null;
  }

  void _announce(String msg) => SemanticsService.sendAnnouncement(View.of(context), msg, TextDirection.ltr);

  void _showTips() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(WmSpace.screen, 0, WmSpace.screen, WmSpace.x24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text('Tips for a clear photo', style: WmType.title.copyWith(color: context.wm.textPrimary)),
              ),
              const SizedBox(height: WmSpace.x16),
              const InfoNote(icon: WmIcons.sun, text: 'Use even light. Tilt the document slightly if you see glare.'),
              const SizedBox(height: WmSpace.x12),
              const InfoNote(
                icon: WmIcons.document,
                text: 'Lay it flat on a dark surface with all four corners in view.',
              ),
              const SizedBox(height: WmSpace.x12),
              const InfoNote(
                icon: WmIcons.eye,
                text: 'Hold still until the text is sharp. Your name and photo must be readable.',
              ),
              const SizedBox(height: WmSpace.x12),
              const InfoNote(icon: WmIcons.upload, text: 'No camera? Upload a JPG, PNG or PDF of up to 5 MB.'),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final type = widget.c.docType;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: WmSpace.screen),
            children: [
              SegmentedControl<DocumentType>(
                semanticLabel: 'Document type',
                segments: [for (final t in DocumentType.values) WmSegment(value: t, label: t.label)],
                selected: type,
                onChanged: _pending == null ? widget.c.setDocType : null,
              ),
              const SizedBox(height: WmSpace.x16),
              if (_pending != null)
                _PendingPreview(bytes: _pending!, name: _pendingName, isPdf: _pendingIsPdf)
              else
                CameraHost(
                  lens: CameraLens.back,
                  controller: _camera,
                  purpose: 'We use your camera to photograph your ${type.label.toLowerCase()}.',
                  onUploadInstead: _upload,
                  // Rebuild so the shutter turns on/off with the camera.
                  onReadyChanged: () => setState(() {}),
                  frameBuilder: (context, preview) => Semantics(
                    label: 'Camera preview. ${type.framingHint}.',
                    child: DocumentFrame(aspectRatio: type.aspectRatio, child: preview),
                  ),
                ),
              const SizedBox(height: WmSpace.x12),
              Text(
                _pending == null ? type.framingHint : 'Make sure every detail is sharp and readable',
                textAlign: TextAlign.center,
                style: WmType.body.copyWith(color: c.textPrimary),
              ),
              const SizedBox(height: WmSpace.x8),
              const Wrap(
                alignment: WrapAlignment.center,
                spacing: WmSpace.x8,
                runSpacing: WmSpace.x8,
                children: [
                  StatusChip(label: 'No glare', tone: StatusTone.neutral),
                  StatusChip(label: 'All corners visible', tone: StatusTone.neutral),
                  StatusChip(label: 'In focus', tone: StatusTone.neutral),
                ],
              ),
              if (_uploadError != null) ...[
                const SizedBox(height: WmSpace.x12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _uploadError!,
                    textAlign: TextAlign.center,
                    style: WmType.caption.copyWith(color: c.error),
                  ),
                ),
              ],
              const SizedBox(height: WmSpace.x16),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(WmSpace.screen, 0, WmSpace.screen, WmSpace.x16),
          child: _pending != null
              ? Column(
                  children: [
                    WmButton(label: 'Use this photo', loading: _busy, onPressed: _use),
                    WmButton.text(label: 'Retake', onPressed: _busy ? null : _retake),
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: WmButton.text(label: 'Upload a file', onPressed: _upload, icon: WmIcons.upload),
                      ),
                    ),
                    // Off until there is a camera to take the photo with.
                    _ShutterButton(onPressed: _busy || !_camera.isReady ? null : _capture),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: WmIconButton(icon: WmIcons.info, semanticLabel: 'Photo tips', onPressed: _showTips),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _ShutterButton extends StatelessWidget {
  const _ShutterButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: 'Take photo',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          width: 72,
          height: 72,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: c.textPrimary, width: 3),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: onPressed == null ? c.surfaceMuted : c.primary),
          ),
        ),
      ),
    );
  }
}

class _PendingPreview extends StatelessWidget {
  const _PendingPreview({required this.bytes, required this.name, required this.isPdf});

  final Uint8List bytes;
  final String? name;
  final bool isPdf;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return AspectRatio(
      aspectRatio: 1 / 1.05,
      child: Container(
        decoration: BoxDecoration(color: c.surfaceMuted, borderRadius: WmRadius.cardAll),
        clipBehavior: Clip.antiAlias,
        child: isPdf
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    WmIcon(WmIcons.document, size: 48, color: c.textSecondary),
                    const SizedBox(height: WmSpace.x8),
                    Text(name ?? 'PDF document', style: WmType.body.copyWith(color: c.textPrimary)),
                  ],
                ),
              )
            : Image.memory(bytes, fit: BoxFit.contain, semanticLabel: 'Photo of your document', gaplessPlayback: true),
      ),
    );
  }
}

/// Screen 6.
class _ReviewStep extends StatelessWidget {
  const _ReviewStep({required this.c});

  final IdentityFlowController c;

  @override
  Widget build(BuildContext context) {
    final colors = context.wm;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: WmSpace.screen),
            children: [
              _ReviewRow(
                image: c.document,
                round: false,
                title: c.docType.pageName,
                subtitle: 'Clear and readable',
                onRetake: c.retakeDocument,
              ),
              const SizedBox(height: WmSpace.x12),
              _ReviewRow(
                image: c.selfie,
                round: true,
                title: 'Selfie check',
                subtitle: 'Liveness passed',
                onRetake: c.retakeSelfie,
              ),
              const SizedBox(height: WmSpace.x16),
              WmCheckboxTile(
                value: c.consent,
                onChanged: c.submitting ? null : c.setConsent,
                label: 'I confirm these photos are of me and agree to Wiremit checking them to verify my identity.',
              ),
              const SizedBox(height: WmSpace.x8),
              const InfoNote(
                icon: WmIcons.lock,
                text: 'Your photos are encrypted on this phone and deleted once submitted.',
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(WmSpace.screen, WmSpace.x8, WmSpace.screen, WmSpace.x16),
          child: Column(
            children: [
              if (!c.consent)
                Padding(
                  padding: const EdgeInsets.only(bottom: WmSpace.x8),
                  child: Text(
                    'Tick the box above to submit',
                    style: WmType.caption.copyWith(color: colors.textSecondary),
                  ),
                ),
              WmButton(label: 'Submit', loading: c.submitting, onPressed: c.canSubmit ? c.submit : null),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.image,
    required this.round,
    required this.title,
    required this.subtitle,
    required this.onRetake,
  });

  final StoredImage? image;
  final bool round;
  final String title;
  final String subtitle;
  final VoidCallback onRetake;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return Container(
      padding: const EdgeInsets.all(WmSpace.x12),
      decoration: BoxDecoration(color: c.surfaceMuted, borderRadius: WmRadius.cardAll),
      child: Row(
        children: [
          _Thumb(image: image, round: round),
          const SizedBox(width: WmSpace.x12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: WmType.body.copyWith(color: c.textPrimary)),
                Text(subtitle, style: WmType.caption.copyWith(color: c.textSecondary)),
              ],
            ),
          ),
          WmButton.text(label: 'Retake', semanticLabel: 'Retake $title', onPressed: onRetake),
        ],
      ),
    );
  }
}

/// Decrypts the stored image into memory just for this thumbnail.
class _Thumb extends StatelessWidget {
  const _Thumb({required this.image, required this.round});

  final StoredImage? image;
  final bool round;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final size = round ? const Size.square(56) : const Size(72, 52);
    Widget placeholder(WmIcons icon) => Center(child: WmIcon(icon, color: c.textSecondary));

    final img = image;
    Widget child;
    if (img == null) {
      child = placeholder(WmIcons.alert);
    } else if (img.isPdf) {
      child = placeholder(WmIcons.document);
    } else {
      child = FutureBuilder<Uint8List>(
        future: AppScope.of(context).images.read(img),
        builder: (context, snap) => snap.hasData
            ? Image.memory(snap.data!, fit: BoxFit.cover, excludeFromSemantics: true)
            : const Skeleton(height: double.infinity, radius: 0),
      );
    }
    return Container(
      width: size.width,
      height: size.height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.divider,
        shape: round ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: round ? null : WmRadius.inputAll,
      ),
      child: child,
    );
  }
}

class _SubmittedView extends StatelessWidget {
  const _SubmittedView({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return ResultLayout(
      badge: const ResultBadge(icon: WmIcons.shield, tone: StatusTone.success),
      title: 'Thanks. We’re checking your details',
      message:
          'This usually takes a few minutes. Your dashboard shows the status, '
          'and we’ll let you know when you’re verified.',
      details: const [InfoNote(icon: WmIcons.lock, text: 'Your photos have been deleted from this phone.')],
      primary: WmButton(label: 'Back to home', onPressed: onDone),
    );
  }
}
