import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validation/auth_validators.dart';
import '../../../shared/widgets/nightcore_shield_logo.dart';
import '../../../shared/widgets/status_chip.dart';
import '../data/auth_repository.dart';
import '../domain/app_user.dart';
import '../../dashboard/presentation/admin_dashboard_screen.dart';
import 'auth_home_screen.dart';

enum AuthScreenMode { login, register }

/// Local SQLite authentication screen supporting both **online and offline**
/// registration and login (email or username), salted password hashing,
/// strict input validation, and role-based access (Admin / Community Leader / Patrol Member).
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.authRepository,
    this.initialMode = AuthScreenMode.login,
  });

  final AuthRepository authRepository;
  final AuthScreenMode initialMode;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _loginFormKey = GlobalKey<FormState>();
  final _registerFormKey = GlobalKey<FormState>();

  late AuthScreenMode _mode;
  bool _isOnline = true;
  int _pendingSyncCount = 0;
  bool _busy = false;
  bool _obscureLoginPassword = true;
  bool _obscureRegisterPassword = true;
  bool _obscureConfirmPassword = true;
  String? _errorMessage;

  // Login controllers
  final _loginIdentifierCtrl = TextEditingController();
  final _loginPasswordCtrl = TextEditingController();

  // Register controllers
  final _nameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _registerPasswordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();
  UserRole _selectedRole = UserRole.member;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    await widget.authRepository.seedDefaultsIfNeeded();
    final online = await widget.authRepository.isOnline();
    final pending = await widget.authRepository.getPendingSyncCount();
    if (!mounted) return;
    setState(() {
      _isOnline = online;
      _pendingSyncCount = pending;
    });
  }

  Future<void> _toggleOnlineMode() async {
    final next = !_isOnline;
    await widget.authRepository.setOnline(next);
    int synced = 0;
    if (next) {
      synced = await widget.authRepository.syncPendingQueue();
    }
    final pending = await widget.authRepository.getPendingSyncCount();
    if (!mounted) return;
    setState(() {
      _isOnline = next;
      _pendingSyncCount = pending;
    });
    if (synced > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Synced $synced queued change(s) locally.')),
      );
    }
  }

  void _fillDemo(String identifier, String password) {
    setState(() {
      _mode = AuthScreenMode.login;
      _errorMessage = null;
      _loginIdentifierCtrl.text = identifier;
      _loginPasswordCtrl.text = password;
    });
  }

  Future<void> _handleLogin() async {
    setState(() => _errorMessage = null);
    if (!(_loginFormKey.currentState?.validate() ?? false)) return;

    setState(() => _busy = true);
    try {
      final user = await widget.authRepository.login(
        identifier: _loginIdentifierCtrl.text,
        password: _loginPasswordCtrl.text,
      );
      if (!mounted) return;
      _navigateToHome(user);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleRegister() async {
    setState(() => _errorMessage = null);
    if (!(_registerFormKey.currentState?.validate() ?? false)) return;

    setState(() => _busy = true);
    try {
      final user = await widget.authRepository.register(
        name: _nameCtrl.text,
        username: _usernameCtrl.text,
        email: _emailCtrl.text,
        password: _registerPasswordCtrl.text,
        role: _selectedRole,
        phone: _phoneCtrl.text,
      );
      if (!mounted) return;
      _navigateToHome(user);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _navigateToHome(AppUser user) {
    final Widget destination = user.role == UserRole.admin
        ? AdminDashboardScreen(
            user: user,
            authRepository: widget.authRepository,
          )
        : AuthHomeScreen(
            user: user,
            authRepository: widget.authRepository,
          );
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => destination),
    );
  }

  @override
  void dispose() {
    _loginIdentifierCtrl.dispose();
    _loginPasswordCtrl.dispose();
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _registerPasswordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppTheme.blackBackground,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  const Center(child: NightcoreShieldLogo(size: 72, glowIntensity: 0.7)),
                  const SizedBox(height: 12),
                  Text(
                    AppConstants.appName,
                    textAlign: TextAlign.center,
                    style: textTheme.headlineSmall?.copyWith(
                      color: AppTheme.textWhite,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Online / Offline toggle strip
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      ActionChip(
                        avatar: Icon(
                          _isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                          size: 16,
                          color: _isOnline ? AppTheme.onlineColor : AppTheme.offlineColor,
                        ),
                        label: Text(_isOnline ? 'Online Mode' : 'Offline Mode'),
                        onPressed: _busy ? null : _toggleOnlineMode,
                      ),
                      if (_pendingSyncCount > 0)
                        StatusChip(
                          label: '$_pendingSyncCount Pending Sync',
                          color: AppTheme.offlineColor,
                          icon: Icons.sync_problem_rounded,
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Mode switcher
                  SegmentedButton<AuthScreenMode>(
                    segments: const [
                      ButtonSegment(
                        value: AuthScreenMode.login,
                        label: Text('Login'),
                        icon: Icon(Icons.login_rounded),
                      ),
                      ButtonSegment(
                        value: AuthScreenMode.register,
                        label: Text('Register'),
                        icon: Icon(Icons.person_add_outlined),
                      ),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (selection) {
                      setState(() {
                        _mode = selection.first;
                        _errorMessage = null;
                      });
                    },
                  ),
                  const SizedBox(height: 16),

                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.dangerColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppTheme.dangerColor.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: AppTheme.dangerColor, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(color: AppTheme.textWhite),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: _mode == AuthScreenMode.login
                          ? _buildLoginForm(textTheme)
                          : _buildRegisterForm(textTheme),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginForm(TextTheme textTheme) {
    return Form(
      key: _loginFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _loginIdentifierCtrl,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Email or Username',
              hintText: 'admin or admin@patrol.local',
              prefixIcon: Icon(Icons.alternate_email_rounded),
            ),
            validator: AuthValidators.validateEmailOrUsername,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _loginPasswordCtrl,
            obscureText: _obscureLoginPassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _handleLogin(),
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureLoginPassword ? Icons.visibility_off : Icons.visibility,
                ),
                onPressed: () =>
                    setState(() => _obscureLoginPassword = !_obscureLoginPassword),
              ),
            ),
            validator: (value) =>
                (value ?? '').isEmpty ? 'Password is required' : null,
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _busy ? null : _handleLogin,
            icon: const Icon(Icons.shield_outlined),
            label: Text(_busy ? 'Signing in...' : 'Sign In'),
          ),
          const SizedBox(height: 18),
          Text(
            'Demo Accounts (salted hashes stored in SQLite)',
            textAlign: TextAlign.center,
            style: textTheme.labelSmall?.copyWith(color: AppTheme.textLightGrey),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              ActionChip(
                label: const Text('Admin'),
                onPressed: () => _fillDemo('admin', 'Admin#2026'),
              ),
              ActionChip(
                label: const Text('Leader'),
                onPressed: () => _fillDemo('leader', 'Leader#2026'),
              ),
              ActionChip(
                label: const Text('Member'),
                onPressed: () => _fillDemo('member', 'Member#2026'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRegisterForm(TextTheme textTheme) {
    return Form(
      key: _registerFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _nameCtrl,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Full Name',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            validator: AuthValidators.validateName,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _usernameCtrl,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Username',
              hintText: 'patrol_alex',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
            validator: AuthValidators.validateUsername,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Email Address',
              hintText: 'alex@patrol.local',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: AuthValidators.validateEmail,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Phone (optional)',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            validator: AuthValidators.validatePhone,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<UserRole>(
            initialValue: _selectedRole,
            decoration: const InputDecoration(
              labelText: 'Role',
              prefixIcon: Icon(Icons.admin_panel_settings_outlined),
            ),
            items: UserRole.values
                .map((role) => DropdownMenuItem(value: role, child: Text(role.label)))
                .toList(),
            onChanged: (role) {
              if (role != null) setState(() => _selectedRole = role);
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _registerPasswordCtrl,
            obscureText: _obscureRegisterPassword,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Password',
              helperText: '8+ chars with at least 1 letter and 1 number',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureRegisterPassword ? Icons.visibility_off : Icons.visibility,
                ),
                onPressed: () => setState(
                  () => _obscureRegisterPassword = !_obscureRegisterPassword,
                ),
              ),
            ),
            validator: AuthValidators.validatePassword,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _confirmPasswordCtrl,
            obscureText: _obscureConfirmPassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _handleRegister(),
            decoration: InputDecoration(
              labelText: 'Confirm Password',
              prefixIcon: const Icon(Icons.lock_reset_rounded),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirmPassword ? Icons.visibility_off : Icons.visibility,
                ),
                onPressed: () => setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                ),
              ),
            ),
            validator: (value) => AuthValidators.validateConfirmPassword(
              value,
              _registerPasswordCtrl.text,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _busy ? null : _handleRegister,
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: Text(
              _busy
                  ? 'Creating account...'
                  : _isOnline
                      ? 'Create Account'
                      : 'Create Account (Offline Queue)',
            ),
          ),
        ],
      ),
    );
  }
}
