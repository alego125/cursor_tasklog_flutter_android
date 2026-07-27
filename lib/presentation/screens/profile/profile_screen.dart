import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../app/theme/app_theme.dart';
import '../../../domain/models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/projects_provider.dart';
import '../../providers/theme_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jc = context.jc;
    final user = ref.watch(authProvider).user;
    final projectsState = ref.watch(projectsProvider);
    final themeMode = ref.watch(themeModeProvider);

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final stats = _computeStats(projectsState.projects);
    final biometricEnabled = ref.watch(authProvider).biometricEnabled;

    return Scaffold(
      backgroundColor: jc.bgBase,
      appBar: AppBar(
        backgroundColor: jc.bgBase,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: jc.textPrimary),
          onPressed: () => context.go('/home'),
        ),
        title: Text(
          'Perfil',
          style: GoogleFonts.dmSerifDisplay(
            color: jc.textPrimary,
            fontSize: 20,
          ),
        ),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AvatarCard(user: user, jc: jc),
            const SizedBox(height: 20),
            _StatsRow(stats: stats, jc: jc),
            const SizedBox(height: 24),
            _SectionLabel(label: 'Configuración', jc: jc),
            const SizedBox(height: 10),
            _ThemeSelector(jc: jc, current: themeMode, ref: ref),
            const SizedBox(height: 8),
            _BiometricTile(jc: jc, enabled: biometricEnabled, ref: ref),
            const SizedBox(height: 8),
            _SectionLabel(label: 'Cuenta', jc: jc),
            const SizedBox(height: 10),
            _InfoTile(jc: jc, icon: Icons.person_outline, label: 'Nombre', value: user.name),
            _Divider(jc: jc),
            _InfoTile(jc: jc, icon: Icons.alternate_email, label: 'Usuario', value: '@${user.username}'),
            _Divider(jc: jc),
            _InfoTile(jc: jc, icon: Icons.email_outlined, label: 'Correo', value: user.email),
            const SizedBox(height: 24),
            _LogoutButton(jc: jc, onLogout: () async {
              await ref.read(authProvider.notifier).logout();
            }),
            const SizedBox(height: 32),
            Center(
              child: Text(
                'TaskLog v1.0',
                style: GoogleFonts.dmMono(
                  color: jc.textFaint,
                  fontSize: 11,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  _ProfileStats _computeStats(List<AppProject> projects) {
    int totalTasks = 0;
    int doneTasks = 0;
    for (final p in projects) {
      totalTasks += p.tasks.length;
      doneTasks += p.tasks.where((t) => t.done).length;
    }
    return _ProfileStats(
      projects: projects.length,
      totalTasks: totalTasks,
      doneTasks: doneTasks,
    );
  }
}

// ── Avatar Card ──────────────────────────────────────────────────

class _AvatarCard extends StatelessWidget {
  const _AvatarCard({required this.user, required this.jc});
  final AppUser user;
  final JapandiColors jc;

  @override
  Widget build(BuildContext context) {
    final initial = user.name.isNotEmpty ? user.name[0].toUpperCase() : '?';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: jc.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: jc.borderSoft),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: jc.accent,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                initial,
                style: GoogleFonts.dmSerifDisplay(
                  color: Colors.white,
                  fontSize: 28,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: GoogleFonts.plusJakartaSans(
                    color: jc.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '@${user.username}',
                  style: GoogleFonts.dmMono(
                    color: jc.accent,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user.email,
                  style: GoogleFonts.plusJakartaSans(
                    color: jc.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Stats Row ────────────────────────────────────────────────────

class _ProfileStats {
  const _ProfileStats({
    required this.projects,
    required this.totalTasks,
    required this.doneTasks,
  });
  final int projects;
  final int totalTasks;
  final int doneTasks;
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.stats, required this.jc});
  final _ProfileStats stats;
  final JapandiColors jc;

  @override
  Widget build(BuildContext context) {
    final pct = stats.totalTasks == 0
        ? 0.0
        : stats.doneTasks / stats.totalTasks;

    return Row(
      children: [
        _StatCard(jc: jc, value: '${stats.projects}', label: 'Proyectos', color: jc.accent),
        const SizedBox(width: 10),
        _StatCard(jc: jc, value: '${stats.totalTasks}', label: 'Tareas', color: jc.textSec),
        const SizedBox(width: 10),
        _StatCard(
          jc: jc,
          value: '${(pct * 100).round()}%',
          label: 'Completadas',
          color: const Color(0xFF4A8A70),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.jc,
    required this.value,
    required this.label,
    required this.color,
  });
  final JapandiColors jc;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: jc.bgSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: jc.borderSoft),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: GoogleFonts.dmSerifDisplay(
                color: color,
                fontSize: 24,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                color: jc.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Settings Tile ────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, required this.jc});
  final String label;
  final JapandiColors jc;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: GoogleFonts.dmMono(
        color: jc.textFaint,
        fontSize: 10,
        letterSpacing: 1.5,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

// ── Theme Selector ────────────────────────────────────────────────

// ── Biometric tile ────────────────────────────────────────────────

class _BiometricTile extends StatelessWidget {
  const _BiometricTile({
    required this.jc,
    required this.enabled,
    required this.ref,
  });
  final JapandiColors jc;
  final bool enabled;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: jc.bgSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: jc.borderSoft),
      ),
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        secondary: Icon(
          Icons.fingerprint,
          color: enabled ? jc.accent : jc.textMuted,
          size: 22,
        ),
        title: Text('Acceso biométrico',
            style: GoogleFonts.plusJakartaSans(
              color: jc.textPrimary, fontSize: 14, fontWeight: FontWeight.w500,
            )),
        subtitle: Text(
          enabled ? 'Activado — huella / reconocimiento facial' : 'Desactivado',
          style: GoogleFonts.dmMono(
              color: enabled ? jc.accent : jc.textFaint, fontSize: 10),
        ),
        value: enabled,
        activeColor: jc.accent,
        onChanged: (val) async {
          if (val) {
            // Enable: user must re-enter password to save credentials
            _showEnableBiometricDialog(context);
          } else {
            await ref.read(authProvider.notifier).disableBiometric();
          }
        },
      ),
    );
  }

  void _showEnableBiometricDialog(BuildContext context) {
    final passCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: jc.bgSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Activar biometría',
            style: GoogleFonts.plusJakartaSans(
                color: jc.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Confirmá tu contraseña para activar el acceso biométrico.',
                style: GoogleFonts.plusJakartaSans(
                    color: jc.textSec, fontSize: 13, height: 1.4)),
            const SizedBox(height: 14),
            TextField(
              controller: passCtrl,
              obscureText: true,
              autofocus: true,
              style: GoogleFonts.plusJakartaSans(color: jc.textPrimary, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Contraseña',
                filled: true,
                fillColor: jc.bgElevated,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: jc.borderSoft)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: jc.borderSoft)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: jc.accent, width: 1.5)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancelar',
                style: GoogleFonts.plusJakartaSans(color: jc.textMuted, fontSize: 14)),
          ),
          TextButton(
            onPressed: () async {
              final pass = passCtrl.text;
              if (pass.isEmpty) return;
              Navigator.of(ctx).pop();
              final authNotifier = ref.read(authProvider.notifier);
              final user = ref.read(authProvider).user;
              if (user != null) {
                await authNotifier.enableBiometric(user.username, pass);
              }
            },
            child: Text('Activar',
                style: GoogleFonts.plusJakartaSans(
                    color: jc.accent, fontSize: 14, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

// ── Theme selector ────────────────────────────────────────────────

class _ThemeSelector extends StatelessWidget {
  const _ThemeSelector({
    required this.jc,
    required this.current,
    required this.ref,
  });
  final JapandiColors jc;
  final ThemeMode current;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: jc.bgSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: jc.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.palette_outlined, color: jc.textMuted, size: 18),
              const SizedBox(width: 12),
              Text('Tema',
                  style: GoogleFonts.plusJakartaSans(
                      color: jc.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _ThemeOption(
                jc: jc,
                icon: Icons.light_mode_outlined,
                label: 'Claro',
                selected: current == ThemeMode.light,
                onTap: () => ref
                    .read(themeModeProvider.notifier)
                    .setMode(ThemeMode.light),
              ),
              const SizedBox(width: 8),
              _ThemeOption(
                jc: jc,
                icon: Icons.dark_mode_outlined,
                label: 'Oscuro',
                selected: current == ThemeMode.dark,
                onTap: () => ref
                    .read(themeModeProvider.notifier)
                    .setMode(ThemeMode.dark),
              ),
              const SizedBox(width: 8),
              _ThemeOption(
                jc: jc,
                icon: Icons.brightness_auto_outlined,
                label: 'Sistema',
                selected: current == ThemeMode.system,
                onTap: () => ref
                    .read(themeModeProvider.notifier)
                    .setMode(ThemeMode.system),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.jc,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final JapandiColors jc;
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? jc.accent.withValues(alpha: 0.12) : jc.bgElevated,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? jc.accent : jc.borderSoft,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon,
                  size: 18,
                  color: selected ? jc.accent : jc.textMuted),
              const SizedBox(height: 4),
              Text(label,
                  style: GoogleFonts.plusJakartaSans(
                    color: selected ? jc.accent : jc.textMuted,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.jc,
    required this.icon,
    required this.label,
    this.trailing,
    this.onTap,
  });
  final JapandiColors jc;
  final IconData icon;
  final String label;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: jc.bgSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: jc.borderSoft),
        ),
        child: Row(
          children: [
            Icon(icon, color: jc.textMuted, size: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  color: jc.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.jc,
    required this.icon,
    required this.label,
    required this.value,
  });
  final JapandiColors jc;
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: Row(
        children: [
          Icon(icon, color: jc.textMuted, size: 16),
          const SizedBox(width: 12),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              color: jc.textMuted,
              fontSize: 13,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              color: jc.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider({required this.jc});
  final JapandiColors jc;

  @override
  Widget build(BuildContext context) {
    return Divider(
      color: jc.borderSoft,
      height: 1,
      thickness: 1,
    );
  }
}

// ── Logout Button ────────────────────────────────────────────────

class _LogoutButton extends StatelessWidget {
  const _LogoutButton({required this.jc, required this.onLogout});
  final JapandiColors jc;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onLogout,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: jc.bgSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFDC2626).withOpacity(0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.logout, color: Color(0xFFDC2626), size: 16),
            const SizedBox(width: 8),
            Text(
              'Cerrar sesión',
              style: GoogleFonts.plusJakartaSans(
                color: const Color(0xFFDC2626),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
