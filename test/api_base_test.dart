import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/services/api/api_config.dart';

void main() {
  test('the live config points at the deployed backend', () {
    expect(
      ApiConfig.live.effectiveBaseUrl,
      'https://healthyplatform-api-mohamed-btawh9crdjbgh6cs.spaincentral-01.azurewebsites.net',
    );
  });

  test('the effective address is the one paths are built on', () {
    const ApiConfig config = ApiConfig(baseUrl: 'https://api.test/');

    expect(config.effectiveBaseUrl, 'https://api.test');
    expect(
      config.uri('/api/Auth/login').toString(),
      'https://api.test/api/Auth/login',
    );
    expect(config.uri('api/Water').toString(), 'https://api.test/api/Water');
  });
}
