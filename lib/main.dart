import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:farmpro_mobile/src/core/notifications/push_notifications.dart';
import 'package:farmpro_mobile/src/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PushNotifications().init();
  runApp(const ProviderScope(child: FarmProApp()));
}
