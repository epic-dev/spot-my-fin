import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../constants.dart';

final endpointProvider = NotifierProvider<EndpointNotifier, EndpointConfig>(
  EndpointNotifier.new,
);

class EndpointConfig {
  final String protocol;
  final String host;
  final int port;

  const EndpointConfig({
    required this.protocol,
    required this.host,
    required this.port,
  });

  /// Returns the user-configured upload URL, or [fallback] if host is empty.
  ///
  /// The host field may contain an optional path, e.g. `192.168.1.1/upload`.
  /// The port is always inserted between the hostname and the path so that
  /// `192.168.1.1/upload` + port `3000` produces `http://192.168.1.1:3000/upload`.
  String resolvedUrl({required String fallback}) {
    final h = host.trim();
    if (h.isEmpty) return fallback;

    final slashIndex = h.indexOf('/');
    final hostname = slashIndex >= 0 ? h.substring(0, slashIndex) : h;
    final path = slashIndex >= 0 ? h.substring(slashIndex) : '';

    return '$protocol://$hostname:$port$path';
  }
}

class EndpointNotifier extends Notifier<EndpointConfig> {
  @override
  EndpointConfig build() {
    final box = Hive.box(kAppSettingsBox);
    return EndpointConfig(
      protocol: box.get(kSettingsProtocol, defaultValue: 'https') as String,
      host: box.get(kSettingsHost, defaultValue: '') as String,
      port: box.get(kSettingsPort, defaultValue: 80) as int,
    );
  }

  Future<void> save({
    required String protocol,
    required String host,
    required int port,
  }) async {
    final box = Hive.box(kAppSettingsBox);
    await box.put(kSettingsProtocol, protocol);
    await box.put(kSettingsHost, host);
    await box.put(kSettingsPort, port);
    state = EndpointConfig(protocol: protocol, host: host, port: port);
  }

  /// Convenience getter used outside of Riverpod (e.g. background isolate).
  static EndpointConfig readFromHive() {
    final box = Hive.box(kAppSettingsBox);
    return EndpointConfig(
      protocol: box.get(kSettingsProtocol, defaultValue: 'https') as String,
      host: box.get(kSettingsHost, defaultValue: '') as String,
      port: box.get(kSettingsPort, defaultValue: 80) as int,
    );
  }

  static String resolvedUrlFromHive() {
    final config = readFromHive();
    return config.resolvedUrl(fallback: '');
  }
}
