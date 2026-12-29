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

/// Local demo Sign Up screen validating name, Gmail, password, and confirmation.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submitSignUp() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSubmitting = true);

    if (FirebaseAuthService.isConfigured) {
      try {
        final result = await FirebaseAuthService().signUpWithEmailPassword(
          name: _nameController.text,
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
          const SnackBar(content: Text('Account created with Firebase.')),
        );
        context.go(RoutePaths.home);
        return;
      } catch (e) {
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sign-up failed: $e')),
        );
        return;
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 280));
    if (!mounted) return;

    await context.read<AppState>().signInDemo(
      email: _emailController.text,
      displayName: _nameController.text,
      provider: 'signup_demo',
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Welcome, ${_nameController.text.trim()}! Demo account created locally.',
        ),
      ),
    );
    context.go(RoutePaths.home);
  }

  Future<void> _signUpWithGoogleDemo() async {
    setState(() => _isSubmitting = true);
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;
    await context.read<AppState>().signInDemo(
      email: 'aarav.sharma@gmail.com',
      displayName: 'Aarav Sharma',
      provider: 'google_demo',
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Simulated Google demo sign-up complete (offline demo).'),
      ),
    );
    context.go(RoutePaths.home);
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.select<AppState, String>((s) => s.languageCode);

    return Scaffold(
      backgroundColor: AppColors.mistSurface,
      appBar: YatrioAppBar(
        title: AppStrings.tr('createAccount', lang),
        showBackButton: true,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.gutterLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Join Yatrio', style: AppTextStyles.headlineLgMobile),
              const SizedBox(height: AppDimensions.gutterXs),
              Text(
                'Save your daily Delhi stops and track bus journeys.',
                style: AppTextStyles.bodyMd.copyWith(
                  color: AppColors.secondaryText,
                ),
              ),
              const SizedBox(height: AppDimensions.gutterMd),
              SecondaryButton(
                label: 'Sign up with Google (Demo)',
                isPill: true,
                foregroundColor: AppColors.mainText,
                leadingWidget: Container(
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
                ),
                onPressed: _isSubmitting ? null : _signUpWithGoogleDemo,
              ),
              const SizedBox(height: AppDimensions.gutterMd),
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
              const SizedBox(height: AppDimensions.gutterMd),
              YatrioCard(
                showShadow: true,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Full Name', style: AppTextStyles.labelMd),
                      const SizedBox(height: AppDimensions.gutterXs),
                      TextFormField(
                        key: const Key('signup_name_field'),
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
                        validator: FormValidators.requiredName,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.person_outline),
                          hintText: 'Aarav Sharma',
                        ),
                      ),
                      const SizedBox(height: AppDimensions.gutterMd),
                      Text('Gmail', style: AppTextStyles.labelMd),
                      const SizedBox(height: AppDimensions.gutterXs),
                      TextFormField(
                        key: const Key('signup_email_field'),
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
                      Text('Password', style: AppTextStyles.labelMd),
                      const SizedBox(height: AppDimensions.gutterXs),
                      TextFormField(
                        key: const Key('signup_password_field'),
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.next,
                        validator: (val) =>
                            FormValidators.password(val, minLength: 6),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.lock_outline),
                          hintText: 'Create a password',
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
                      const SizedBox(height: AppDimensions.gutterMd),
                      Text('Re-enter Password', style: AppTextStyles.labelMd),
                      const SizedBox(height: AppDimensions.gutterXs),
                      TextFormField(
                        key: const Key('signup_confirm_field'),
                        controller: _confirmController,
                        obscureText: _obscureConfirm,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submitSignUp(),
                        validator: (val) => FormValidators.confirmPassword(
                          val,
                          _passwordController.text,
                        ),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.lock_reset),
                          hintText: 'Confirm your password',
                          suffixIcon: IconButton(
                            tooltip: _obscureConfirm
                                ? 'Show password'
                                : 'Hide password',
                            icon: Icon(
                              _obscureConfirm
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(
                              () => _obscureConfirm = !_obscureConfirm,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppDimensions.gutterLg),
                      PrimaryButton(
                        key: const Key('signup_submit_button'),
                        label: AppStrings.tr('signUp', lang),
                        trailingIcon: Icons.arrow_forward,
                        isLoading: _isSubmitting,
                        onPressed: _submitSignUp,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.gutterMd),
              Center(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Already have an account? ',
                      style: AppTextStyles.bodyMd.copyWith(
                        color: AppColors.secondaryText,
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          context.pushReplacement(RoutePaths.signIn),
                      child: Text(
                        AppStrings.tr('signIn', lang),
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
