import 'package:nfc_card/screens/card_detail.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nfc_card/screens/home_page.dart';
import 'package:nfc_card/screens/scan_page.dart';
import 'package:nfc_card/models/card_info.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        pageBuilder: (context, state) => NoTransitionPage(
          child: const HomePage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.scan,
        name: 'scan',
        pageBuilder: (context, state) => MaterialPage(
          child: const ScanPage(),
          fullscreenDialog: true,
        ),
      ),
      GoRoute(
        path: AppRoutes.cardDetail,
        name: 'card-detail',
        pageBuilder: (context, state) {
          final card = state.extra as CardInfo;
          return MaterialPage(
            child: CardDetailPage(card: card),
          );
        },
      ),
    ],
  );
}

class AppRoutes {
  static const String home = '/';
  static const String scan = '/scan';
  static const String cardDetail = '/card-detail';
}
