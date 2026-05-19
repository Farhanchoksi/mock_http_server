import 'dart:convert';
import 'dart:io';

import '../exceptions/exceptions.dart';

/// Manages HTTPS / TLS configurations for [MockWebServer].
/// Provides mechanisms to build [SecurityContext] from PEM strings or files,
/// and bundles a default self-signed certificate for easy localhost testing.
class TlsManager {
  TlsManager._();

  /// Creates a [SecurityContext] from raw PEM-encoded certificate chain and private key strings.
  static SecurityContext createSecurityContext({
    required String certificateChainPem,
    required String privateKeyPem,
    String? privateKeyPassword,
  }) {
    try {
      final context = SecurityContext.defaultContext;
      
      // Load certificate chain
      final certBytes = utf8.encode(certificateChainPem);
      context.useCertificateChainBytes(certBytes);

      // Load private key
      final keyBytes = utf8.encode(privateKeyPem);
      context.usePrivateKeyBytes(keyBytes, password: privateKeyPassword);

      return context;
    } catch (e) {
      throw TlsConfigurationException(
        'Failed to configure SecurityContext from provided PEM strings.',
        e,
      );
    }
  }

  /// Creates a [SecurityContext] from local file paths containing certificate chain and private key.
  static SecurityContext createSecurityContextFromFiles({
    required String certificateChainPath,
    required String privateKeyPath,
    String? privateKeyPassword,
  }) {
    try {
      final context = SecurityContext.defaultContext;
      context.useCertificateChain(certificateChainPath);
      context.usePrivateKey(privateKeyPath, password: privateKeyPassword);
      return context;
    } catch (e) {
      throw TlsConfigurationException(
        'Failed to configure SecurityContext from certificate files: '
        'Chain: $certificateChainPath, Key: $privateKeyPath',
        e,
      );
    }
  }

  /// Returns a pre-configured [SecurityContext] initialized with a built-in
  /// self-signed certificate for `localhost`.
  ///
  /// > [!WARNING]
  /// > This certificate is for testing purposes ONLY and should never be used in production.
  static SecurityContext get localhostSecurityContext {
    return createSecurityContext(
      certificateChainPem: _defaultCertChain,
      privateKeyPem: _defaultPrivateKey,
    );
  }

  // Pre-generated 2048-bit RSA self-signed certificate for localhost
  static const String _defaultCertChain = '''
-----BEGIN CERTIFICATE-----
MIIDCTCCAfGgAwIBAgIUedmm6+NwPZNE9NsNbaMNjhtgtvkwDQYJKoZIhvcNAQEL
BQAwFDESMBAGA1UEAwwJbG9jYWxob3N0MB4XDTI2MDUxOTEwNDc0NVoXDTM2MDUx
NjEwNDc0NVowFDESMBAGA1UEAwwJbG9jYWxob3N0MIIBIjANBgkqhkiG9w0BAQEF
AAOCAQ8AMIIBCgKCAQEAreIrnpX/Ldl9eHPzBpdd8HcGM5uOC39hYd8CZNXXl006
fcdUohB7LBfPPUGTCfTqCv46VcyY0f6Pu03OFuVBZ101BjgrQrzpXISg7LFMUEvW
B5xUikqdGLc8y87wSc1NxSzIIBkdixKuMO1Qy4OY4TfCJ9DCmG/o2XeCxDN/GZbV
vMvnHvMHLqWJZPPEQjTXoPDgI0Vj0JiK2bZCVH4M2jbDtTack+tIKzNP3irRiY4B
DcYbfV3LHNTjpRNGkuZQAxQENmFLXhDy1NdRFs5vkajKIlJNEW8Xo7MuJkAUG/5E
BSghjLNMAvYOoKtZJ5HEO+6jM4WnSfzB3jsFf1Q32QIDAQABo1MwUTAdBgNVHQ4E
FgQUN5bOeGDlwtj4l619vD05oBTFZvAwHwYDVR0jBBgwFoAUN5bOeGDlwtj4l619
vD05oBTFZvAwDwYDVR0TAQH/BAUwAwEB/zANBgkqhkiG9w0BAQsFAAOCAQEAPVw3
hB1XNQlvwFXEJtqTPYRKHyTtCQ+lOIkH3YkKCeI2Xt/6VLsC6QfX8jtr7et164kg
QqHBJA215iUH/3KApdn6tfl46Erid4aqgXkKbM8aRMWvSjYxoVWk1JA02K00jqS1
RyGKAdIt6hiEvZW/9ITT5kk0OsDgYVBPMsTcp7yP4cgtVLP4la2qOlvbwIj1LOBQ
CI4AKe03NedFLJFmLl7emykNQItzqZbVq1aWjkRMm1auP5/67ofYMHHGL0DAZnoA
0wskWKWI70DT12mpnQa+Uh1anMLA/OsL8Eiv7Fn0PB9h644xTppmvUe4LzGDUKGZ
jSf2cYxK5dmUtpKuVA==
-----END CERTIFICATE-----
''';

