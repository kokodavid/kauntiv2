import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// A start-up page: swapped in place (no slide), as before go_router.
GoRoute gateRoute(String path, Widget page) => GoRoute(
  path: path,
  pageBuilder: (context, state) => NoTransitionPage(child: page),
);
