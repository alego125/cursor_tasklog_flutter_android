import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
// TaskStatus and getTaskStatus are defined in models.dart
import '../../../data/api_client.dart';
import '../../../domain/models/models.dart';
import '../../providers/projects_provider.dart';

class ProjectDetailScreen extends ConsumerStatefulWidget {
  const ProjectDetailScreen({super.key, required this.projectId});
  final int projectId;

  @override
  ConsumerState<ProjectDetailScreen> createState() =>
      _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends ConsumerState<ProjectDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  int _currentTab = 0;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) {
        setState(() => _currentTab = _tabs.index);
      }
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  AppProject? _project(List<AppProject> projects) =>
      projects.where((p) => p.id == widget.projectId).firstOrNull;

  void _showNewTaskSheet(BuildContext context, AppProject project) {
    final jc = context.jc;
    final titleCtrl = TextEditingController();
    final responsibleCtrl = TextEditingController();
    DateTime? dueDate;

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
                Center(
                  child: Container(
                    width: 36, height: 4,
                    decoration: BoxDecoration(
                      color: jc.borderSoft,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text('Nueva Tarea',
                    style: GoogleFonts.plusJakartaSans(
                        color: jc.textPrimary, fontSize: 16,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                _SheetTextField(ctrl: titleCtrl, hint: 'Título de la tarea *', jc: jc, autofocus: true),
                const SizedBox(height: 12),
                _SheetTextField(ctrl: responsibleCtrl, hint: 'Responsable (opcional)', jc: jc),
                const SizedBox(height: 12),
                _DatePickerField(
                  jc: jc,
                  dueDate: dueDate,
                  onPick: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) setModal(() => dueDate = picked);
                  },
                  onClear: () => setModal(() => dueDate = null),
                ),
                const SizedBox(height: 24),
                _SheetButtons(
                  jc: jc,
                  confirmLabel: 'Agregar',
                  onCancel: () => Navigator.of(ctx).pop(),
                  onConfirm: () async {
                    final title = titleCtrl.text.trim();
                    if (title.isEmpty) return;
                    Navigator.of(ctx).pop();
                    final data = <String, dynamic>{'title': title};
                    final resp = responsibleCtrl.text.trim();
                    if (resp.isNotEmpty) data['responsible'] = resp;
                    if (dueDate != null) {
                      data['due_date'] = DateFormat('yyyy-MM-dd').format(dueDate!);
                    }
                    await ref.read(projectsProvider.notifier)
                        .addTask(project.id, data);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showEditTaskSheet(BuildContext context, AppProject project, AppTask task) {
    final jc = context.jc;
    final titleCtrl = TextEditingController(text: task.title);
    final responsibleCtrl = TextEditingController(text: task.responsible ?? '');
    DateTime? dueDate = task.dueDate;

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
                Center(
                  child: Container(
                    width: 36, height: 4,
                    decoration: BoxDecoration(
                      color: jc.borderSoft,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text('Editar Tarea',
                    style: GoogleFonts.plusJakartaSans(
                        color: jc.textPrimary, fontSize: 16,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                _SheetTextField(ctrl: titleCtrl, hint: 'Título de la tarea', jc: jc, autofocus: true),
                const SizedBox(height: 12),
                _SheetTextField(ctrl: responsibleCtrl, hint: 'Responsable (opcional)', jc: jc),
                const SizedBox(height: 12),
                _DatePickerField(
                  jc: jc,
                  dueDate: dueDate,
                  onPick: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: dueDate ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) setModal(() => dueDate = picked);
                  },
                  onClear: () => setModal(() => dueDate = null),
                ),
                const SizedBox(height: 24),
                _SheetButtons(
                  jc: jc,
                  confirmLabel: 'Guardar',
                  onCancel: () => Navigator.of(ctx).pop(),
                  onConfirm: () async {
                    final title = titleCtrl.text.trim();
                    if (title.isEmpty) return;
                    Navigator.of(ctx).pop();
                    final data = <String, dynamic>{'title': title};
                    final resp = responsibleCtrl.text.trim();
                    if (resp.isNotEmpty) data['responsible'] = resp;
                    data['due_date'] = dueDate != null
                        ? DateFormat('yyyy-MM-dd').format(dueDate!)
                        : null;
                    await ref.read(projectsProvider.notifier)
                        .editTask(project.id, task.id, data);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDeleteTask(BuildContext context, AppProject project, AppTask task) {
    final jc = context.jc;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: jc.bgSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Eliminar tarea',
            style: GoogleFonts.plusJakartaSans(
                color: jc.textPrimary, fontSize: 16,
                fontWeight: FontWeight.w700)),
        content: Text(
          '¿Eliminar "${task.title}"? Esta acción no se puede deshacer.',
          style: GoogleFonts.plusJakartaSans(
              color: jc.textSec, fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancelar', style: GoogleFonts.plusJakartaSans(
                color: jc.textMuted, fontSize: 14)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await ref.read(projectsProvider.notifier)
                  .deleteTask(project.id, task.id);
            },
            child: Text('Eliminar', style: GoogleFonts.plusJakartaSans(
                color: const Color(0xFFDC2626), fontSize: 14,
                fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final jc = context.jc;
    final projects = ref.watch(projectsProvider).projects;
    final project = _project(projects);

    if (project == null) {
      return Scaffold(
        backgroundColor: jc.bgBase,
        appBar: AppBar(
          backgroundColor: jc.bgBase,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: jc.textPrimary),
            onPressed: () => context.go('/home'),
          ),
        ),
        body: Center(
          child: Text('Proyecto no encontrado',
              style: GoogleFonts.plusJakartaSans(color: jc.textMuted)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: jc.bgBase,
      floatingActionButton: _currentTab == 0
          ? FloatingActionButton.extended(
              onPressed: () => _showNewTaskSheet(context, project),
              backgroundColor: jc.btnPrimary,
              foregroundColor: jc.btnPrimaryText,
              icon: const Icon(Icons.add, size: 18),
              label: Text('Nueva tarea',
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 13, fontWeight: FontWeight.w600)),
              elevation: 2,
            )
          : null,
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [
          _ProjectAppBar(project: project, jc: jc),
        ],
        body: Column(
          children: [
            Container(
              color: jc.bgSurface,
              child: TabBar(
                controller: _tabs,
                labelColor: jc.accent,
                unselectedLabelColor: jc.textMuted,
                indicatorColor: jc.accent,
                indicatorSize: TabBarIndicatorSize.label,
                labelStyle: GoogleFonts.plusJakartaSans(
                    fontSize: 13, fontWeight: FontWeight.w600),
                unselectedLabelStyle:
                    GoogleFonts.plusJakartaSans(fontSize: 13),
                tabs: [
                  Tab(
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.check_box_outlined, size: 14),
                      const SizedBox(width: 6),
                      Text('Tareas (${project.tasks.length})'),
                    ]),
                  ),
                  Tab(
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.sticky_note_2_outlined, size: 14),
                      const SizedBox(width: 6),
                      Text('Notas (${project.notes.length})'),
                    ]),
                  ),
                  Tab(
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.people_outline, size: 14),
                      const SizedBox(width: 6),
                      Text('Miembros (${project.memberCount})'),
                    ]),
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  _TasksTab(
                    project: project,
                    jc: jc,
                    ref: ref,
                    onEditTask: (t) => _showEditTaskSheet(context, project, t),
                    onDeleteTask: (t) => _confirmDeleteTask(context, project, t),
                  ),
                  _NotesTab(project: project, jc: jc, ref: ref),
                  _MembersTab(project: project, jc: jc, ref: ref),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── App Bar ──────────────────────────────────────────────────────

class _ProjectAppBar extends StatelessWidget {
  const _ProjectAppBar({required this.project, required this.jc});
  final AppProject project;
  final JapandiColors jc;

  @override
  Widget build(BuildContext context) {
    final done = project.tasks.where((t) => t.done).length;
    final total = project.tasks.length;
    final pct = total == 0 ? 0.0 : done / total;

    return SliverAppBar(
      expandedHeight: 130,
      pinned: true,
      backgroundColor: jc.bgSurface,
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: jc.textPrimary),
        onPressed: () => context.go('/home'),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            color: jc.bgSurface,
            border: Border(bottom: BorderSide(color: jc.border)),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(56, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 12, height: 12,
                        decoration: BoxDecoration(
                          color: project.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          project.name,
                          style: GoogleFonts.dmSerifDisplay(
                            color: jc.textPrimary,
                            fontSize: 22,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: pct,
                            backgroundColor: jc.border,
                            color: project.color,
                            minHeight: 5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '$done/$total completadas',
                        style: GoogleFonts.dmMono(
                            color: jc.textMuted, fontSize: 11),
                      ),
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

// ── Tasks Tab ────────────────────────────────────────────────────

class _TasksTab extends StatelessWidget {
  const _TasksTab({
    required this.project,
    required this.jc,
    required this.ref,
    required this.onEditTask,
    required this.onDeleteTask,
  });
  final AppProject project;
  final JapandiColors jc;
  final WidgetRef ref;
  final void Function(AppTask) onEditTask;
  final void Function(AppTask) onDeleteTask;

  @override
  Widget build(BuildContext context) {
    final pending = project.tasks.where((t) => !t.done).toList();
    final done = project.tasks.where((t) => t.done).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        if (project.tasks.isEmpty)
          _EmptyState(
              jc: jc,
              icon: Icons.check_box_outline_blank,
              message: 'Sin tareas — pulsá + para agregar la primera'),
        if (pending.isNotEmpty) ...[
          _SectionHeader(jc: jc, label: 'Pendientes', count: pending.length),
          const SizedBox(height: 6),
          ...pending.map((t) => _DetailTaskTile(
                task: t,
                project: project,
                jc: jc,
                onToggle: () => ref
                    .read(projectsProvider.notifier)
                    .toggleTask(project.id, t.id),
                onEdit: () => onEditTask(t),
                onDelete: () => onDeleteTask(t),
              )),
          const SizedBox(height: 16),
        ],
        if (done.isNotEmpty) ...[
          _SectionHeader(jc: jc, label: 'Completadas', count: done.length),
          const SizedBox(height: 6),
          ...done.map((t) => _DetailTaskTile(
                task: t,
                project: project,
                jc: jc,
                onToggle: () => ref
                    .read(projectsProvider.notifier)
                    .toggleTask(project.id, t.id),
                onEdit: () => onEditTask(t),
                onDelete: () => onDeleteTask(t),
              )),
        ],
      ],
    );
  }
}

class _DetailTaskTile extends StatelessWidget {
  const _DetailTaskTile({
    required this.task,
    required this.project,
    required this.jc,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });
  final AppTask task;
  final AppProject project;
  final JapandiColors jc;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final status = getTaskStatus(task.dueDate, task.done);
    final statusColor = _statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: jc.bgSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: jc.borderSoft),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onToggle,
        onLongPress: () => _showTaskMenu(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 20, height: 20,
                decoration: BoxDecoration(
                  color: task.done ? statusColor : Colors.transparent,
                  border: Border.all(color: statusColor, width: 2),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: task.done
                    ? const Icon(Icons.check,
                        size: 13, color: Color(0xFF0F172A))
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: GoogleFonts.plusJakartaSans(
                        color: task.done ? jc.textFaint : jc.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        decoration:
                            task.done ? TextDecoration.lineThrough : null,
                        decorationColor: jc.textFaint,
                      ),
                    ),
                    if (task.responsible != null || task.dueDate != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (task.responsible != null) ...[
                            Icon(Icons.person_outline,
                                size: 12, color: jc.textMuted),
                            const SizedBox(width: 3),
                            Text(task.responsible!,
                                style: GoogleFonts.plusJakartaSans(
                                    color: jc.textMuted, fontSize: 12)),
                            const SizedBox(width: 10),
                          ],
                          if (task.dueDate != null) ...[
                            Icon(Icons.calendar_today_outlined,
                                size: 12,
                                color: status == TaskStatus.overdue
                                    ? TaskStatusColors.overdueText
                                    : status == TaskStatus.warning
                                        ? TaskStatusColors.warningText
                                        : jc.textMuted),
                            const SizedBox(width: 3),
                            Text(
                              DateFormat('dd/MM/yyyy')
                                  .format(task.dueDate!),
                              style: GoogleFonts.plusJakartaSans(
                                color: status == TaskStatus.overdue
                                    ? TaskStatusColors.overdueText
                                    : status == TaskStatus.warning
                                        ? TaskStatusColors.warningText
                                        : jc.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                    if (task.comments.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.chat_bubble_outline,
                              size: 11, color: jc.textFaint),
                          const SizedBox(width: 3),
                          Text('${task.comments.length} comentario${task.comments.length != 1 ? "s" : ""}',
                              style: GoogleFonts.plusJakartaSans(
                                  color: jc.textFaint, fontSize: 11)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  border:
                      Border.all(color: statusColor.withValues(alpha: 0.3)),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _statusLabel(status),
                  style: GoogleFonts.dmMono(
                      color: statusColor, fontSize: 10,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTaskMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: jc.bgSurface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36, height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(
                  color: jc.border, borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Text(task.title,
                  style: GoogleFonts.plusJakartaSans(
                      color: jc.textMuted, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ),
            const Divider(height: 1),
            ListTile(
              leading: Icon(Icons.edit_outlined, color: jc.textSec, size: 20),
              title: Text('Editar tarea',
                  style: GoogleFonts.plusJakartaSans(
                      color: jc.textPrimary, fontSize: 14)),
              onTap: () {
                Navigator.pop(context);
                onEdit();
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline,
                  color: Color(0xFFDC2626), size: 20),
              title: Text('Eliminar tarea',
                  style: GoogleFonts.plusJakartaSans(
                      color: const Color(0xFFDC2626), fontSize: 14)),
              onTap: () {
                Navigator.pop(context);
                onDelete();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Color _statusColor(TaskStatus s) => switch (s) {
        TaskStatus.overdue => TaskStatusColors.overdueText,
        TaskStatus.warning => TaskStatusColors.warningText,
        TaskStatus.done    => TaskStatusColors.doneText,
        TaskStatus.ok      => TaskStatusColors.okText,
      };

  String _statusLabel(TaskStatus s) => switch (s) {
        TaskStatus.overdue => 'Vencida',
        TaskStatus.warning => 'Por vencer',
        TaskStatus.done    => 'Hecha',
        TaskStatus.ok      => 'A tiempo',
      };
}

// ── Notes Tab ────────────────────────────────────────────────────

class _NotesTab extends StatefulWidget {
  const _NotesTab(
      {required this.project, required this.jc, required this.ref});
  final AppProject project;
  final JapandiColors jc;
  final WidgetRef ref;

  @override
  State<_NotesTab> createState() => _NotesTabState();
}

class _NotesTabState extends State<_NotesTab> {
  final _ctrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _ctrl.clear();
    await widget.ref
        .read(projectsProvider.notifier)
        .addNote(widget.project.id, text);
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final jc = widget.jc;
    final notes = widget.project.notes
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Column(
      children: [
        // Input
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: jc.bgSurface,
            border: Border(bottom: BorderSide(color: jc.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  style: GoogleFonts.plusJakartaSans(
                      color: jc.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Nueva nota…',
                    hintStyle: GoogleFonts.plusJakartaSans(
                        color: jc.textFaint, fontSize: 14),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    filled: true,
                    fillColor: jc.bgElevated,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: jc.borderSoft)),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: jc.borderSoft)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide:
                            BorderSide(color: jc.accent, width: 1.5)),
                  ),
                  onSubmitted: (_) => _submit(),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _sending ? null : _submit,
                child: Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(
                    color: jc.accent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: _sending
                      ? Padding(
                          padding: const EdgeInsets.all(10),
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: jc.btnPrimaryText),
                        )
                      : Icon(Icons.send_rounded,
                          size: 16, color: jc.btnPrimaryText),
                ),
              ),
            ],
          ),
        ),

        // List
        Expanded(
          child: notes.isEmpty
              ? _EmptyState(
                  jc: jc,
                  icon: Icons.sticky_note_2_outlined,
                  message: 'Sin notas — agregá la primera arriba')
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: notes.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final n = notes[i];
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: jc.bgSurface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: jc.borderSoft),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(n.text,
                                    style: GoogleFonts.plusJakartaSans(
                                        color: jc.textPrimary,
                                        fontSize: 13,
                                        height: 1.5)),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Text(n.author,
                                        style: GoogleFonts.plusJakartaSans(
                                            color: jc.textMuted,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600)),
                                    const SizedBox(width: 8),
                                    Text(
                                      DateFormat('dd/MM/yyyy HH:mm')
                                          .format(n.createdAt),
                                      style: GoogleFonts.dmMono(
                                          color: jc.textFaint, fontSize: 10),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: () => widget.ref
                                .read(projectsProvider.notifier)
                                .deleteNote(widget.project.id, n.id),
                            child: Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: Icon(Icons.delete_outline,
                                  size: 16, color: jc.textFaint),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

// ── Members Tab ──────────────────────────────────────────────────

class _MembersTab extends StatefulWidget {
  const _MembersTab(
      {required this.project, required this.jc, required this.ref});
  final AppProject project;
  final JapandiColors jc;
  final WidgetRef ref;

  @override
  State<_MembersTab> createState() => _MembersTabState();
}

class _MembersTabState extends State<_MembersTab> {
  final _searchCtrl = TextEditingController();
  List<AppUser> _results = [];
  bool _searching = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _search(String q) async {
    if (q.trim().isEmpty) {
      setState(() => _results = []);
      return;
    }
    setState(() => _searching = true);
    try {
      final data = await ApiClient.searchUsers(q.trim());
      final users = data
          .map((e) => AppUser.fromJson(e as Map<String, dynamic>))
          .toList();
      if (mounted) setState(() => _results = users);
    } catch (_) {
      if (mounted) setState(() => _results = []);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  bool _isMember(int userId) =>
      widget.project.members.any((m) => m.id == userId);

  @override
  Widget build(BuildContext context) {
    final jc = widget.jc;
    final members = widget.project.members;

    return Column(
      children: [
        // Search bar
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: jc.bgSurface,
            border: Border(bottom: BorderSide(color: jc.border)),
          ),
          child: TextField(
            controller: _searchCtrl,
            style: GoogleFonts.plusJakartaSans(
                color: jc.textPrimary, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Buscar usuario para agregar…',
              hintStyle: GoogleFonts.plusJakartaSans(
                  color: jc.textFaint, fontSize: 14),
              prefixIcon: _searching
                  ? Padding(
                      padding: const EdgeInsets.all(12),
                      child: SizedBox(
                        width: 16, height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: jc.accent),
                      ),
                    )
                  : Icon(Icons.search, color: jc.textMuted, size: 18),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 10),
              filled: true,
              fillColor: jc.bgElevated,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: jc.borderSoft)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: jc.borderSoft)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: jc.accent, width: 1.5)),
            ),
            onChanged: (v) => _search(v),
          ),
        ),

        // Search results
        if (_results.isNotEmpty)
          Container(
            color: jc.bgSurface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text('Resultados',
                      style: GoogleFonts.dmMono(
                          color: jc.textFaint,
                          fontSize: 10,
                          letterSpacing: 1)),
                ),
                ..._results.map((u) => ListTile(
                      dense: true,
                      leading: _Avatar(name: u.name, color: jc.accent),
                      title: Text(u.name,
                          style: GoogleFonts.plusJakartaSans(
                              color: jc.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                      subtitle: Text('@${u.username}',
                          style: GoogleFonts.dmMono(
                              color: jc.textMuted, fontSize: 11)),
                      trailing: _isMember(u.id)
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: jc.accent.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: jc.accent.withValues(alpha: 0.3)),
                              ),
                              child: Text('Miembro',
                                  style: GoogleFonts.dmMono(
                                      color: jc.accent, fontSize: 10)),
                            )
                          : GestureDetector(
                              onTap: () {
                                _searchCtrl.clear();
                                setState(() => _results = []);
                                widget.ref
                                    .read(projectsProvider.notifier)
                                    .addMember(widget.project.id, u.id);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: jc.btnPrimary,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text('Agregar',
                                    style: GoogleFonts.dmMono(
                                        color: jc.btnPrimaryText,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600)),
                              ),
                            ),
                    )),
                Divider(height: 1, color: jc.border),
              ],
            ),
          ),

        // Members list
        Expanded(
          child: members.isEmpty
              ? _EmptyState(
                  jc: jc,
                  icon: Icons.people_outline,
                  message: 'Sin miembros — buscá un usuario arriba')
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _SectionHeader(
                        jc: jc, label: 'Miembros', count: members.length),
                    const SizedBox(height: 8),
                    ...members.map((m) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: jc.bgSurface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: jc.borderSoft),
                          ),
                          child: Row(
                            children: [
                              _Avatar(name: m.name, color: jc.accent),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(m.name,
                                        style: GoogleFonts.plusJakartaSans(
                                            color: jc.textPrimary,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600)),
                                    Text(m.email,
                                        style: GoogleFonts.plusJakartaSans(
                                            color: jc.textMuted,
                                            fontSize: 12)),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: jc.bgElevated,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: jc.border),
                                ),
                                child: Text(
                                  m.role == 'owner' ? 'Owner' : 'Miembro',
                                  style: GoogleFonts.dmMono(
                                      color: m.role == 'owner'
                                          ? jc.accent
                                          : jc.textMuted,
                                      fontSize: 10),
                                ),
                              ),
                              if (m.role != 'owner') ...[
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () => widget.ref
                                      .read(projectsProvider.notifier)
                                      .removeMember(
                                          widget.project.id, m.id),
                                  child: Icon(Icons.remove_circle_outline,
                                      size: 18,
                                      color: const Color(0xFFDC2626)),
                                ),
                              ],
                            ],
                          ),
                        )),
                  ],
                ),
        ),
      ],
    );
  }
}

// ── Helpers ──────────────────────────────────────────────────────

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.color});
  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36, height: 36,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: GoogleFonts.plusJakartaSans(
              color: Colors.white, fontSize: 14,
              fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(
      {required this.jc, required this.label, required this.count});
  final JapandiColors jc;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label.toUpperCase(),
            style: GoogleFonts.dmMono(
                color: jc.textFaint,
                fontSize: 10,
                letterSpacing: 1.5,
                fontWeight: FontWeight.w500)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(
            color: jc.bgElevated,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: jc.border),
          ),
          child: Text('$count',
              style: GoogleFonts.dmMono(
                  color: jc.textMuted, fontSize: 10)),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState(
      {required this.jc, required this.icon, required this.message});
  final JapandiColors jc;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: jc.textFaint),
            const SizedBox(height: 12),
            Text(message,
                style: GoogleFonts.plusJakartaSans(
                    color: jc.textFaint, fontSize: 13),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

// ── Sheet helper widgets ─────────────────────────────────────────

class _SheetTextField extends StatelessWidget {
  const _SheetTextField({
    required this.ctrl,
    required this.hint,
    required this.jc,
    this.autofocus = false,
  });
  final TextEditingController ctrl;
  final String hint;
  final JapandiColors jc;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: ctrl,
      autofocus: autofocus,
      style: GoogleFonts.plusJakartaSans(color: jc.textPrimary, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.plusJakartaSans(color: jc.textMuted, fontSize: 14),
        filled: true,
        fillColor: jc.bgElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: jc.borderSoft)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: jc.borderSoft)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: jc.accent, width: 1.5)),
      ),
    );
  }
}

class _DatePickerField extends StatelessWidget {
  const _DatePickerField({
    required this.jc,
    required this.dueDate,
    required this.onPick,
    required this.onClear,
  });
  final JapandiColors jc;
  final DateTime? dueDate;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPick,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: jc.bgElevated,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: jc.borderSoft),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today_outlined, size: 16, color: jc.textMuted),
            const SizedBox(width: 10),
            Text(
              dueDate != null
                  ? DateFormat('dd/MM/yyyy').format(dueDate!)
                  : 'Fecha de vencimiento (opcional)',
              style: GoogleFonts.plusJakartaSans(
                color: dueDate != null ? jc.textPrimary : jc.textMuted,
                fontSize: 14,
              ),
            ),
            const Spacer(),
            if (dueDate != null)
              GestureDetector(
                onTap: onClear,
                child: Icon(Icons.close, size: 16, color: jc.textMuted),
              ),
          ],
        ),
      ),
    );
  }
}

class _SheetButtons extends StatelessWidget {
  const _SheetButtons({
    required this.jc,
    required this.confirmLabel,
    required this.onCancel,
    required this.onConfirm,
  });
  final JapandiColors jc;
  final String confirmLabel;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextButton(
            onPressed: onCancel,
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
}
