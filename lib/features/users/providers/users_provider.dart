import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/app_user.dart';
import '../../../core/session/session_provider.dart';
import '../../../services/user_service.dart';

/// Loads the users visible to the current signed-in user.
final FutureProvider<List<AppUser>> usersListProvider =
    FutureProvider<List<AppUser>>((Ref ref) async {
      ref.watch(sessionProvider);
      return ref.watch(userServiceProvider).listUsers();
    });
