import 'package:flutter/foundation.dart';

import '../../app/account_state.dart';
import '../../domain/liveness.dart';
import '../../services/secure_image_store.dart';

enum IdentityStep { document, liveness, livenessFailed, review, submitted }

enum DocumentType { passport, nationalId, licence }

extension DocumentTypeCopy on DocumentType {
  String get label => switch (this) {
    DocumentType.passport => 'Passport',
    DocumentType.nationalId => 'National ID',
    DocumentType.licence => 'Licence',
  };

  String get pageName => switch (this) {
    DocumentType.passport => 'Passport photo page',
    DocumentType.nationalId => 'National ID, front',
    DocumentType.licence => 'Driving licence, front',
  };

  String get framingHint => switch (this) {
    DocumentType.passport => 'Fit the photo page inside the frame',
    DocumentType.nationalId => 'Fit the front of your ID inside the frame',
    DocumentType.licence => 'Fit the front of your licence inside the frame',
  };

  /// Passport data page ~125 x 88 mm; ID-1 cards 85.6 x 54 mm.
  double get aspectRatio => this == DocumentType.passport ? 1.42 : 1.59;
}

/// Flow B state. Owns the encrypted images: every way out of the flow
/// (submit, close, back, retry from scratch, app restart) ends in
/// [discard] or [submit], both of which delete them.
class IdentityFlowController extends ChangeNotifier {
  IdentityFlowController({required this.images, required this.account});

  final SecureImageStore images;
  final AccountState account;

  IdentityStep _step = IdentityStep.document;
  DocumentType _docType = DocumentType.passport;
  StoredImage? _document;
  StoredImage? _selfie;
  LivenessFailure? _failure;
  LivenessCheck? _failedCheck;
  bool _returnToReview = false;
  bool _consent = false;
  bool _submitting = false;
  bool _finished = false;

  IdentityStep get step => _step;
  DocumentType get docType => _docType;
  StoredImage? get document => _document;
  StoredImage? get selfie => _selfie;
  LivenessFailure? get failure => _failure;
  LivenessCheck? get failedCheck => _failedCheck;
  bool get consent => _consent;
  bool get submitting => _submitting;
  bool get canSubmit => _consent && _document != null && _selfie != null && !_submitting;

  /// Index for the step indicator: Document 0, Liveness 1, Review 2.
  int get indicatorIndex => switch (_step) {
    IdentityStep.document => 0,
    IdentityStep.liveness || IdentityStep.livenessFailed => 1,
    IdentityStep.review || IdentityStep.submitted => 2,
  };

  void setDocType(DocumentType t) {
    if (t == _docType) return;
    _docType = t;
    notifyListeners();
  }

  Future<void> saveDocument(Uint8List bytes, {required bool isPdf}) async {
    final stored = await images.put(bytes, isPdf: isPdf);
    if (_document != null) await images.delete(_document!);
    _document = stored;
    _go(_returnToReview ? IdentityStep.review : IdentityStep.liveness);
  }

  Future<void> saveSelfie(Uint8List bytes) async {
    final stored = await images.put(bytes, isPdf: false);
    if (_selfie != null) await images.delete(_selfie!);
    _selfie = stored;
    _go(IdentityStep.review);
  }

  void livenessFailed(LivenessFailure reason, LivenessCheck? check) {
    _failure = reason;
    _failedCheck = check;
    _go(IdentityStep.livenessFailed);
  }

  void retryLiveness() => _go(IdentityStep.liveness);

  void retakeDocument() {
    _returnToReview = true;
    _go(IdentityStep.document);
  }

  void retakeSelfie() => _go(IdentityStep.liveness);

  /// Back button inside the flow. Returns false when we're on the first
  /// step and the caller should ask about leaving.
  bool back() {
    switch (_step) {
      case IdentityStep.document:
        if (_returnToReview) {
          _go(IdentityStep.review);
          return true;
        }
        return false;
      case IdentityStep.liveness:
      case IdentityStep.livenessFailed:
        _go(IdentityStep.document);
        return true;
      case IdentityStep.review:
        _go(IdentityStep.liveness);
        return true;
      case IdentityStep.submitted:
        return false;
    }
  }

  void setConsent(bool v) {
    _consent = v;
    notifyListeners();
  }

  Future<void> submit() async {
    if (!canSubmit) return;
    _submitting = true;
    notifyListeners();
    await account.submitIdentity();
    // Submitted (to the mock backend): nothing stays on the phone.
    await images.deleteAll();
    _document = null;
    _selfie = null;
    _submitting = false;
    _finished = true;
    _go(IdentityStep.submitted);
  }

  /// Leaving without submitting: delete everything captured so far.
  Future<void> discard() async {
    if (_finished) return;
    _finished = true;
    _document = null;
    _selfie = null;
    await images.deleteAll();
  }

  void _go(IdentityStep s) {
    // A retake from review returns to review exactly once.
    if (s == IdentityStep.review) _returnToReview = false;
    _step = s;
    notifyListeners();
  }
}
