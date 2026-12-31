import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validation/auth_validators.dart';
import '../data/member_repository.dart';
import '../domain/member_profile.dart';

/// Modal bottom sheet supporting both **Add Member** and **Edit Member**.
class MemberFormSheet extends StatefulWidget {
  const MemberFormSheet({
    super.key,
    required this.repository,
    required this.zones,
    this.existing,
  });

  final MemberRepository repository;
  final List<PatrolZoneOption> zones;
  final MemberProfile? existing;

  static Future<MemberProfile?> show(
    BuildContext context, {
    required MemberRepository repository,
    required List<PatrolZoneOption> zones,
    MemberProfile? existing,
  }) {
    return showModalBottomSheet<MemberProfile>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardBlueGrey,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => MemberFormSheet(
        repository: repository,
        zones: zones,
        existing: existing,
      ),
    );
  }

  @override
  State<MemberFormSheet> createState() => _MemberFormSheetState();
}

class _MemberFormSheetState extends State<MemberFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  final TextEditingController _passwordCtrl = TextEditingController();

  late UserRole _role;
  String? _zoneId;
  late bool _isActive;
  bool _saving = false;
  bool _obscurePassword = true;
  String? _error;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _usernameCtrl = TextEditingController(text: e?.username ?? '');
    _emailCtrl = TextEditingController(text: e?.email ?? '');
    _phoneCtrl = TextEditingController(text: e?.phone ?? '');
    _role = e?.role ?? UserRole.member;
    _zoneId = e?.zoneId ?? (widget.zones.isNotEmpty ? widget.zones.first.id : null);
    _isActive = e?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);
    try {
      final MemberProfile saved;
      if (_isEditing) {
        saved = await widget.repository.updateMember(
          id: widget.existing!.id,
          name: _nameCtrl.text,
          username: _usernameCtrl.text,
          email: _emailCtrl.text,
          role: _role,
          zoneId: _zoneId,
          phone: _phoneCtrl.text,
          isActive: _isActive,
        );
      } else {
        saved = await widget.repository.addMember(
          name: _nameCtrl.text,
          username: _usernameCtrl.text,
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
          role: _role,
          zoneId: _zoneId,
          phone: _phoneCtrl.text,
          isActive: _isActive,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } on MemberException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isEditing ? 'Edit Member' : 'Add Member',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppTheme.textWhite,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              if (_error != null) ...[
                Text(_error!, style: const TextStyle(color: AppTheme.dangerColor)),
                const SizedBox(height: 10),
              ],
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: AuthValidators.validateName,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _usernameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Username',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                validator: AuthValidators.validateUsername,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: AuthValidators.validateEmail,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone (optional)',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: AuthValidators.validatePhone,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<UserRole>(
                initialValue: _role,
                decoration: const InputDecoration(
                  labelText: 'Role',
                  prefixIcon: Icon(Icons.admin_panel_settings_outlined),
                ),
                items: UserRole.values
                    .map((r) => DropdownMenuItem(value: r, child: Text(r.label)))
                    .toList(),
                onChanged: (r) {
                  if (r != null) setState(() => _role = r);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: _zoneId,
                decoration: const InputDecoration(
                  labelText: 'Area / Patrol Zone',
                  prefixIcon: Icon(Icons.map_outlined),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Unassigned'),
                  ),
                  ...widget.zones.map(
                    (z) => DropdownMenuItem<String?>(
                      value: z.id,
                      child: Text(z.name),
                    ),
                  ),
                ],
                onChanged: (z) => setState(() => _zoneId = z),
              ),
              if (!_isEditing) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Initial Password',
                    helperText: 'Stored only as a salted SHA-256 hash',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword ? Icons.visibility_off : Icons.visibility,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: AuthValidators.validatePassword,
                ),
              ],
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active Account'),
                value: _isActive,
                onChanged: (v) => setState(() => _isActive = v),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: Icon(_isEditing ? Icons.save_outlined : Icons.person_add_outlined),
                label: Text(
                  _saving
                      ? 'Saving...'
                      : (_isEditing ? 'Save Changes' : 'Add Member'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
