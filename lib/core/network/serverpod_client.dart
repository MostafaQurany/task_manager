import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:serverpod_flutter/serverpod_flutter.dart';
import 'package:task_manager_backend_client/task_manager_backend_client.dart';

/// Server URL provider allowing runtime or test overrides.
/// Defaults to localhost or 10.0.2.2 on Android emulator.
final serverpodBaseUrlProvider = Provider<String>((ref) {
  const envUrl = String.fromEnvironment('SERVER_URL');
  if (envUrl.isNotEmpty) {
    return envUrl;
  }
  return 'http://$localhost:8080/';
});

/// Riverpod provider delivering a configured [Client] instance.
final serverpodClientProvider = Provider<Client>((ref) {
  final baseUrl = ref.watch(serverpodBaseUrlProvider);
  final client = Client(
    baseUrl,
    connectionTimeout: const Duration(seconds: 10),
  )..connectivityMonitor = FlutterConnectivityMonitor();

  ref.onDispose(() {
    client.close();
  });

  return client;
});
