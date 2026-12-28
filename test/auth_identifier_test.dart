import 'package:flutter_test/flutter_test.dart';
import 'package:quan_ly_chi_tieu/utils/auth_identifier.dart';

void main() {
  test('accepts trimmed, case-insensitive usernames', () {
    expect(AuthIdentifier.validateUsername('  An_Nguyen  '), isNull);
    expect(AuthIdentifier.normalizeUsername('  An_Nguyen  '), 'an_nguyen');
  });

  test('rejects spaces, diacritics, hidden characters, and @', () {
    expect(
      AuthIdentifier.validateUsername('an nguyen'),
      UsernameIssue.charset,
    );
    expect(AuthIdentifier.validateUsername('nguyễn'), UsernameIssue.charset);
    expect(
      AuthIdentifier.validateUsername('an\u200Bnguyen'),
      UsernameIssue.charset,
    );
    expect(AuthIdentifier.validateUsername('ａｎ'), UsernameIssue.charset);
    expect(AuthIdentifier.validateUsername('an@gmail.com'), UsernameIssue.atSign);
  });

  test('rejects length and separator edges', () {
    expect(AuthIdentifier.validateUsername('ab'), UsernameIssue.length);
    expect(AuthIdentifier.validateUsername('a' * 21), UsernameIssue.length);
    expect(AuthIdentifier.validateUsername('.an'), UsernameIssue.separators);
    expect(AuthIdentifier.validateUsername('an.'), UsernameIssue.separators);
    expect(AuthIdentifier.validateUsername('a__b'), UsernameIssue.separators);
    expect(AuthIdentifier.validateUsername('a.b'), isNull);
  });
}
