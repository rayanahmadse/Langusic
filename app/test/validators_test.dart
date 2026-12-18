import 'package:flutter_test/flutter_test.dart';
import 'package:langusic/core/validators.dart';

void main() {
  group('Validators (sign-up and log-in test cases)', () {
    test('email', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('learner1@'), isNotNull);
      expect(Validators.email('not an email'), isNotNull);
      expect(Validators.email('learner1@example.com'), isNull);
    });

    test('"123" is too weak, "Test@12345" is accepted', () {
      expect(Validators.newPassword('123'), contains('too weak'));
      expect(Validators.newPassword('abcdefgh'), contains('too weak'));
      expect(Validators.newPassword('Test@12345'), isNull);
    });

    test('empty log-in password asks for one', () {
      expect(Validators.loginPassword(''), 'Enter your password.');
    });
  });
}
