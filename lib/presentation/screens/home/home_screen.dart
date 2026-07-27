import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../domain/models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/projects_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/project_card.dart';
import '../../../data/api_client.dart';

// ── HomeScreen ───────────────────────────────────────────────────

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _search = '';
  String _viewMode = 'projects'; // projects | tasks | bitacoras
  bool _showDone = true;

  // ── Filters ─────────────────────────────────────────────────────
  String? _activeStatFilter; // null | 'overdue' | 'warning' | 'done'
  String _dateFilter = 'all'; // 'all' | 'today' | 'week' | 'month'
  int? _projectIdFilter; // null = all projects
  bool _showAdvancedFilters = false;

  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _showScrollTop = false;

  final Map<int, bool> _collapsed = {};

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(() {
      final show = _scrollCtrl.offset > 200;
      if (show != _showScrollTop) setState(() => _showScrollTop = show);
    });
    Future.microtask(() => ref.read(projectsProvider.notifier).load());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  bool get _hasActiveFilter =>
      _activeStatFilter != null ||
      _dateFilter != 'all' ||
      _projectIdFilter != null;

  void _clearAllFilters() => setState(() {
        _activeStatFilter = null;
        _dateFilter = 'all';
        _projectIdFilter = null;
      });

  // ── Task filter helpers ──────────────────────────────────────────
  bool _taskMatchesStat(AppTask t) {
    if (_activeStatFilter == null) return true;
    final s = getTaskStatus(t.dueDate, t.done);
    return switch (_activeStatFilter!) {
      'overdue' => s == TaskStatus.overdue,
      'warning' => s == TaskStatus.warning,
      'done'    => s == TaskStatus.done,
      _         => true,
    };
  }

  bool _taskMatchesDate(AppTask t) {
    if (_dateFilter == 'all') return true;
    final now = DateTime.now();
    final ref = t.dueDate ?? t.createdAt;
    if (ref == null) return false;
    return switch (_dateFilter) {
      'today' => _sameDay(ref, now),
      'week'  => ref.isAfter(now.subtract(const Duration(days: 7))),
      'month' => ref.isAfter(DateTime(now.year, now.month, 1)),
      _       => true,
    };
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final jc = context.jc;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final projectsState = ref.watch(projectsProvider);
    final projects = projectsState.projects;

    ref.listen<ProjectsState>(projectsProvider, (prev, next) {
      if (next.error != null && next.error != prev?.error) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(next.error!,
              style: GoogleFonts.plusJakartaSans(fontSize: 13)),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: const Duration(seconds: 4),
        ));
        ref.read(projectsProvider.notifier).clearError();
      }
    });

    final user = ref.watch(authProvider).user;
    final initial = (user?.name.isNotEmpty == true)
        ? user!.name[0].toUpperCase()
        : 'U';

    // Stats
    final allTasks = projects.expand((p) => p.tasks).toList();
    final totalTasks = allTasks.length;
    final doneTasks  = allTasks.where((t) => t.done).length;
    final overdueCount = allTasks
        .where((t) => getTaskStatus(t.dueDate, t.done) == TaskStatus.overdue)
        .length;
    final warningCount = allTasks
        .where((t) => getTaskStatus(t.dueDate, t.done) == TaskStatus.warning)
        .length;

    return Scaffold(
      backgroundColor: jc.bgBase,
      body: Stack(
        children: [
          Column(
            children: [
              _buildHeader(context, jc, isDark, initial),
              Expanded(
                child: projectsState.isLoading
                    ? Center(
                        child: CircularProgressIndicator(
                            color: jc.accent, strokeWidth: 2))
                    : RefreshIndicator(
                        color: jc.accent,
                        backgroundColor: jc.bgSurface,
                        onRefresh: () =>
                            ref.read(projectsProvider.notifier).load(),
                        child: CustomScrollView(
                          controller: _scrollCtrl,
                          slivers: [
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
                              sliver: SliverList(
                                delegate: SliverChildListDelegate([
                                  _buildFilterBar(jc),
                                  const SizedBox(height: 10),
                                  _buildStatsRow(
                                      jc, totalTasks, doneTasks,
                                      overdueCount, warningCount,
                                      projects.length),
                                  if (_hasActiveFilter) ...[
                                    const SizedBox(height: 8),
                                    _buildActiveFiltersRow(jc, projects),
                                  ],
                                  const SizedBox(height: 10),
                                  if (_showAdvancedFilters) ...[
                                    _buildAdvancedFilterPanel(jc, projects),
                                    const SizedBox(height: 10),
                                  ],
                                  _buildViewTabs(jc, projects),
                                  const SizedBox(height: 14),
                                  ..._buildContent(jc, projects),
                                ]),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),

          if (_showScrollTop)
            Positioned(
              bottom: 24,
              right: 20,
              child: GestureDetector(
                onTap: () => _scrollCtrl.animateTo(
                  0,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOut,
                ),
                child: Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: jc.btnPrimary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(Icons.arrow_upward,
                      color: jc.btnPrimaryText, size: 18),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Header ───────────────────────────────────────────────────────

  Widget _buildHeader(
    BuildContext context,
    JapandiColors jc,
    bool isDark,
    String initial,
  ) {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 10,
        left: 16, right: 16, bottom: 12,
      ),
      decoration: BoxDecoration(
        color: jc.bgSurface,
        border: Border(bottom: BorderSide(color: jc.border)),
      ),
      child: Row(
        children: [
          Container(
            width: 34, height: 34,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 6, offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/images/app_icon.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cursor',
                  style: GoogleFonts.plusJakartaSans(
                    color: jc.textPrimary, fontSize: 15, fontWeight: FontWeight.w700,
                  )),
              Text('Gestión de proyectos',
                  style: GoogleFonts.dmMono(
                    color: jc.textMuted, fontSize: 10, letterSpacing: 0.3,
                  )),
            ],
          ),
          const Spacer(),
          IconButton(
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              color: jc.textMuted, size: 20,
            ),
            tooltip: isDark ? 'Tema claro' : 'Tema oscuro',
          ),
          GestureDetector(
            onTap: () => context.go('/profile'),
            child: Container(
              width: 34, height: 34,
              decoration: BoxDecoration(
                color: jc.accent, shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(initial,
                    style: GoogleFonts.plusJakartaSans(
                      color: jc.btnPrimaryText,
                      fontSize: 14, fontWeight: FontWeight.w700,
                    )),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Filter bar ───────────────────────────────────────────────────

  Widget _buildFilterBar(JapandiColors jc) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: jc.bgSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: jc.border),
      ),
      child: Row(
        children: [
          // Search field
          Expanded(
            child: Container(
              height: 38,
              decoration: BoxDecoration(
                color: jc.bgElevated,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: jc.borderSoft),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 10),
                  Icon(Icons.search, size: 15, color: jc.textMuted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _search = v),
                      style: GoogleFonts.plusJakartaSans(
                          color: jc.textPrimary, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Buscar tareas, proyectos...',
                        hintStyle: GoogleFonts.plusJakartaSans(
                            color: jc.textMuted, fontSize: 13),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  if (_search.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _searchCtrl.clear();
                        setState(() => _search = '');
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Icon(Icons.close, size: 15, color: jc.textMuted),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Completadas toggle
          GestureDetector(
            onTap: () => setState(() => _showDone = !_showDone),
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: _showDone
                    ? jc.accent.withValues(alpha: 0.1)
                    : jc.bgElevated,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _showDone
                      ? jc.accent.withValues(alpha: 0.4)
                      : jc.borderSoft,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _showDone ? Icons.check_box : Icons.check_box_outline_blank,
                    size: 14,
                    color: _showDone ? jc.accent : jc.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '✓',
                    style: GoogleFonts.plusJakartaSans(
                      color: _showDone ? jc.accent : jc.textMuted,
                      fontSize: 12, fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Advanced filters toggle
          GestureDetector(
            onTap: () =>
                setState(() => _showAdvancedFilters = !_showAdvancedFilters),
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: (_showAdvancedFilters || _hasActiveFilter)
                    ? jc.accent.withValues(alpha: 0.1)
                    : jc.bgElevated,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: (_showAdvancedFilters || _hasActiveFilter)
                      ? jc.accent.withValues(alpha: 0.4)
                      : jc.borderSoft,
                ),
              ),
              child: Icon(
                Icons.tune_rounded,
                size: 16,
                color: (_showAdvancedFilters || _hasActiveFilter)
                    ? jc.accent
                    : jc.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Advanced filter panel ─────────────────────────────────────────

  Widget _buildAdvancedFilterPanel(
      JapandiColors jc, List<AppProject> projects) {
    final dateOptions = [
      ('all', 'Todo'),
      ('today', 'Hoy'),
      ('week', 'Esta semana'),
      ('month', 'Este mes'),
    ];

    final activeProjects = projects.where((p) => !p.archived).toList();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: jc.bgSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: jc.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_month_outlined,
                  size: 13, color: jc.textMuted),
              const SizedBox(width: 6),
              Text('Fecha de vencimiento',
                  style: GoogleFonts.dmMono(
                    color: jc.textMuted, fontSize: 10, letterSpacing: 0.5,
                  )),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: dateOptions.map((opt) {
              final active = _dateFilter == opt.$1;
              return GestureDetector(
                onTap: () => setState(() => _dateFilter = opt.$1),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: active
                        ? jc.accent.withValues(alpha: 0.12)
                        : jc.bgElevated,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: active ? jc.accent : jc.borderSoft,
                      width: active ? 1.5 : 1,
                    ),
                  ),
                  child: Text(opt.$2,
                      style: GoogleFonts.plusJakartaSans(
                        color: active ? jc.accent : jc.textMuted,
                        fontSize: 12,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                      )),
                ),
              );
            }).toList(),
          ),

          if (activeProjects.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.folder_outlined, size: 13, color: jc.textMuted),
                const SizedBox(width: 6),
                Text('Proyecto',
                    style: GoogleFonts.dmMono(
                      color: jc.textMuted, fontSize: 10, letterSpacing: 0.5,
                    )),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              decoration: BoxDecoration(
                color: _projectIdFilter != null
                    ? jc.accent.withValues(alpha: 0.08)
                    : jc.bgElevated,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _projectIdFilter != null ? jc.accent : jc.borderSoft,
                  width: _projectIdFilter != null ? 1.5 : 1,
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int?>(
                  value: _projectIdFilter,
                  isExpanded: true,
                  dropdownColor: jc.bgSurface,
                  style: GoogleFonts.plusJakartaSans(
                    color: _projectIdFilter != null ? jc.accent : jc.textSec,
                    fontSize: 13,
                    fontWeight: _projectIdFilter != null
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                  icon: Icon(Icons.keyboard_arrow_down,
                      size: 18, color: jc.textMuted),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Todos los proyectos',
                          style: GoogleFonts.plusJakartaSans(
                              color: jc.textSec, fontSize: 13)),
                    ),
                    ...activeProjects.map((p) => DropdownMenuItem<int?>(
                          value: p.id,
                          child: Row(
                            children: [
                              Container(
                                width: 8, height: 8,
                                decoration: BoxDecoration(
                                    color: p.color, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 8),
                              Text(p.name,
                                  style: GoogleFonts.plusJakartaSans(
                                      color: jc.textPrimary, fontSize: 13)),
                            ],
                          ),
                        )),
                  ],
                  onChanged: (val) => setState(() => _projectIdFilter = val),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Active filters pills row ──────────────────────────────────────

  Widget _buildActiveFiltersRow(
      JapandiColors jc, List<AppProject> projects) {
    return Row(
      children: [
        Icon(Icons.filter_list, size: 13, color: jc.accent),
        const SizedBox(width: 6),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                if (_activeStatFilter != null)
                  _FilterPill(
                    label: switch (_activeStatFilter!) {
                      'overdue' => 'Vencidas',
                      'warning' => 'Por vencer',
                      'done'    => 'Completadas',
                      _         => _activeStatFilter!,
                    },
                    onRemove: () =>
                        setState(() => _activeStatFilter = null),
                    jc: jc,
                  ),
                if (_dateFilter != 'all') ...[
                  const SizedBox(width: 6),
                  _FilterPill(
                    label: switch (_dateFilter) {
                      'today' => 'Hoy',
                      'week'  => 'Esta semana',
                      'month' => 'Este mes',
                      _       => _dateFilter,
                    },
                    onRemove: () => setState(() => _dateFilter = 'all'),
                    jc: jc,
                  ),
                ],
                if (_projectIdFilter != null) ...[
                  const SizedBox(width: 6),
                  _FilterPill(
                    label: projects
                            .firstWhere((p) => p.id == _projectIdFilter,
                                orElse: () => projects.first)
                            .name,
                    onRemove: () =>
                        setState(() => _projectIdFilter = null),
                    jc: jc,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: _clearAllFilters,
          child: Text('Limpiar',
              style: GoogleFonts.plusJakartaSans(
                color: jc.accent, fontSize: 11, fontWeight: FontWeight.w600,
              )),
        ),
      ],
    );
  }

  // ── Stats row (interactive) ───────────────────────────────────────

  Widget _buildStatsRow(
    JapandiColors jc,
    int total,
    int done,
    int overdueCount,
    int warningCount,
    int projectCount,
  ) {
    final stats = [
      _StatItem(label: 'Total',       value: total,        color: const Color(0xFFA8D170), filter: null),
      _StatItem(label: 'Por vencer',  value: warningCount, color: TaskStatusColors.warningText, filter: 'warning'),
      _StatItem(label: 'Vencidas',    value: overdueCount, color: TaskStatusColors.overdueText, filter: 'overdue'),
      _StatItem(label: 'Completadas', value: done,         color: TaskStatusColors.doneText, filter: 'done'),
      _StatItem(label: 'Proyectos',   value: projectCount, color: const Color(0xFF7BC6D9), filter: null),
    ];

    return Row(
      children: stats.map((s) {
        final isActive = s.filter != null && _activeStatFilter == s.filter;
        final isDisabled = _activeStatFilter != null &&
            s.filter != null &&
            _activeStatFilter != s.filter;

        return Expanded(
          child: GestureDetector(
            onTap: s.filter == null
                ? null
                : () => setState(() => _activeStatFilter =
                    isActive ? null : s.filter),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: isActive
                    ? s.color.withValues(alpha: 0.12)
                    : jc.bgSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isActive
                      ? s.color
                      : s.color.withValues(alpha: 0.35),
                  width: isActive ? 1.5 : 1,
                ),
              ),
              child: Column(
                children: [
                  Text(
                    '${s.value}',
                    style: GoogleFonts.plusJakartaSans(
                      color: isDisabled
                          ? s.color.withValues(alpha: 0.35)
                          : s.color,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    s.label,
                    style: GoogleFonts.dmMono(
                      color: isDisabled ? jc.textFaint : jc.textMuted,
                      fontSize: 8,
                      letterSpacing: 0.2,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (isActive) ...[
                    const SizedBox(height: 3),
                    Container(
                      width: 16, height: 2,
                      decoration: BoxDecoration(
                        color: s.color,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ── View tabs ────────────────────────────────────────────────────

  Widget _buildViewTabs(JapandiColors jc, List<AppProject> projects) {
    final tabs = [
      ('projects',  '🗂', 'Proyectos'),
      ('tasks',     '📋', 'Tareas'),
      ('bitacoras', '💬', 'Bitácoras'),
    ];

    return Row(
      children: [
        ...tabs.map((t) {
          final active = _viewMode == t.$1;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _viewMode = t.$1),
              child: Container(
                margin: EdgeInsets.only(right: t.$1 != 'bitacoras' ? 6 : 0),
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  color: active
                      ? jc.accent.withValues(alpha: 0.08)
                      : jc.bgSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: active ? jc.accent : jc.borderSoft,
                    width: active ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(t.$2, style: const TextStyle(fontSize: 12)),
                    const SizedBox(width: 5),
                    Text(
                      t.$3,
                      style: GoogleFonts.plusJakartaSans(
                        color: active ? jc.accent : jc.textSec,
                        fontSize: 12,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: () {
            final allCollapsed = _collapsed.isEmpty ||
                _collapsed.values.every((v) => v);
            setState(() {
              for (final p in projects) {
                _collapsed[p.id] = !allCollapsed;
              }
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: jc.bgSurface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: jc.borderSoft),
            ),
            child: Icon(
              (_collapsed.isEmpty || _collapsed.values.every((v) => v))
                  ? Icons.unfold_more
                  : Icons.unfold_less,
              size: 16, color: jc.textMuted,
            ),
          ),
        ),
      ],
    );
  }

  // ── Content ──────────────────────────────────────────────────────

  List<Widget> _buildContent(JapandiColors jc, List<AppProject> projects) {
    final q = _search.toLowerCase();

    switch (_viewMode) {
      case 'projects':
        // Sort: overdue projects first, then by warning count, then by name
        var active = projects.where((p) => !p.archived).toList()
          ..sort((a, b) {
            final aDiff =
                b.overdueCount.compareTo(a.overdueCount);
            if (aDiff != 0) return aDiff;
            final wDiff = b.warningCount.compareTo(a.warningCount);
            if (wDiff != 0) return wDiff;
            return a.name.compareTo(b.name);
          });

        final archived = projects.where((p) => p.archived).toList();

        // Apply search
        if (q.isNotEmpty) {
          active = active
              .where((p) => p.name.toLowerCase().contains(q))
              .toList();
        }

        // Apply stat filter: show only projects that have matching tasks
        if (_activeStatFilter != null && _activeStatFilter != 'done') {
          active = active
              .where((p) => p.tasks.any(_taskMatchesStat))
              .toList();
        }

        // Apply project ID filter
        if (_projectIdFilter != null) {
          active = active.where((p) => p.id == _projectIdFilter).toList();
        }

        // Apply date filter
        if (_dateFilter != 'all') {
          active = active
              .where((p) => p.tasks.any(_taskMatchesDate))
              .toList();
        }

        final filteredArchived = q.isEmpty
            ? archived
            : archived
                .where((p) => p.name.toLowerCase().contains(q))
                .toList();

        return [
          _NewProjectButton(jc: jc, onTap: () => _showNewProjectSheet()),
          const SizedBox(height: 10),
          if (active.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.folder_open_outlined,
                      size: 40, color: jc.textFaint),
                  const SizedBox(height: 8),
                  Text(
                    projects.where((p) => !p.archived).isEmpty
                        ? 'Sin proyectos — ¡creá el primero!'
                        : _hasActiveFilter
                            ? 'Ningún proyecto coincide con los filtros'
                            : 'Sin resultados para "$_search"',
                    style: GoogleFonts.plusJakartaSans(
                        color: jc.textFaint, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ...active.map((p) => ProjectCard(
                key: ValueKey(p.id),
                project: p,
                initiallyCollapsed: _collapsed[p.id] ?? true,
                showDone: _showDone,
                onCollapsedChanged: (v) =>
                    setState(() => _collapsed[p.id] = v),
                onToggleTask: (taskId) => ref
                    .read(projectsProvider.notifier)
                    .toggleTask(p.id, taskId),
                onAddTask: () => _showNewTaskSheet(p.id),
                onEditProject: () => _showEditProjectSheet(p),
                onArchiveProject: () => ref
                    .read(projectsProvider.notifier)
                    .archiveProject(p.id),
                onDeleteProject: () => _confirmDeleteProject(p),
                onEditTask: (task) => _showEditTaskSheet(p.id, task),
                onDeleteTask: (taskId) =>
                    _confirmDeleteTask(p.id, taskId),
                onAddComment: (taskId, text) => ref
                    .read(projectsProvider.notifier)
                    .addComment(p.id, taskId, text),
                onEditComment: (taskId, comment) =>
                    _showEditCommentSheet(p.id, taskId, comment),
                onDeleteComment: (taskId, cid) => ref
                    .read(projectsProvider.notifier)
                    .deleteComment(p.id, taskId, cid),
                onAddNote: (text) =>
                    ref.read(projectsProvider.notifier).addNote(p.id, text),
                onEditNote: (note) => _showEditNoteSheet(p.id, note),
                onDeleteNote: (noteId) => ref
                    .read(projectsProvider.notifier)
                    .deleteNote(p.id, noteId),
                onShareProject: () => _showShareProjectSheet(p),
                onOpenDetail: () => context.push('/project/${p.id}'),
              )),
          if (filteredArchived.isNotEmpty) ...[
            const SizedBox(height: 8),
            _ArchivedSection(
              jc: jc,
              projects: filteredArchived,
              onUnarchive: (id) => ref
                  .read(projectsProvider.notifier)
                  .unarchiveProject(id),
              onDelete: (p) => _confirmDeleteProject(p),
            ),
          ],
        ];

      case 'tasks':
        var allTasks = projects
            .expand((p) => p.tasks.map((t) => (task: t, project: p)))
            .where((e) => _showDone || !e.task.done)
            .where((e) => _taskMatchesStat(e.task))
            .where((e) => _taskMatchesDate(e.task))
            .where((e) =>
                _projectIdFilter == null ||
                e.project.id == _projectIdFilter)
            .where((e) =>
                q.isEmpty ||
                e.task.title.toLowerCase().contains(q) ||
                e.project.name.toLowerCase().contains(q))
            .toList()
          ..sort((a, b) {
            const order = {
              TaskStatus.overdue: 0,
              TaskStatus.warning: 1,
              TaskStatus.ok: 2,
              TaskStatus.done: 3,
            };
            final sa = getTaskStatus(a.task.dueDate, a.task.done);
            final sb = getTaskStatus(b.task.dueDate, b.task.done);
            final cmp = (order[sa] ?? 2).compareTo(order[sb] ?? 2);
            if (cmp != 0) return cmp;
            // Within same status: newer first by id
            return b.task.id.compareTo(a.task.id);
          });

        return [
          Container(
            decoration: BoxDecoration(
              color: jc.bgSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: jc.border),
            ),
            child: Column(
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Text(
                        '📋 ${allTasks.length} tarea${allTasks.length != 1 ? "s" : ""}',
                        style: GoogleFonts.plusJakartaSans(
                          color: jc.textPrimary,
                          fontSize: 13, fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (_hasActiveFilter) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: jc.accent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text('filtrado',
                              style: GoogleFonts.dmMono(
                                  color: jc.accent, fontSize: 9)),
                        ),
                      ],
                    ],
                  ),
                ),
                Divider(height: 1, color: jc.border),
                if (allTasks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(Icons.task_outlined,
                            size: 36, color: jc.textFaint),
                        const SizedBox(height: 8),
                        Text('Sin tareas.',
                            style: GoogleFonts.plusJakartaSans(
                                color: jc.textFaint, fontSize: 13)),
                      ],
                    ),
                  ),
                ...allTasks.map((e) {
                  final status =
                      getTaskStatus(e.task.dueDate, e.task.done);
                  final statusColor = _statusColor(status);
                  return InkWell(
                    onTap: () => _showAddNoteSheet(e.project.id, e.task),
                    onLongPress: () =>
                        _showEditTaskSheet(e.project.id, e.task),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: jc.border),
                          left: BorderSide(
                              color: _statusBorderColor(status), width: 3),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: GestureDetector(
                              onTap: () => ref
                                  .read(projectsProvider.notifier)
                                  .toggleTask(e.project.id, e.task.id),
                              behavior: HitTestBehavior.opaque,
                              child: Container(
                                width: 18, height: 18,
                                decoration: BoxDecoration(
                                  color: e.task.done
                                      ? statusColor
                                      : Colors.transparent,
                                  border: Border.all(
                                      color: statusColor, width: 2),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: e.task.done
                                    ? const Icon(Icons.check,
                                        size: 12, color: Color(0xFF0F172A))
                                    : null,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        e.task.title,
                                        style: GoogleFonts.plusJakartaSans(
                                          color: e.task.done
                                              ? jc.textFaint
                                              : jc.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          decoration: e.task.done
                                              ? TextDecoration.lineThrough
                                              : null,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (e.task.description != null &&
                                    e.task.description!.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(e.task.description!,
                                      style: GoogleFonts.plusJakartaSans(
                                        color: jc.textFaint,
                                        fontSize: 11, height: 1.3,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                ],
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    _MetaItem(
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 7, height: 7,
                                            decoration: BoxDecoration(
                                              color: e.project.color,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(e.project.name,
                                              style:
                                                  GoogleFonts.plusJakartaSans(
                                                color: e.project.color,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                              )),
                                        ],
                                      ),
                                    ),
                                    if (e.task.responsible != null)
                                      _MetaItem(
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.person_outline,
                                                size: 11, color: jc.textMuted),
                                            const SizedBox(width: 2),
                                            Text(e.task.responsible!,
                                                style:
                                                    GoogleFonts.plusJakartaSans(
                                                  color: jc.textMuted,
                                                  fontSize: 11,
                                                )),
                                          ],
                                        ),
                                      ),
                                    if (e.task.dueDate != null)
                                      _MetaItem(
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                                Icons.calendar_today_outlined,
                                                size: 11,
                                                color: status ==
                                                        TaskStatus.overdue
                                                    ? TaskStatusColors
                                                        .overdueText
                                                    : status ==
                                                            TaskStatus.warning
                                                        ? TaskStatusColors
                                                            .warningText
                                                        : jc.textMuted),
                                            const SizedBox(width: 2),
                                            Text(
                                              DateFormat('dd/MM/yy')
                                                  .format(e.task.dueDate!),
                                              style:
                                                  GoogleFonts.plusJakartaSans(
                                                color: status ==
                                                        TaskStatus.overdue
                                                    ? TaskStatusColors
                                                        .overdueText
                                                    : status ==
                                                            TaskStatus.warning
                                                        ? TaskStatusColors
                                                            .warningText
                                                        : jc.textMuted,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    if (e.task.createdAt != null)
                                      _MetaItem(
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.schedule_outlined,
                                                size: 11, color: jc.textFaint),
                                            const SizedBox(width: 2),
                                            Text(
                                              DateFormat('dd/MM/yy')
                                                  .format(e.task.createdAt!),
                                              style:
                                                  GoogleFonts.plusJakartaSans(
                                                      color: jc.textFaint,
                                                      fontSize: 11),
                                            ),
                                          ],
                                        ),
                                      ),
                                    if (e.task.comments.isNotEmpty)
                                      _MetaItem(
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.chat_bubble_outline,
                                                size: 11, color: jc.textMuted),
                                            const SizedBox(width: 2),
                                            Text('${e.task.comments.length}',
                                                style:
                                                    GoogleFonts.plusJakartaSans(
                                                  color: jc.textMuted,
                                                  fontSize: 11,
                                                )),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.1),
                              border: Border.all(
                                  color: statusColor.withValues(alpha: 0.3)),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _statusLabel(status),
                              style: GoogleFonts.dmMono(
                                  color: statusColor, fontSize: 9),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ];

      case 'bitacoras':
        final allNotes = projects
            .expand((p) => p.tasks.expand((t) => t.comments.map((c) => (
                  comment: c,
                  task: t,
                  project: p,
                ))))
            .where((e) =>
                q.isEmpty ||
                e.comment.text.toLowerCase().contains(q) ||
                e.task.title.toLowerCase().contains(q))
            .where((e) =>
                _projectIdFilter == null ||
                e.project.id == _projectIdFilter)
            .toList()
          ..sort((a, b) =>
              b.comment.createdAt.compareTo(a.comment.createdAt));

        return [
          Container(
            decoration: BoxDecoration(
              color: jc.bgSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: jc.border),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  child: Text(
                    '💬 ${allNotes.length} bitácora${allNotes.length != 1 ? "s" : ""}',
                    style: GoogleFonts.plusJakartaSans(
                      color: jc.textPrimary,
                      fontSize: 13, fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Divider(height: 1, color: jc.border),
                if (allNotes.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(Icons.chat_bubble_outline,
                            size: 36, color: jc.textFaint),
                        const SizedBox(height: 8),
                        Text('Sin bitácoras.',
                            style: GoogleFonts.plusJakartaSans(
                                color: jc.textFaint, fontSize: 13)),
                      ],
                    ),
                  ),
                ...allNotes.map((e) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: jc.border),
                          left: BorderSide(
                              color: e.project.color, width: 3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 7, height: 7,
                                decoration: BoxDecoration(
                                  color: e.project.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(e.project.name,
                                    style: GoogleFonts.plusJakartaSans(
                                      color: e.project.color, fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    )),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0F2A1E),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text('Bitácora de tarea',
                                    style: GoogleFonts.dmMono(
                                      color: const Color(0xFF4ADE80),
                                      fontSize: 9,
                                    )),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(width: 12),
                              Text('› ',
                                  style: GoogleFonts.plusJakartaSans(
                                      color: jc.textMuted, fontSize: 11)),
                              Expanded(
                                child: Text(e.task.title,
                                    style: GoogleFonts.plusJakartaSans(
                                      color: jc.textSec, fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    )),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(e.comment.text,
                              style: GoogleFonts.plusJakartaSans(
                                color: jc.textPrimary,
                                fontSize: 13, height: 1.4,
                              )),
                          const SizedBox(height: 4),
                          Text(
                            '${e.comment.author} · ${_formatDate(e.comment.createdAt)}',
                            style: GoogleFonts.dmMono(
                                color: jc.textFaint, fontSize: 10),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
        ];

      default:
        return [];
    }
  }

  // ── Modal: Nuevo Proyecto ────────────────────────────────────────

  void _showNewProjectSheet() {
    final jc = context.jc;
    final nameCtrl = TextEditingController();
    int selectedColor = 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            decoration: BoxDecoration(
              color: jc.bgSurface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
              border: Border.all(color: jc.borderSoft),
            ),
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _sheetHandle(jc),
                const SizedBox(height: 20),
                Text('Nuevo Proyecto',
                    style: GoogleFonts.plusJakartaSans(
                      color: jc.textPrimary, fontSize: 16,
                      fontWeight: FontWeight.w700,
                    )),
                const SizedBox(height: 16),
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  style: GoogleFonts.plusJakartaSans(
                      color: jc.textPrimary, fontSize: 14),
                  decoration: _inputDeco('Nombre del proyecto', jc),
                ),
                const SizedBox(height: 16),
                Text('Color',
                    style: GoogleFonts.dmMono(
                        color: jc.textMuted, fontSize: 11)),
                const SizedBox(height: 10),
                _colorPicker(jc, selectedColor, (i) =>
                    setModal(() => selectedColor = i)),
                const SizedBox(height: 24),
                _sheetButtons(
                  jc: jc,
                  ctx: ctx,
                  onConfirm: () async {
                    final name = nameCtrl.text.trim();
                    if (name.isEmpty) return;
                    Navigator.of(ctx).pop();
                    final colorHex =
                        '#${ProjectColors.palette[selectedColor].value.toRadixString(16).substring(2).toUpperCase()}';
                    await ref
                        .read(projectsProvider.notifier)
                        .addProject(name, colorHex);
                  },
                  confirmLabel: 'Crear',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Modal: Nueva Tarea ───────────────────────────────────────────

  void _showNewTaskSheet(int projectId) {
    final jc = context.jc;
    final titleCtrl = TextEditingController();
    final respCtrl  = TextEditingController();
    DateTime? dueDate;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            decoration: BoxDecoration(
              color: jc.bgSurface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
              border: Border.all(color: jc.borderSoft),
            ),
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sheetHandle(jc),
                  const SizedBox(height: 20),
                  Text('Nueva Tarea',
                      style: GoogleFonts.plusJakartaSans(
                        color: jc.textPrimary, fontSize: 16,
                        fontWeight: FontWeight.w700,
                      )),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleCtrl,
                    autofocus: true,
                    style: GoogleFonts.plusJakartaSans(
                        color: jc.textPrimary, fontSize: 14),
                    decoration: _inputDeco('Título de la tarea *', jc),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: respCtrl,
                    style: GoogleFonts.plusJakartaSans(
                        color: jc.textPrimary, fontSize: 14),
                    decoration: _inputDeco('Responsable (opcional)', jc),
                  ),
                  const SizedBox(height: 10),
                  _datePicker(jc, dueDate, (d) => setModal(() => dueDate = d)),
                  const SizedBox(height: 24),
                  _sheetButtons(
                    jc: jc,
                    ctx: ctx,
                    onConfirm: () async {
                      final title = titleCtrl.text.trim();
                      if (title.isEmpty) return;
                      Navigator.of(ctx).pop();
                      final data = <String, dynamic>{'title': title};
                      final resp = respCtrl.text.trim();
                      if (resp.isNotEmpty) data['responsible'] = resp;
                      if (dueDate != null) {
                        data['due_date'] =
                            DateFormat('yyyy-MM-dd').format(dueDate!);
                      }
                      await ref
                          .read(projectsProvider.notifier)
                          .addTask(projectId, data);
                    },
                    confirmLabel: 'Agregar',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Modal: Editar Proyecto ───────────────────────────────────────

  void _showEditProjectSheet(AppProject project) {
    final jc = context.jc;
    final nameCtrl = TextEditingController(text: project.name);
    int selectedColor = ProjectColors.palette.indexWhere(
      (c) => '#${c.value.toRadixString(16).substring(2).toUpperCase()}' ==
          project.colorHex.toUpperCase(),
    );
    if (selectedColor < 0) selectedColor = 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            decoration: BoxDecoration(
              color: jc.bgSurface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
              border: Border.all(color: jc.borderSoft),
            ),
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _sheetHandle(jc),
                const SizedBox(height: 20),
                Text('Editar Proyecto',
                    style: GoogleFonts.plusJakartaSans(
                      color: jc.textPrimary, fontSize: 16,
                      fontWeight: FontWeight.w700,
                    )),
                const SizedBox(height: 16),
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  style: GoogleFonts.plusJakartaSans(
                      color: jc.textPrimary, fontSize: 14),
                  decoration: _inputDeco('Nombre del proyecto', jc),
                ),
                const SizedBox(height: 16),
                Text('Color',
                    style: GoogleFonts.dmMono(
                        color: jc.textMuted, fontSize: 11)),
                const SizedBox(height: 10),
                _colorPicker(jc, selectedColor,
                    (i) => setModal(() => selectedColor = i)),
                const SizedBox(height: 24),
                _sheetButtons(
                  jc: jc,
                  ctx: ctx,
                  onConfirm: () async {
                    final name = nameCtrl.text.trim();
                    if (name.isEmpty) return;
                    Navigator.of(ctx).pop();
                    final colorHex =
                        '#${ProjectColors.palette[selectedColor].value.toRadixString(16).substring(2).toUpperCase()}';
                    await ref.read(projectsProvider.notifier)
                        .editProject(project.id, name, colorHex);
                  },
                  confirmLabel: 'Guardar',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Confirmar Eliminar Proyecto ──────────────────────────────────

  void _confirmDeleteProject(AppProject project) {
    final jc = context.jc;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: jc.bgSurface,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Eliminar proyecto',
            style: GoogleFonts.plusJakartaSans(
              color: jc.textPrimary, fontSize: 16,
              fontWeight: FontWeight.w700,
            )),
        content: Text(
          '¿Eliminar "${project.name}"? Se borrarán todas sus tareas. Esta acción no se puede deshacer.',
          style: GoogleFonts.plusJakartaSans(
              color: jc.textSec, fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancelar',
                style: GoogleFonts.plusJakartaSans(
                    color: jc.textMuted, fontSize: 14)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await ref
                  .read(projectsProvider.notifier)
                  .deleteProject(project.id);
            },
            child: Text('Eliminar',
                style: GoogleFonts.plusJakartaSans(
                  color: const Color(0xFFDC2626),
                  fontSize: 14, fontWeight: FontWeight.w600,
                )),
          ),
        ],
      ),
    );
  }

  // ── Modal: Editar Tarea (completo) ───────────────────────────────

  void _showEditTaskSheet(int projectId, AppTask task) {
    final jc = context.jc;
    final titleCtrl = TextEditingController(text: task.title);
    final descCtrl = TextEditingController(text: task.description ?? '');
    final responsibleCtrl = TextEditingController(text: task.responsible ?? '');
    DateTime? dueDate = task.dueDate;
    DateTime? createdAt = task.createdAt;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            decoration: BoxDecoration(
              color: jc.bgSurface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
              border: Border.all(color: jc.borderSoft),
            ),
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sheetHandle(jc),
                  const SizedBox(height: 16),
                  Text('Editar Tarea',
                      style: GoogleFonts.plusJakartaSans(
                        color: jc.textPrimary, fontSize: 16,
                        fontWeight: FontWeight.w700,
                      )),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleCtrl,
                    autofocus: true,
                    style: GoogleFonts.plusJakartaSans(
                        color: jc.textPrimary, fontSize: 14),
                    decoration: _inputDeco('Título de la tarea', jc),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    maxLines: 3,
                    style: GoogleFonts.plusJakartaSans(
                        color: jc.textPrimary, fontSize: 14),
                    decoration: _inputDeco('Descripción (opcional)', jc),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: responsibleCtrl,
                    style: GoogleFonts.plusJakartaSans(
                        color: jc.textPrimary, fontSize: 14),
                    decoration: _inputDeco('Responsable (opcional)', jc),
                  ),
                  const SizedBox(height: 10),
                  _datePicker(jc, dueDate,
                      (d) => setModal(() => dueDate = d),
                      label: 'Fecha límite (opcional)'),
                  const SizedBox(height: 10),
                  _datePicker(jc, createdAt,
                      (d) => setModal(() => createdAt = d),
                      label: 'Fecha de creación', icon: Icons.schedule_outlined,
                      allowClear: false),
                  const SizedBox(height: 24),
                  _sheetButtons(
                    jc: jc,
                    ctx: ctx,
                    onConfirm: () async {
                      final title = titleCtrl.text.trim();
                      if (title.isEmpty) return;
                      Navigator.of(ctx).pop();
                      final data = <String, dynamic>{'title': title};
                      final desc = descCtrl.text.trim();
                      data['description'] = desc.isEmpty ? null : desc;
                      final resp = responsibleCtrl.text.trim();
                      data['responsible'] = resp.isEmpty ? null : resp;
                      data['due_date'] = dueDate != null
                          ? DateFormat('yyyy-MM-dd').format(dueDate!)
                          : null;
                      if (createdAt != null) {
                        data['created_at'] = createdAt!.toIso8601String();
                      }
                      await ref
                          .read(projectsProvider.notifier)
                          .editTask(projectId, task.id, data);
                    },
                    confirmLabel: 'Guardar',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Modal: Compartir Proyecto ────────────────────────────────────

  void _showShareProjectSheet(AppProject project) {
    final jc = context.jc;
    final searchCtrl = TextEditingController();
    List<AppUser> results = [];
    bool searching = false;
    String? searchError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          Future<void> doSearch(String q) async {
            if (q.trim().isEmpty) {
              setModal(() { results = []; searchError = null; });
              return;
            }
            setModal(() { searching = true; searchError = null; });
            try {
              final raw = await ApiClient.searchUsers(q.trim());
              final users = raw
                  .map((e) => AppUser.fromJson(e as Map<String, dynamic>))
                  .toList();
              if (ctx.mounted) setModal(() { results = users; searching = false; });
            } catch (e) {
              if (ctx.mounted) setModal(() { searching = false; searchError = 'Error al buscar'; });
            }
          }

          final currentMembers = project.members;

          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Container(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.75),
              decoration: BoxDecoration(
                color: jc.bgSurface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                border: Border.all(color: jc.borderSoft),
              ),
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sheetHandle(jc),
                  const SizedBox(height: 16),
                  Row(children: [
                    Container(
                      width: 10, height: 10,
                      decoration: BoxDecoration(color: project.color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(project.name,
                        style: GoogleFonts.plusJakartaSans(
                          color: jc.textPrimary, fontSize: 16, fontWeight: FontWeight.w700))),
                  ]),
                  const SizedBox(height: 4),
                  Text('Compartir proyecto — agregar o quitar miembros',
                      style: GoogleFonts.plusJakartaSans(color: jc.textMuted, fontSize: 12)),
                  const SizedBox(height: 16),

                  // Current members
                  if (currentMembers.isNotEmpty) ...[
                    Text('MIEMBROS ACTUALES',
                        style: GoogleFonts.dmMono(color: jc.textFaint, fontSize: 9, letterSpacing: 0.8)),
                    const SizedBox(height: 6),
                    ...currentMembers.map((m) => ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                      dense: true,
                      leading: Container(
                        width: 30, height: 30,
                        decoration: BoxDecoration(color: project.color.withValues(alpha: 0.2), shape: BoxShape.circle),
                        child: Center(child: Text(m.name.isNotEmpty ? m.name[0].toUpperCase() : '?',
                            style: GoogleFonts.plusJakartaSans(color: project.color, fontSize: 12, fontWeight: FontWeight.w700))),
                      ),
                      title: Text(m.name, style: GoogleFonts.plusJakartaSans(color: jc.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
                      subtitle: Text(m.email, style: GoogleFonts.dmMono(color: jc.textMuted, fontSize: 10)),
                      trailing: IconButton(
                        icon: Icon(Icons.remove_circle_outline, color: const Color(0xFFDC2626), size: 18),
                        tooltip: 'Quitar miembro',
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          await ref.read(projectsProvider.notifier).removeMember(project.id, m.id);
                          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text('${m.name} removido del proyecto',
                                style: GoogleFonts.plusJakartaSans(fontSize: 13)),
                            backgroundColor: const Color(0xFFDC2626),
                            behavior: SnackBarBehavior.floating,
                            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            duration: const Duration(seconds: 3),
                          ));
                        },
                      ),
                    )),
                    Divider(color: jc.border, height: 20),
                  ],

                  Text('AGREGAR MIEMBRO',
                      style: GoogleFonts.dmMono(color: jc.textFaint, fontSize: 9, letterSpacing: 0.8)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: searchCtrl,
                    autofocus: currentMembers.isEmpty,
                    onChanged: doSearch,
                    style: GoogleFonts.plusJakartaSans(color: jc.textPrimary, fontSize: 14),
                    decoration: _inputDeco('Buscar usuario por nombre…', jc).copyWith(
                      prefixIcon: Icon(Icons.search, size: 18, color: jc.textMuted),
                      suffixIcon: searching
                          ? Padding(padding: const EdgeInsets.all(12),
                              child: SizedBox(width: 16, height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: jc.accent)))
                          : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (searchError != null)
                    Text(searchError!, style: GoogleFonts.plusJakartaSans(color: const Color(0xFFDC2626), fontSize: 12)),
                  if (results.isEmpty && !searching && searchCtrl.text.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text('Sin resultados', style: GoogleFonts.plusJakartaSans(color: jc.textFaint, fontSize: 13), textAlign: TextAlign.center),
                    ),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: results.length,
                      itemBuilder: (_, i) {
                        final user = results[i];
                        final alreadyMember = currentMembers.any((m) => m.id == user.id);
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          leading: Container(
                            width: 36, height: 36,
                            decoration: BoxDecoration(color: jc.accent, shape: BoxShape.circle),
                            child: Center(child: Text(user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                                style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700))),
                          ),
                          title: Text(user.name, style: GoogleFonts.plusJakartaSans(color: jc.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
                          subtitle: Text('@${user.username}', style: GoogleFonts.dmMono(color: jc.accent, fontSize: 11)),
                          trailing: alreadyMember
                              ? Icon(Icons.check_circle, size: 18, color: TaskStatusColors.doneText)
                              : Icon(Icons.person_add_outlined, size: 18, color: jc.accent),
                          onTap: alreadyMember ? null : () async {
                            Navigator.of(ctx).pop();
                            await ref.read(projectsProvider.notifier).addMember(project.id, user.id);
                            if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text('${user.name} agregado al proyecto',
                                  style: GoogleFonts.plusJakartaSans(fontSize: 13)),
                              backgroundColor: jc.accent,
                              behavior: SnackBarBehavior.floating,
                              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              duration: const Duration(seconds: 3),
                            ));
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Modal: Editar Nota ───────────────────────────────────────────

  void _showEditNoteSheet(int projectId, AppProjectNote note) {
    final jc = context.jc;
    final textCtrl = TextEditingController(text: note.text);
    DateTime createdAt = note.createdAt;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            decoration: BoxDecoration(
              color: jc.bgSurface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              border: Border.all(color: jc.borderSoft),
            ),
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _sheetHandle(jc),
                const SizedBox(height: 16),
                Text('Editar Nota',
                    style: GoogleFonts.plusJakartaSans(
                        color: jc.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                TextField(
                  controller: textCtrl,
                  autofocus: true,
                  maxLines: 4,
                  style: GoogleFonts.plusJakartaSans(color: jc.textPrimary, fontSize: 14),
                  decoration: _inputDeco('Texto de la nota', jc),
                ),
                const SizedBox(height: 10),
                _datePicker(jc, createdAt,
                    (d) => setModal(() => createdAt = d ?? note.createdAt),
                    label: 'Fecha de registro', icon: Icons.schedule_outlined,
                    allowClear: false),
                const SizedBox(height: 24),
                _sheetButtons(
                  jc: jc,
                  ctx: ctx,
                  onConfirm: () async {
                    final text = textCtrl.text.trim();
                    if (text.isEmpty) return;
                    Navigator.of(ctx).pop();
                    await ref.read(projectsProvider.notifier)
                        .editNote(projectId, note.id, text, createdAt);
                  },
                  confirmLabel: 'Guardar',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Modal: Agregar nota rápida a una tarea ───────────────────────

  void _showAddNoteSheet(int projectId, AppTask task) {
    final jc = context.jc;
    final textCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          decoration: BoxDecoration(
            color: jc.bgSurface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border.all(color: jc.borderSoft),
          ),
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sheetHandle(jc),
              const SizedBox(height: 16),
              Text('Agregar Nota',
                  style: GoogleFonts.plusJakartaSans(
                      color: jc.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(task.title,
                  style: GoogleFonts.plusJakartaSans(
                      color: jc.textMuted, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 16),
              TextField(
                controller: textCtrl,
                autofocus: true,
                maxLines: 4,
                style: GoogleFonts.plusJakartaSans(color: jc.textPrimary, fontSize: 14),
                decoration: _inputDeco('Texto de la nota', jc),
              ),
              const SizedBox(height: 24),
              _sheetButtons(
                jc: jc,
                ctx: ctx,
                onConfirm: () async {
                  final text = textCtrl.text.trim();
                  if (text.isEmpty) return;
                  Navigator.of(ctx).pop();
                  await ref.read(projectsProvider.notifier)
                      .addComment(projectId, task.id, text);
                },
                confirmLabel: 'Agregar',
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Modal: Editar comentario/nota de tarea ───────────────────────

  void _showEditCommentSheet(int projectId, int taskId, AppComment comment) {
    final jc = context.jc;
    final textCtrl = TextEditingController(text: comment.text);
    DateTime createdAt = comment.createdAt;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            decoration: BoxDecoration(
              color: jc.bgSurface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              border: Border.all(color: jc.borderSoft),
            ),
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _sheetHandle(jc),
                const SizedBox(height: 16),
                Text('Editar Nota',
                    style: GoogleFonts.plusJakartaSans(
                        color: jc.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                TextField(
                  controller: textCtrl,
                  autofocus: true,
                  maxLines: 4,
                  style: GoogleFonts.plusJakartaSans(color: jc.textPrimary, fontSize: 14),
                  decoration: _inputDeco('Texto de la nota', jc),
                ),
                const SizedBox(height: 10),
                _datePicker(jc, createdAt,
                    (d) => setModal(() => createdAt = d ?? comment.createdAt),
                    label: 'Fecha de registro', icon: Icons.schedule_outlined,
                    allowClear: false),
                const SizedBox(height: 24),
                _sheetButtons(
                  jc: jc,
                  ctx: ctx,
                  onConfirm: () async {
                    final text = textCtrl.text.trim();
                    if (text.isEmpty) return;
                    Navigator.of(ctx).pop();
                    await ref.read(projectsProvider.notifier)
                        .editComment(projectId, taskId, comment.id, text, createdAt);
                  },
                  confirmLabel: 'Guardar',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Confirmar Eliminar Tarea ──────────────────────────────────────

  void _confirmDeleteTask(int projectId, int taskId) {
    final jc = context.jc;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: jc.bgSurface,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Eliminar tarea',
            style: GoogleFonts.plusJakartaSans(
              color: jc.textPrimary, fontSize: 16,
              fontWeight: FontWeight.w700,
            )),
        content: Text(
          '¿Eliminar esta tarea? Esta acción no se puede deshacer.',
          style: GoogleFonts.plusJakartaSans(
              color: jc.textSec, fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancelar',
                style: GoogleFonts.plusJakartaSans(
                    color: jc.textMuted, fontSize: 14)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await ref
                  .read(projectsProvider.notifier)
                  .deleteTask(projectId, taskId);
            },
            child: Text('Eliminar',
                style: GoogleFonts.plusJakartaSans(
                  color: const Color(0xFFDC2626),
                  fontSize: 14, fontWeight: FontWeight.w600,
                )),
          ),
        ],
      ),
    );
  }

  // ── Shared UI helpers ─────────────────────────────────────────────

  Widget _sheetHandle(JapandiColors jc) => Center(
        child: Container(
          width: 36, height: 4,
          decoration: BoxDecoration(
            color: jc.borderSoft,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
      );

  Widget _colorPicker(
      JapandiColors jc, int selected, void Function(int) onSelect) {
    return Wrap(
      spacing: 12,
      children: List.generate(
        ProjectColors.palette.length,
        (i) => GestureDetector(
          onTap: () => onSelect(i),
          child: Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              color: ProjectColors.palette[i],
              shape: BoxShape.circle,
              border: selected == i
                  ? Border.all(color: Colors.white, width: 2.5)
                  : null,
              boxShadow: selected == i
                  ? [
                      BoxShadow(
                        color:
                            ProjectColors.palette[i].withValues(alpha: 0.4),
                        blurRadius: 8, spreadRadius: 1,
                      )
                    ]
                  : null,
            ),
            child: selected == i
                ? const Icon(Icons.check, color: Colors.white, size: 16)
                : null,
          ),
        ),
      ),
    );
  }

  Widget _datePicker(
      JapandiColors jc,
      DateTime? date,
      void Function(DateTime?) onChanged, {
      String label = 'Fecha límite (opcional)',
      IconData icon = Icons.calendar_today_outlined,
      bool allowClear = true,
  }) {
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date ?? DateTime.now(),
          firstDate: DateTime(2020),
          lastDate: DateTime(2035),
          builder: (context, child) => Theme(
            data: Theme.of(context).copyWith(
              colorScheme: ColorScheme.dark(
                primary: context.jc.accent,
                surface: context.jc.bgSurface,
                onSurface: context.jc.textPrimary,
              ),
            ),
            child: child!,
          ),
        );
        if (picked != null) onChanged(picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: jc.bgElevated,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: date != null ? jc.accent : jc.borderSoft,
            width: date != null ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16,
                color: date != null ? jc.accent : jc.textMuted),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                date != null ? DateFormat('dd/MM/yyyy').format(date) : label,
                style: GoogleFonts.plusJakartaSans(
                  color: date != null ? jc.textPrimary : jc.textMuted,
                  fontSize: 14,
                ),
              ),
            ),
            if (date != null && allowClear)
              GestureDetector(
                onTap: () => onChanged(null),
                child: Icon(Icons.close, size: 16, color: jc.textMuted),
              ),
          ],
        ),
      ),
    );
  }

  Widget _prioritySelector(
      JapandiColors jc,
      String? selected,
      void Function(String?) onChanged) {
    final options = [
      ('high', 'Alta', const Color(0xFFDC2626)),
      ('medium', 'Media', const Color(0xFFF59E0B)),
      ('low', 'Baja', const Color(0xFF22C55E)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Prioridad',
            style: GoogleFonts.dmMono(
                color: jc.textMuted, fontSize: 11, letterSpacing: 0.5)),
        const SizedBox(height: 8),
        Row(
          children: options.map((opt) {
            final active = selected == opt.$1;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: GestureDetector(
                  onTap: () =>
                      onChanged(active ? null : opt.$1),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding:
                        const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: active
                          ? opt.$3.withValues(alpha: 0.12)
                          : jc.bgElevated,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: active
                            ? opt.$3
                            : jc.borderSoft,
                        width: active ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 8, height: 8,
                          decoration: BoxDecoration(
                            color: opt.$3,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(opt.$2,
                            style: GoogleFonts.plusJakartaSans(
                              color:
                                  active ? opt.$3 : jc.textMuted,
                              fontSize: 11,
                              fontWeight: active
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            )),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _sheetButtons({
    required JapandiColors jc,
    required BuildContext ctx,
    required Future<void> Function() onConfirm,
    required String confirmLabel,
  }) {
    return Row(
      children: [
        Expanded(
          child: TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancelar',
                style: GoogleFonts.plusJakartaSans(
                    color: jc.textMuted, fontSize: 14)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: jc.btnPrimary,
              foregroundColor: jc.btnPrimaryText,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            onPressed: onConfirm,
            child: Text(confirmLabel,
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 14, fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDeco(String hint, JapandiColors jc) =>
      InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.plusJakartaSans(
            color: jc.textMuted, fontSize: 14),
        filled: true,
        fillColor: jc.bgElevated,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: jc.borderSoft),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: jc.borderSoft),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: jc.accent, width: 1.5),
        ),
      );

  String _formatDate(DateTime d) {
    final now = DateTime.now();
    final diff = now.difference(d);
    if (diff.inMinutes < 60) return 'hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'hace ${diff.inHours}h';
    return DateFormat('dd/MM/yyyy').format(d);
  }

  Color _statusColor(TaskStatus s) => switch (s) {
        TaskStatus.overdue => TaskStatusColors.overdueText,
        TaskStatus.warning => TaskStatusColors.warningText,
        TaskStatus.done    => TaskStatusColors.doneText,
        TaskStatus.ok      => TaskStatusColors.okText,
      };

  Color _statusBorderColor(TaskStatus s) => switch (s) {
        TaskStatus.overdue => TaskStatusColors.overdueBorder,
        TaskStatus.warning => TaskStatusColors.warningBorder,
        TaskStatus.done    => TaskStatusColors.doneBorder,
        TaskStatus.ok      => TaskStatusColors.okBorder,
      };

  String _statusLabel(TaskStatus s) => switch (s) {
        TaskStatus.overdue => 'Vencida',
        TaskStatus.warning => 'Por vencer',
        TaskStatus.done    => 'Completada',
        TaskStatus.ok      => 'A tiempo',
      };
}

// ── Helpers ──────────────────────────────────────────────────────

class _StatItem {
  const _StatItem({
    required this.label,
    required this.value,
    required this.color,
    this.filter,
  });
  final String label;
  final int value;
  final Color color;
  final String? filter;
}

// Small inline meta widget (used in tasks list)
class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

class _PriorityBadge extends StatelessWidget {
  const _PriorityBadge({required this.priority});
  final String priority;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (priority) {
      'high'   => ('Alta',  const Color(0xFFDC2626)),
      'medium' => ('Media', const Color(0xFFF59E0B)),
      'low'    => ('Baja',  const Color(0xFF22C55E)),
      _        => ('—',     const Color(0xFF94A3B8)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(label,
          style: GoogleFonts.dmMono(color: color, fontSize: 9)),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.onRemove,
    required this.jc,
  });
  final String label;
  final VoidCallback onRemove;
  final JapandiColors jc;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: jc.accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: jc.accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: GoogleFonts.plusJakartaSans(
                color: jc.accent, fontSize: 11, fontWeight: FontWeight.w600,
              )),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: Icon(Icons.close, size: 12, color: jc.accent),
          ),
        ],
      ),
    );
  }
}

class _ProjectFilterChip extends StatelessWidget {
  const _ProjectFilterChip({
    required this.label,
    required this.color,
    required this.active,
    required this.jc,
    required this.onTap,
  });
  final String label;
  final Color color;
  final bool active;
  final JapandiColors jc;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: 0.12) : jc.bgElevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? color : jc.borderSoft,
            width: active ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (label != 'Todos') ...[
              Container(
                width: 6, height: 6,
                decoration: BoxDecoration(
                  color: color, shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
            ],
            Text(label,
                style: GoogleFonts.plusJakartaSans(
                  color: active ? color : jc.textMuted,
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                )),
          ],
        ),
      ),
    );
  }
}

// ── Archived Section ──────────────────────────────────────────────

class _ArchivedSection extends StatefulWidget {
  const _ArchivedSection({
    required this.jc,
    required this.projects,
    required this.onUnarchive,
    required this.onDelete,
  });
  final JapandiColors jc;
  final List<AppProject> projects;
  final void Function(int id) onUnarchive;
  final void Function(AppProject p) onDelete;

  @override
  State<_ArchivedSection> createState() => _ArchivedSectionState();
}

class _ArchivedSectionState extends State<_ArchivedSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final jc = widget.jc;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Row(
              children: [
                Icon(Icons.archive_outlined, size: 15, color: jc.textFaint),
                const SizedBox(width: 8),
                Text(
                  'Archivados (${widget.projects.length})',
                  style: GoogleFonts.dmMono(
                    color: jc.textFaint, fontSize: 11, letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(width: 6),
                AnimatedRotation(
                  turns: _expanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(Icons.keyboard_arrow_down,
                      size: 16, color: jc.textFaint),
                ),
              ],
            ),
          ),
        ),
        if (_expanded) ...[
          const SizedBox(height: 6),
          ...widget.projects.map((p) => _ArchivedProjectTile(
                jc: jc,
                project: p,
                onUnarchive: () => widget.onUnarchive(p.id),
                onDelete: () => widget.onDelete(p),
              )),
        ],
        const SizedBox(height: 8),
      ],
    );
  }
}

class _ArchivedProjectTile extends StatelessWidget {
  const _ArchivedProjectTile({
    required this.jc,
    required this.project,
    required this.onUnarchive,
    required this.onDelete,
  });
  final JapandiColors jc;
  final AppProject project;
  final VoidCallback onUnarchive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final pending = project.tasks.where((t) => !t.done).length;
    final done    = project.tasks.where((t) => t.done).length;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: jc.bgSurface.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: jc.borderSoft.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 3, height: 48,
            decoration: BoxDecoration(
              color: project.color.withValues(alpha: 0.4),
              borderRadius:
                  const BorderRadius.horizontal(left: Radius.circular(12)),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 7, height: 7,
            decoration: BoxDecoration(
              color: project.color.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(project.name,
                style: GoogleFonts.plusJakartaSans(
                  color: jc.textMuted, fontSize: 13,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: jc.textFaint,
                )),
          ),
          Text('$pending · $done ✓',
              style:
                  GoogleFonts.dmMono(color: jc.textFaint, fontSize: 10)),
          const SizedBox(width: 4),
          PopupMenuButton<bool>(
            icon: Icon(Icons.more_vert, color: jc.textFaint, size: 16),
            padding: EdgeInsets.zero,
            color: jc.bgSurface,
            onSelected: (unarchive) =>
                unarchive ? onUnarchive() : onDelete(),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: true,
                child: Row(children: [
                  Icon(Icons.unarchive_outlined, size: 16, color: jc.textSec),
                  const SizedBox(width: 10),
                  Text('Desarchivar',
                      style: GoogleFonts.plusJakartaSans(
                          color: jc.textPrimary, fontSize: 13)),
                ]),
              ),
              PopupMenuItem(
                value: false,
                child: Row(children: [
                  const Icon(Icons.delete_outline,
                      size: 16, color: Color(0xFFDC2626)),
                  const SizedBox(width: 10),
                  Text('Eliminar',
                      style: GoogleFonts.plusJakartaSans(
                          color: const Color(0xFFDC2626), fontSize: 13)),
                ]),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

class _NewProjectButton extends StatelessWidget {
  const _NewProjectButton({required this.jc, this.onTap});
  final JapandiColors jc;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: jc.btnPrimary,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add, color: jc.btnPrimaryText, size: 16),
            const SizedBox(width: 6),
            Text('Nuevo Proyecto',
                style: GoogleFonts.plusJakartaSans(
                  color: jc.btnPrimaryText,
                  fontSize: 13, fontWeight: FontWeight.w600,
                )),
          ],
        ),
      ),
    );
  }
}