  static const String _defaultPrivateKey = '''
-----BEGIN PRIVATE KEY-----
MIIEvwIBADANBgkqhkiG9w0BAQEFAASCBKkwggSlAgEAAoIBAQCt4iuelf8t2X14
c/MGl13wdwYzm44Lf2Fh3wJk1deXTTp9x1SiEHssF889QZMJ9OoK/jpVzJjR/o+7
Tc4W5UFnXTUGOCtCvOlchKDssUxQS9YHnFSKSp0YtzzLzvBJzU3FLMggGR2LEq4w
7VDLg5jhN8In0MKYb+jZd4LEM38ZltW8y+ce8wcupYlk88RCNNeg8OAjRWPQmIrZ
tkJUfgzaNsO1NpyT60grM0/eKtGJjgENxht9Xcsc1OOlE0aS5lADFAQ2YUteEPLU
11EWzm+RqMoiUk0Rbxejsy4mQBQb/kQFKCGMs0wC9g6gq1knkcQ77qMzhadJ/MHe
OwV/VDfZAgMBAAECggEADTNpjdeD4QfNBX8XVmsD7qH5S841sAxFM6BcsWnlp+mC
Sl2+wF4BcoptM+XoTejKIuMEQT1wOv25N5D+LNFN+upXK0gfiqhxC/0lWCApXm2K
IReeeHBBMcjpeeyVjqN3kcOm/tQr9hdejOgwtSlMtYkdjuxuSuiGFDUamElzjwOQ
iDRpLzFfYQUr8aDVXdsYqZP2XaY53dE9k9tHQgscqfc9sM5FBdZ6aVsSnp5oAiPp
p2g8mBQ6UN1U+A/hni2lNLdanj9ST7fTVA1m/FcKUrz2ADAw+sbI/0c26rdnXKps
hfHlrCbfL10e+6US44XkA2K7St7xaoRp7zkKgiuZnQKBgQDY1N+12o+wq+VmAQKa
2IZ6QJ+19bnWyO8t51Bfu43RqZJDas4nHOIe27EaeUIYdgM/yDejh1ZIsFMzFzcx
g3Yzse2yvgkn/uAn5+6Hj6b5BumfOaaeZGgJy6nuPDeg0W3YGzdtVaYsm+2VPm8Y
qLisRwK7Ua2x4kLm0w1MGlQ2nQKBgQDNSzZwxZ0RmoPR7viKjyUjgz9IkFAeG6H3
w42dIvEljefvYSgWTkWpWe287KC5oZ/5Bqb9e4DUAIiTZgwNi4vOjY1prYP10ReE
r381Qg0s0AxA2aUihzjCvrkmFp4ffxvQqUWxpxnHqKMV2w+pc0c1rHry4jIodzn0
YJID/Y+jbQKBgQDVuz+oqf/pTgeZPHWs3LHx37GOUuEUbowU22XGd8GbYWLjQWxj
8XySnks8pToZknoxbNIrR0Qt8mCQg9nL3KGu4zxCbD/qRLn/nAbraRZVchLm+JTc
nGxQ+4hNZN4Qj1+PHYTNKRfb8PeHnTs1O1qNtpFiw2hLZ5Q6ot8AnRNVoQKBgQCY
7ZJcZ5kd5/CSjmXvMbsEvVyC/Z3xD7yUCMSRbdodk5xXIhTuqNgT073ZopwILHIy
29XBtiK9yrfytW39GRrIf4H8WxmWIHBYkzM7xTxzSXgXRwpQslKCH/lkeizIYbOi
uLYGJOh7ZxA1073TCODfBuF/1ShwJICznsym1FgP8QKBgQCXtX9yqkaZIHpnSm+D
pr10ADlLQyR6V4MkjHpI9hslrliwVrAxf0B8yN8DR4w1ZkOWEo9x7oAyUvJE2Vv+
yaVWETxLFIxT2vXJVKtiP7TGQxN7B7ULOL57fIioDQGRS+IKKT5qB3kwZ1s1vXlJ
tHZnZaqREoKu8cnl6Nug8t6Vsw==
-----END PRIVATE KEY-----
''';
}
