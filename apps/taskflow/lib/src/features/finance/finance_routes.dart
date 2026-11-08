/// The routes under `/finance`, registered as children of the Finance
/// destination so every section opens inside the shell with Finance selected.
library;

import 'package:go_router/go_router.dart';

/// Children of `/finance`. Each finance screen adds its route here.
List<RouteBase> financeChildren() => <RouteBase>[];
