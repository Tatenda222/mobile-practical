/// Input rules in one place, unit tested in test/core/validators_test.dart.
/// Each returns null when valid, or a message written for the customer.
abstract final class Validators {
  static const int otpLength = 6;

  /// Documents: JPG, PNG or PDF up to 5 MB (from the brief).
  static const int maxUploadBytes = 5 * 1024 * 1024;
  static const Set<String> allowedUploadExtensions = {'jpg', 'jpeg', 'png', 'pdf'};

  static final _digits = RegExp(r'^\d+$');

  /// A complete one-time code: exactly six digits.
  static String? otp(String value) {
    if (value.isEmpty) return 'Enter the 6-digit code';
    if (!_digits.hasMatch(value)) return 'The code only has numbers';
    if (value.length != otpLength) return 'Enter all 6 digits';
    return null;
  }

  static bool isCompleteOtp(String value) => otp(value) == null;

  /// File name and size from the picker. Size is checked before we read
  /// the file into memory, so a 200 MB video is rejected cheaply.
  static String? upload({required String fileName, required int? sizeBytes}) {
    final dot = fileName.lastIndexOf('.');
    final ext = dot < 0 ? '' : fileName.substring(dot + 1).toLowerCase();
    if (!allowedUploadExtensions.contains(ext)) {
      return 'Choose a JPG, PNG or PDF file';
    }
    if (sizeBytes == null) return "We couldn't read that file. Try another one";
    if (sizeBytes == 0) return 'That file is empty. Try another one';
    if (sizeBytes > maxUploadBytes) {
      return 'That file is over 5 MB. Choose a smaller file or take a photo instead';
    }
    return null;
  }

  static bool isPdf(String fileName) => fileName.toLowerCase().endsWith('.pdf');
}
