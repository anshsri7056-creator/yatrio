import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/form_validators.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../../core/widgets/yatrio_app_bar.dart';
import '../../../core/widgets/yatrio_card.dart';
import '../../../providers/navigation_provider.dart';
import '../../../services/firebase_auth_service.dart';
import '../../../state/app_state.dart';

/// Local demo Sign In screen with field validation, password toggle, and Google demo option.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitSignIn() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSubmitting = true);

    if (FirebaseAuthService.isConfigured) {
      try {
        final result = await FirebaseAuthService().signInWithEmailPassword(
          email: _emailController.text,
          password: _passwordController.text,
        );
        if (!mounted) return;
        await context.read<AppState>().setAuthenticatedUser(
          result.user,
          accessToken: result.backendAccessToken,
          refreshToken: result.backendRefreshToken,
        );
        if (!mounted) return;
        context.read<NavigationProvider>().setAuthToken(result.backendAccessToken);
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Signed in with Firebase.')),
        );
        context.go(RoutePaths.home);
        return;
      } catch (e) {
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sign-in failed: $e')),
        );
        return;
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 280));
    if (!mounted) return;
    await context.read<AppState>().signInDemo(
      email: _emailController.text,
      provider: 'email_demo',
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Signed in (local demo session).')),
    );
    context.go(RoutePaths.home);
  }

  Future<void> _continueWithGoogleDemo() async {
    setState(() => _isSubmitting = true);
    if (FirebaseAuthService.isConfigured) {
      try {
        final result = await FirebaseAuthService().signInWithGoogle();
        if (!mounted) return;
        await context.read<AppState>().setAuthenticatedUser(
          result.user,
          accessToken: result.backendAccessToken,
          refreshToken: result.backendRefreshToken,
        );
        if (!mounted) return;
        context.read<NavigationProvider>().setAuthToken(result.backendAccessToken);
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Signed in with Google.')),
        );
        context.go(RoutePaths.home);
        return;
      } catch (e) {
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Google sign-in failed: $e')),
        );
        return;
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;
    await context.read<AppState>().signInDemo(
      email: 'traveller.delhi@gmail.com',
      displayName: 'Delhi Traveller',
      provider: 'google_demo',
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Simulated Google demo sign-in complete (add google-services.json for live OAuth).',
        ),
      ),
    );
    context.go(RoutePaths.home);
  }

  void _showForgotPasswordDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Password Reset Unavailable'),
        content: const Text(
          'Yatrio runs as an offline frontend demo without an authentication server, so password reset emails cannot be sent. Enter any valid email and 6+ character password to test signing in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.select<AppState, String>((s) => s.languageCode);

    return Scaffold(
      backgroundColor: AppColors.mistSurface,
      appBar: YatrioAppBar(
        title: AppStrings.tr('signIn', lang),
        showBackButton: true,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.gutterLg,
            vertical: AppDimensions.gutterXl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Welcome back', style: AppTextStyles.headlineLgMobile),
              const SizedBox(height: AppDimensions.gutterXs),
              Text(
                'Sign in to access your saved Delhi stops and bus alerts.',
                style: AppTextStyles.bodyMd.copyWith(
                  color: AppColors.secondaryText,
                ),
              ),
              const SizedBox(height: AppDimensions.gutterLg),
              YatrioCard(
                showShadow: true,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Gmail', style: AppTextStyles.labelMd),
                      const SizedBox(height: AppDimensions.gutterXs),
                      TextFormField(
                        key: const Key('signin_email_field'),
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: FormValidators.email,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.mail_outline),
                          hintText: 'traveller@gmail.com',
                        ),
                      ),
                      const SizedBox(height: AppDimensions.gutterMd),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Password', style: AppTextStyles.labelMd),
                          TextButton(
                            onPressed: _showForgotPasswordDialog,
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 32),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              'Forgot password?',
                              style: AppTextStyles.labelSm.copyWith(
                                color: AppColors.royalCobalt,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.gutterXs),
                      TextFormField(
                        key: const Key('signin_password_field'),
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submitSignIn(),
                        validator: (val) =>
                            FormValidators.password(val, minLength: 6),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.lock_outline),
                          hintText: 'Enter your password',
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Show password'
                                : 'Hide password',
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppDimensions.gutterLg),
                      PrimaryButton(
                        key: const Key('signin_submit_button'),
                        label: AppStrings.tr('signIn', lang),
                        trailingIcon: Icons.arrow_forward,
                        isLoading: _isSubmitting,
                        onPressed: _submitSignIn,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.gutterLg),
              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.gutterMd,
                    ),
                    child: Text(
                      'OR',
                      style: AppTextStyles.labelSm.copyWith(
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: AppDimensions.gutterLg),
              SecondaryButton(
                label: 'Continue with Google (Demo)',
                isPill: true,
                foregroundColor: AppColors.mainText,
                leadingWidget: const _GoogleBadge(),
                onPressed: _isSubmitting ? null : _continueWithGoogleDemo,
              ),
              const SizedBox(height: AppDimensions.gutterXl),
              Center(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'New to Yatrio? ',
                      style: AppTextStyles.bodyMd.copyWith(
                        color: AppColors.secondaryText,
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          context.pushReplacement(RoutePaths.signUp),
                      child: Text(
                        AppStrings.tr('signUp', lang),
                        style: AppTextStyles.labelMd.copyWith(
                          color: AppColors.royalCobalt,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoogleBadge extends StatelessWidget {
  const _GoogleBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: AppColors.iceBlue,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.outlineVariant),
      ),
      alignment: Alignment.center,
      child: Text(
        'G',
        style: AppTextStyles.labelMd.copyWith(
          color: AppColors.royalCobalt,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
