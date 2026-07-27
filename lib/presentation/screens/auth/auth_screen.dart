import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../app/theme/app_theme.dart';
import '../../providers/auth_provider.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  int _activeTab = 0;

  // Login controllers
  final _loginUser = TextEditingController();
  final _loginPass = TextEditingController();
  bool _loginPassVisible = false;

  // Register controllers
  final _regName     = TextEditingController();
  final _regUsername = TextEditingController();
  final _regEmail    = TextEditingController();
  final _regPass     = TextEditingController();
  bool _regPassVisible = false;

  bool _biometricHardwareAvailable = false;
  bool _biometricLoading = false;

  @override
  void initState() {
    super.initState();
    _checkBiometricHardware();
  }

  Future<void> _checkBiometricHardware() async {
    final available =
        await ref.read(authProvider.notifier).isBiometricAvailable();
    if (mounted) setState(() => _biometricHardwareAvailable = available);
  }

  @override
  void dispose() {
    _loginUser.dispose();
    _loginPass.dispose();
    _regName.dispose();
    _regUsername.dispose();
    _regEmail.dispose();
    _regPass.dispose();
    super.dispose();
  }

  Future<void> _doLogin() async {
    final username = _loginUser.text.trim();
    final password = _loginPass.text;
    await ref.read(authProvider.notifier).login(username, password);
  }

  Future<void> _doRegister() async {
    await ref.read(authProvider.notifier).register(
          _regName.text.trim(),
          _regUsername.text.trim(),
          _regEmail.text.trim(),
          _regPass.text,
        );
  }

  Future<void> _doBiometricLogin() async {
    setState(() => _biometricLoading = true);
    await ref.read(authProvider.notifier).loginWithBiometric();
    if (mounted) setState(() => _biometricLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final jc      = context.jc;
    final isDark  = Theme.of(context).brightness == Brightness.dark;
    final auth    = ref.watch(authProvider);
    final loading = auth.isLoading;
    final error   = auth.error;
    final showBiometricBtn =
        _biometricHardwareAvailable && auth.biometricEnabled;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [const Color(0xFF1E1A15), const Color(0xFF2A241C), const Color(0xFF332B22)]
                : [const Color(0xFFF5F0E8), const Color(0xFFEDE8DF), const Color(0xFFE6E0D4)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Logo ──────────────────────────────────────────
                  Container(
                    width: 72, height: 72,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                              alpha: isDark ? 0.4 : 0.18),
                          blurRadius: 20, offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.asset(
                        'assets/images/app_icon.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Cursor',
                      style: GoogleFonts.dmSerifDisplay(
                        color: jc.textPrimary, fontSize: 26,
                        fontWeight: FontWeight.w400,
                      )),
                  const SizedBox(height: 4),
                  Text('Gestión de proyectos y tareas',
                      style: GoogleFonts.dmMono(
                        color: jc.textMuted, fontSize: 11, letterSpacing: 0.5,
                      )),
                  const SizedBox(height: 32),

                  // ── Biometric quick-login (shown above card) ──────
                  if (showBiometricBtn) ...[
                    _BiometricLoginButton(
                      loading: _biometricLoading,
                      jc: jc,
                      onTap: _doBiometricLogin,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: Divider(color: jc.borderSoft)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text('o ingresá con tu cuenta',
                              style: GoogleFonts.dmMono(
                                color: jc.textFaint, fontSize: 10,
                                letterSpacing: 0.3,
                              )),
                        ),
                        Expanded(child: Divider(color: jc.borderSoft)),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],

                  // ── Auth card ─────────────────────────────────────
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxWidth: 400),
                    decoration: BoxDecoration(
                      color: jc.bgSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: jc.borderSoft),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                              alpha: isDark ? 0.3 : 0.06),
                          blurRadius: 30, offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Custom tab bar — no PageView/TabBarView
                        Container(
                          decoration: BoxDecoration(
                            color: jc.bgElevated,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(16),
                              topRight: Radius.circular(16),
                            ),
                          ),
                          child: Row(
                            children: [
                              _AuthTab(
                                label: 'Ingresar',
                                selected: _activeTab == 0,
                                jc: jc,
                                onTap: () {
                                  setState(() => _activeTab = 0);
                                  ref.read(authProvider.notifier).clearError();
                                },
                                isFirst: true,
                              ),
                              _AuthTab(
                                label: 'Registrarse',
                                selected: _activeTab == 1,
                                jc: jc,
                                onTap: () {
                                  setState(() => _activeTab = 1);
                                  ref.read(authProvider.notifier).clearError();
                                },
                                isFirst: false,
                              ),
                            ],
                          ),
                        ),
                        // Content — AnimatedSwitcher, no PageView inside
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          transitionBuilder: (child, anim) =>
                              FadeTransition(opacity: anim, child: child),
                          child: KeyedSubtree(
                            key: ValueKey(_activeTab),
                            child: _activeTab == 0
                                ? _buildLoginTab(jc, loading)
                                : SingleChildScrollView(
                                    child: _buildRegisterTab(jc, loading)),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── Error ─────────────────────────────────────────
                  if (error != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(maxWidth: 400),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: const Color(0xFFDC2626)
                                .withValues(alpha: 0.3)),
                      ),
                      child: Text(error,
                          style: GoogleFonts.plusJakartaSans(
                            color: const Color(0xFFDC2626), fontSize: 13,
                          )),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginTab(JapandiColors jc, bool loading) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _JapandiField(
              controller: _loginUser,
              hint: 'Usuario o email',
              label: 'Usuario',
              jc: jc,
            ),
            const SizedBox(height: 12),
            _JapandiField(
              controller: _loginPass,
              hint: '••••••',
              label: 'Contraseña',
              jc: jc,
              obscure: !_loginPassVisible,
              suffix: IconButton(
                icon: Icon(
                  _loginPassVisible ? Icons.visibility_off : Icons.visibility,
                  size: 18, color: jc.textMuted,
                ),
                onPressed: () =>
                    setState(() => _loginPassVisible = !_loginPassVisible),
              ),
            ),
            const SizedBox(height: 20),
            _JapandiButton(
              label: 'Ingresar',
              loading: loading,
              jc: jc,
              onTap: _doLogin,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRegisterTab(JapandiColors jc, bool loading) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _JapandiField(
              controller: _regName, hint: 'Tu nombre', label: 'Nombre',
              jc: jc),
          const SizedBox(height: 10),
          _JapandiField(
              controller: _regUsername,
              hint: 'sin espacios ni símbolos',
              label: 'Usuario',
              jc: jc),
          const SizedBox(height: 10),
          _JapandiField(
            controller: _regEmail,
            hint: 'correo@ejemplo.com',
            label: 'Email',
            jc: jc,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 10),
          _JapandiField(
            controller: _regPass,
            hint: 'Mínimo 6 caracteres',
            label: 'Contraseña',
            jc: jc,
            obscure: !_regPassVisible,
            suffix: IconButton(
              icon: Icon(
                  _regPassVisible ? Icons.visibility_off : Icons.visibility,
                  size: 18, color: jc.textMuted),
              onPressed: () =>
                  setState(() => _regPassVisible = !_regPassVisible),
            ),
          ),
          const SizedBox(height: 18),
          _JapandiButton(
              label: 'Crear cuenta',
              loading: loading,
              jc: jc,
              onTap: _doRegister),
        ],
      ),
    );
  }
}

