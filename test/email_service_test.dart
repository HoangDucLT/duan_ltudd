import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quan_ly_chi_tieu/services/email_service.dart';

void main() {
  group('EmailService', () {
    test('buildActionLink uses http/https origin on Web', () {
      final service = EmailService(
        baseUri: Uri.parse('https://myapp.example.com/login'),
      );
      final link = service.buildActionLink(
        action: 'verify-email',
        email: 'User@Example.com ',
        code: '123456',
      );
      final uri = Uri.parse(link);
      expect(uri.scheme, 'https');
      expect(uri.host, 'myapp.example.com');
      expect(uri.queryParameters['action'], 'verify-email');
      expect(uri.queryParameters['email'], 'user@example.com');
      expect(uri.queryParameters['code'], '123456');
    });

    test('returns simulated result when EmailJS keys are not configured', () async {
      final service = EmailService(
        serviceId: '',
        templateId: '',
        publicKey: '',
        baseUri: Uri.parse('https://myapp.example.com'),
      );
      expect(service.isConfigured, isFalse);

      final result = await service.sendVerificationEmail(
        email: 'test@example.com',
        fullName: 'Test User',
        code: '654321',
      );
      expect(result.success, isTrue);
      expect(result.isSimulated, isTrue);
      expect(result.code, '654321');
      expect(result.actionLink, contains('action=verify-email'));
    });

    test('posts to EmailJS API when configured and handles 200 & error', () async {
      Map<String, dynamic>? capturedBody;
      final okClient = MockClient((request) async {
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response('OK', 200);
      });

      final service = EmailService(
        serviceId: 'svc_1',
        templateId: 'tpl_1',
        publicKey: 'pub_1',
        client: okClient,
        baseUri: Uri.parse('https://myapp.example.com'),
      );
      expect(service.isConfigured, isTrue);

      final okResult = await service.sendPasswordResetEmail(
        email: 'a@b.com',
        fullName: 'A',
        code: '111222',
      );
      expect(okResult.success, isTrue);
      expect(okResult.isSimulated, isFalse);
      expect(capturedBody?['service_id'], 'svc_1');
      expect(capturedBody?['template_params']['code'], '111222');
      expect(
        capturedBody?['template_params']['action_link'],
        contains('action=reset-password'),
      );

      final failClient = MockClient((_) async => http.Response('Bad', 400));
      final failService = EmailService(
        serviceId: 'svc_1',
        templateId: 'tpl_1',
        publicKey: 'pub_1',
        client: failClient,
      );
      final failResult = await failService.sendVerificationEmail(
        email: 'a@b.com',
        fullName: 'A',
        code: '111222',
      );
      expect(failResult.success, isFalse);
      expect(failResult.errorMessage, isNotEmpty);
    });
  });
}
