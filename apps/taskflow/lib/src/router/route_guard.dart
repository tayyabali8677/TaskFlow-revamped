/// The two reasons the router sends a location somewhere else (P7-T41).
///
/// * First run: until setup was completed or skipped, every location opens
///   the onboarding flow (only when this build shows it at all).
/// * A hidden module: a deep link, bookmark or notification that points into
///   a module the person hid opens Today instead, quietly. The data is still
///   there; showing the module again brings the route back.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../features/onboarding/modules.dart';
import '../features/onboarding/onboarding_providers.dart';

/// Path of the first-run flow.
const String onboardingPath = '/onboarding';

/// Decides redirects and tells the router when its answers may have changed.
abstract interface class AppRouteGuard {
  /// Notifies when [redirect] may answer differently.
  Listenable get refresh;

  /// Where [location] should go instead, or null to stay.
  String? redirect(String location);
}

/// The guard over the providers of setup and module choice.
final class ProviderRouteGuard implements AppRouteGuard {
  ProviderRouteGuard(this._ref) {
    void changed(Object? _, Object? __) => _refresh.value++;
    _ref.listen(moduleSelectionProvider, changed);
    _ref.listen(onboardingStatusProvider, changed);
    _ref.onDispose(_refresh.dispose);
  }

  final Ref _ref;
  final ValueNotifier<int> _refresh = ValueNotifier<int>(0);

  @override
  Listenable get refresh => _refresh;

  @override
  String? redirect(String location) {
    final path = Uri.parse(location).path;
    // The flow itself is always reachable: it is re-run from Settings.
    if (path == onboardingPath || path.startsWith('$onboardingPath/')) {
      return null;
    }
    if (_ref.read(onboardingEnabledProvider)) {
      // A reload after setup finished still holds the old "not done" value
      // until the new one arrives; only a settled answer redirects.
      final status = _ref.read(onboardingStatusProvider);
      if (!status.isLoading && status.value == false) return onboardingPath;
    }
    final module = moduleForPath(path);
    if (module != null) {
      final selection = _ref.read(moduleSelectionProvider).asData?.value;
      if (selection != null && !selection.isEnabled(module)) {
        return '/${TfDestination.today.name}';
      }
    }
    return null;
  }
}