// ── Biometric button ──────────────────────────────────────────────

class _BiometricLoginButton extends StatelessWidget {
  const _BiometricLoginButton({
    required this.loading,
    required this.jc,
    required this.onTap,
  });
  final bool loading;
  final JapandiColors jc;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 60,
        decoration: BoxDecoration(
          color: jc.bgSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: jc.accent.withValues(alpha: 0.5), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: jc.accent.withValues(alpha: 0.12),
              blurRadius: 16, offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: loading ? null : onTap,
            child: Center(
              child: loading
                  ? SizedBox(
                      width: 22, height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(jc.accent),
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.fingerprint, size: 28, color: jc.accent),
                        const SizedBox(width: 10),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Ingresar con biometría',
                                style: GoogleFonts.plusJakartaSans(
                                  color: jc.textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                )),
                            Text('Huella dactilar o reconocimiento facial',
                                style: GoogleFonts.dmMono(
                                  color: jc.textMuted, fontSize: 10,
                                )),
                          ],
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Custom tab button (replaces TabBar/TabBarView to avoid PageView) ─

class _AuthTab extends StatelessWidget {
  const _AuthTab({
    required this.label,
    required this.selected,
    required this.jc,
    required this.onTap,
    required this.isFirst,
  });

  final String label;
  final bool selected;
  final JapandiColors jc;
  final VoidCallback onTap;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.only(
              topLeft: isFirst ? const Radius.circular(16) : Radius.zero,
              topRight: isFirst ? Radius.zero : const Radius.circular(16),
            ),
            border: Border(
              bottom: BorderSide(
                color: selected ? jc.accent : jc.borderSoft,
                width: selected ? 2 : 1,
              ),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                color: selected ? jc.textPrimary : jc.textMuted,
                fontSize: 13,
                fontWeight:
                    selected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Componentes reutilizables del design system ───────────────────

class _JapandiField extends StatefulWidget {
  const _JapandiField({
    required this.controller,
    required this.hint,
    required this.label,
    required this.jc,
    this.obscure = false,
    this.suffix,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String hint;
  final String label;
  final JapandiColors jc;
  final bool obscure;
  final Widget? suffix;
  final TextInputType? keyboardType;

  @override
  State<_JapandiField> createState() => _JapandiFieldState();
}

class _JapandiFieldState extends State<_JapandiField> {
  late final FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _focus = FocusNode();
    _focus.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (!_focus.hasFocus) return;
    // Android auto-selects all text when a field gains focus.
    // Collapse any such selection to cursor-at-end after the frame settles.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctrl = widget.controller;
      final sel = ctrl.selection;
      if (!sel.isCollapsed &&
          sel.start == 0 &&
          sel.end == ctrl.text.length &&
          ctrl.text.isNotEmpty) {
        ctrl.selection = TextSelection.collapsed(offset: ctrl.text.length);
      }
    });
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final jc = widget.jc;
    return TextField(
      controller: widget.controller,
      focusNode: _focus,
      obscureText: widget.obscure,
      keyboardType: widget.keyboardType,
      style: GoogleFonts.plusJakartaSans(color: jc.textPrimary, fontSize: 13),
      decoration: InputDecoration(
        hintText: widget.hint,
        labelText: widget.label,
        suffixIcon: widget.suffix,
        filled: true,
        fillColor: jc.bgElevated,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: jc.borderSoft),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: jc.borderSoft),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: jc.accent, width: 1.5),
        ),
        hintStyle:
            GoogleFonts.plusJakartaSans(color: jc.textMuted, fontSize: 13),
        labelStyle:
            GoogleFonts.plusJakartaSans(color: jc.textSec, fontSize: 12),
        floatingLabelStyle:
            GoogleFonts.plusJakartaSans(color: jc.accent, fontSize: 12),
      ),
    );
  }
}

class _JapandiButton extends StatelessWidget {
  const _JapandiButton({
    required this.label,
    required this.loading,
    required this.jc,
    required this.onTap,
  });

  final String label;
  final bool loading;
  final JapandiColors jc;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      height: 44,
      decoration: BoxDecoration(
        color: jc.btnPrimary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: loading ? null : onTap,
          child: Center(
            child: loading
                ? SizedBox(
                    width: 18, height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(jc.btnPrimaryText),
                    ),
                  )
                : Text(label,
                    style: GoogleFonts.plusJakartaSans(
                      color: jc.btnPrimaryText,
                      fontSize: 13, fontWeight: FontWeight.w600,
                    )),
          ),
        ),
      ),
    );
  }
}
