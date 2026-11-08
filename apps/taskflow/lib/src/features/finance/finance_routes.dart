/// The routes under `/finance`, registered as children of the Finance
/// destination so every section opens inside the shell with Finance selected.
library;

import 'package:go_router/go_router.dart';

import '../../router/app_routes.dart';
import 'accounts/accounts_screen.dart';

/// Children of `/finance`. Each finance screen adds its route here.
List<RouteBase> financeChildren() => <RouteBase>[
      GoRoute(
        path: financeAccountsSegment,
        name: 'finance-accounts',
        builder: (context, state) => const AccountsScreen(),
      ),
    ];
