import 'package:flutter_test/flutter_test.dart';
import 'package:wiremit_app/core/validators.dart';

void main() {
  group('otp', () {
    test('accepts exactly six digits', () {
      expect(Validators.otp('481203'), isNull);
      expect(Validators.isCompleteOtp('481203'), isTrue);
      // 000000 is a valid *format*; the mock backend rejects it.
      expect(Validators.otp('000000'), isNull);
    });

    test('rejects empty, short, long and non-digit codes', () {
      expect(Validators.otp(''), 'Enter the 6-digit code');
      expect(Validators.otp('481'), 'Enter all 6 digits');
      expect(Validators.otp('4812031'), 'Enter all 6 digits');
      expect(Validators.otp('48a203'), 'The code only has numbers');
      expect(Validators.otp('481 03'), 'The code only has numbers');
    });
  });

  group('upload', () {
    const mb = 1024 * 1024;

    test('accepts JPG, JPEG, PNG and PDF up to 5 MB, any case', () {
      for (final name in ['id.jpg', 'id.JPEG', 'scan.png', 'passport.PDF']) {
        expect(
          Validators.upload(fileName: name, sizeBytes: 2 * mb),
          isNull,
          reason: name,
        );
      }
      expect(Validators.upload(fileName: 'edge.png', sizeBytes: 5 * mb), isNull);
    });

    test('rejects other types', () {
      expect(Validators.upload(fileName: 'id.heic', sizeBytes: mb), 'Choose a JPG, PNG or PDF file');
      expect(Validators.upload(fileName: 'noextension', sizeBytes: mb), 'Choose a JPG, PNG or PDF file');
      expect(Validators.upload(fileName: 'id.pdf.exe', sizeBytes: mb), 'Choose a JPG, PNG or PDF file');
    });

    test('rejects files over 5 MB, empty files and unknown sizes', () {
      expect(Validators.upload(fileName: 'big.jpg', sizeBytes: 5 * mb + 1), contains('over 5 MB'));
      expect(Validators.upload(fileName: 'empty.png', sizeBytes: 0), contains('empty'));
      expect(Validators.upload(fileName: 'x.png', sizeBytes: null), contains("couldn't read"));
    });
  });
}
