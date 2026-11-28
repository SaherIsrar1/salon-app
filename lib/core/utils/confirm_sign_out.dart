import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../features/auth/viewmodels/auth_view_model.dart';
import '../theme/app_colors.dart';

/// Asks "Sign out?" first, so a stray tap never logs anyone out.
Future<void> confirmSignOut(BuildContext context) async {
  final auth = context.read<AuthViewModel>();
  final yes = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Sign out?'),
      content: const Text('You will need to sign in again to use your account.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Stay signed in')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          child: const Text('Sign out'),
        ),
      ],
    ),
  );
  if (yes == true) await auth.signOut();
}
