import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../provider/earthquake_warning_service_provider.dart';
import '../../util/show_toast.dart';

class const EarthquakeWarningListener({super.key, required final Widget child})
    extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(earthquakeWarningServiceProvider);
    useEffect(() {
      final subscription = service.deliveries.listen((delivery) {
        if (!context.mounted) return;
        showToast(
          context: context,
          message: delivery.message,
          duration: delivery.duration,
        );
      });
      return subscription.cancel;
    }, [service]);
    return child;
  }
}
