import 'package:flutter/services.dart';
import '../../presentation/controllers/sos_controller.dart';
import '../../presentation/providers/sos_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/routes/app_router.dart';

class NativeBridgeService {
  static const _channel = MethodChannel('com.campulse.emergency/trigger');
  final Ref ref;

  NativeBridgeService(this.ref);

  void init() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'physicalButtonTrigger') {
        final controller = ref.read(sosControllerProvider.notifier);
        controller.instantTrigger('Accident'); // Silent hardware panic
        ref.read(routerProvider).push('/active-emergency');
      }
    });
  }
}

final nativeBridgeProvider = Provider((ref) => NativeBridgeService(ref));
