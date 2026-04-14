import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/theme.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/onboarding_screen.dart';
import '../features/customer/home/customer_home_screen.dart';
import '../features/customer/tracking/tracking_screen.dart';
import '../features/customer/history/history_screen.dart';
import '../features/rider/home/rider_home_screen.dart';
import '../features/rider/navigation/rider_navigation_screen.dart';
import '../features/rider/proof/proof_screen.dart';

enum AppFlavor { customer, rider }

class MotodeliveryApp extends ConsumerWidget {
  final AppFlavor flavor;
  const MotodeliveryApp({super.key, required this.flavor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = _buildRouter(flavor);
    return MaterialApp.router(
      title: 'Motodelivery',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      routerConfig: router,
    );
  }

  GoRouter _buildRouter(AppFlavor flavor) {
    final supabase = Supabase.instance.client;

    return GoRouter(
      initialLocation: '/login',
      redirect: (context, state) {
        final session = supabase.auth.currentSession;
        final isLoggedIn = session != null;
        final isLoginRoute = state.matchedLocation == '/login' ||
            state.matchedLocation == '/onboarding';

        if (!isLoggedIn && !isLoginRoute) return '/login';
        if (isLoggedIn && isLoginRoute) {
          return flavor == AppFlavor.customer ? '/customer' : '/rider';
        }
        return null;
      },
      routes: [
        GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
        GoRoute(
            path: '/onboarding', builder: (_, __) => const OnboardingScreen()),

        // Customer routes
        if (flavor == AppFlavor.customer) ...[
          GoRoute(
              path: '/customer',
              builder: (_, __) => const CustomerHomeScreen()),
          GoRoute(
            path: '/customer/tracking/:deliveryId',
            builder: (_, state) => TrackingScreen(
              deliveryId: state.pathParameters['deliveryId']!,
            ),
          ),
          GoRoute(
              path: '/customer/history',
              builder: (_, __) => const HistoryScreen()),
        ],

        // Rider routes
        if (flavor == AppFlavor.rider) ...[
          GoRoute(path: '/rider', builder: (_, __) => const RiderHomeScreen()),
          GoRoute(
            path: '/rider/navigation/:deliveryId',
            builder: (_, state) => RiderNavigationScreen(
              deliveryId: state.pathParameters['deliveryId']!,
            ),
          ),
          GoRoute(
            path: '/rider/proof/:deliveryId/:type',
            builder: (_, state) => ProofScreen(
              deliveryId: state.pathParameters['deliveryId']!,
              proofType: state.pathParameters['type']!,
            ),
          ),
        ],
      ],
    );
  }
}
