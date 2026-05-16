import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:reservas/features/dashboard/screens/dashboard_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/apartament_model.dart';
import 'features/apartaments/screens/apartament_detail_screen.dart'; 
import 'features/apartaments/screens/apartaments_list_screen.dart';
import 'features/apartaments/screens/add_apartament_screen.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/register_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/dashboard',
    redirect: (context, state) {
      final session = Supabase.instance.client.auth.currentSession;
      final isGoingToAuth = state.matchedLocation == '/login' || state.matchedLocation == '/register';

      if (session == null && !isGoingToAuth) {
        return '/login';
      }
      
      if (session != null && isGoingToAuth) {
        return '/dashboard';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => const ApartamentsListScreen(),
      ),
      GoRoute(
        path: '/apartament-detail',
        builder: (context, state) {
          final apartament = state.extra as Apartament;
          return ApartamentDetailScreen(apartament: apartament);
        },
      ),
      GoRoute(
        path: '/add-apartament',
        builder: (context, state) {
          final apartament = state.extra as Apartament?;
          return AddApartamentScreen(apartament: apartament);
        },
      ),
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/apartments',
        builder: (context, state) => const ApartamentsListScreen(),
      ),
    ],
  );
});