import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../domain/models/models.dart';

export '../../domain/models/models.dart' show AppProject, AppTask, AppComment;

enum _ProjectAction { edit, share, archive, delete }

// ── ProjectCard ──────────────────────────────────────────────────

class ProjectCard extends StatefulWidget {
  const ProjectCard({
    super.key,
    required this.project,
    this.initiallyCollapsed = true,
    this.showDone = true,
    this.onCollapsedChanged,
    this.onToggleTask,
    this.onAddTask,
    this.onEditProject,
    this.onArchiveProject,
    this.onDeleteProject,
    this.onEditTask,
    this.onDeleteTask,
    this.onAddComment,
    this.onEditComment,
    this.onDeleteComment,
    this.onAddNote,
    this.onEditNote,
    this.onDeleteNote,
    this.onShareProject,
    this.onOpenDetail,
  });

  final AppProject project;
  final bool initiallyCollapsed;
  final bool showDone;
  final void Function(bool collapsed)? onCollapsedChanged;
  final void Function(int taskId)? onToggleTask;
  final VoidCallback? onAddTask;
  final VoidCallback? onEditProject;
  final VoidCallback? onArchiveProject;
  final VoidCallback? onDeleteProject;
  final void Function(AppTask task)? onEditTask;
  final void Function(int taskId)? onDeleteTask;
  final Future<void> Function(int taskId, String text)? onAddComment;
  final void Function(int taskId, AppComment comment)? onEditComment;
  final void Function(int taskId, int commentId)? onDeleteComment;
  final Future<void> Function(String text)? onAddNote;
  final void Function(AppProjectNote note)? onEditNote;
  final void Function(int noteId)? onDeleteNote;
  final VoidCallback? onShareProject;
  final VoidCallback? onOpenDetail;

  @override
  State<ProjectCard> createState() => _ProjectCardState();
}

class _ProjectCardState extends State<ProjectCard>
    with SingleTickerProviderStateMixin {
  late bool _collapsed;
  int? _expandedTaskId;

  late final AnimationController _expandCtrl;
  late final Animation<double> _expandAnim;

  @override
  void initState() {
    super.initState();
    _collapsed = widget.initiallyCollapsed;
    _expandCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: _collapsed ? 0.0 : 1.0,
    );
    _expandAnim = CurvedAnimation(parent: _expandCtrl, curve: Curves.easeInOut);
  }

  @override
  void didUpdateWidget(ProjectCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Sync collapse from parent (global expand/collapse button)
    if (oldWidget.initiallyCollapsed != widget.initiallyCollapsed &&
        _collapsed != widget.initiallyCollapsed) {
      _collapsed = widget.initiallyCollapsed;
      if (_collapsed) {
        _expandCtrl.reverse();
      } else {
        _expandCtrl.forward();
      }
    }
  }

  @override
  void dispose() {
    _expandCtrl.dispose();
    super.dispose();
  }

  void _toggleCollapse() {
    final newVal = !_collapsed;
    setState(() => _collapsed = newVal);
    widget.onCollapsedChanged?.call(newVal);
    if (newVal) {
      _expandCtrl.reverse();
    } else {
      _expandCtrl.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final jc = context.jc;
    final tasks = widget.project.tasks;
    final pending = tasks.where((t) => !t.done).length;
    final done    = tasks.where((t) => t.done).length;

    // Sort tasks: overdue first, then warning, then ok, then done; within group by id desc
    final sortedTasks = [...tasks]..sort((a, b) {
        const order = {
          TaskStatus.overdue: 0,
          TaskStatus.warning: 1,
          TaskStatus.ok: 2,
          TaskStatus.done: 3,
        };
        final sa = getTaskStatus(a.dueDate, a.done);
        final sb = getTaskStatus(b.dueDate, b.done);
        final cmp = (order[sa] ?? 2).compareTo(order[sb] ?? 2);
        if (cmp != 0) return cmp;
        // Within same status: newer first (by id descending as proxy)
        return b.id.compareTo(a.id);
      });

    final displayTasks = widget.showDone
        ? sortedTasks
        : sortedTasks.where((t) => !t.done).toList();

    final statusCounts = _getStatusCounts(tasks);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: jc.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: jc.borderSoft),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _buildHeader(jc, pending, done, statusCounts, tasks),
          SizeTransition(
            sizeFactor: _expandAnim,
            child: Column(
              children: [
                Container(height: 1, color: jc.border),
                if (displayTasks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      tasks.isEmpty
                          ? 'Sin tareas — ¡agregá la primera!'
                          : 'Todas las tareas completadas ✓',
                      style: GoogleFonts.plusJakartaSans(
                        color: jc.textFaint, fontSize: 13,
                      ),
                    ),
                  )
                else
                  ...displayTasks.map((task) => _TaskRow(
                    task: task,
                    projectColor: widget.project.color,
                    expanded: _expandedTaskId == task.id,
                    onTap: () => setState(() =>
                        _expandedTaskId =
                            _expandedTaskId == task.id ? null : task.id),
                    onToggle: widget.onToggleTask != null
                        ? () => widget.onToggleTask!(task.id)
                        : null,
                    onEdit: widget.onEditTask != null
                        ? () => widget.onEditTask!(task)
                        : null,
                    onDelete: widget.onDeleteTask != null
                        ? () => widget.onDeleteTask!(task.id)
                        : null,
                    onAddComment: widget.onAddComment != null
                        ? (text) => widget.onAddComment!(task.id, text)
                        : null,
                    onEditComment: widget.onEditComment != null
                        ? (comment) => widget.onEditComment!(task.id, comment)
                        : null,
                    onDeleteComment: widget.onDeleteComment != null
                        ? (cid) => widget.onDeleteComment!(task.id, cid)
                        : null,
                    jc: jc,
                  )),

                if (widget.onAddNote != null || widget.project.notes.isNotEmpty)
                  _NotesSection(
                    jc: jc,
                    notes: widget.project.notes,
                    onAddNote: widget.onAddNote,
                    onEditNote: widget.onEditNote,
                    onDeleteNote: widget.onDeleteNote,
                  ),

                Container(height: 1, color: jc.border),
                InkWell(
                  onTap: widget.onAddTask,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        Icon(Icons.add, size: 14, color: jc.accent),
                        const SizedBox(width: 6),
                        Text(
                          'Nueva tarea',
                          style: GoogleFonts.plusJakartaSans(
                            color: jc.accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(
    JapandiColors jc,
    int pending,
    int done,
    Map<TaskStatus, int> statusCounts,
    List<AppTask> allTasks,
  ) {
    final p = widget.project;
    final pct = allTasks.isEmpty ? 0.0 : done / allTasks.length;

    return InkWell(
      onTap: _toggleCollapse,
      onLongPress: widget.onOpenDetail,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.only(left: 16, top: 12, bottom: 8, right: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  p.color.withValues(alpha: 0.07),
                  Colors.transparent,
                ],
              ),
              border: Border(
                left: BorderSide(color: p.color, width: 4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Row 1: title + collapse + menu ──────────────────
                Row(
                  children: [
                    Container(
                      width: 9, height: 9,
                      decoration: BoxDecoration(color: p.color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        p.name,
                        style: GoogleFonts.plusJakartaSans(
                          color: jc.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _collapsed ? 0 : 0.5,
                      duration: const Duration(milliseconds: 220),
                      child: Icon(Icons.keyboard_arrow_down,
                          color: jc.textMuted, size: 18),
                    ),
                    PopupMenuButton<_ProjectAction>(
                      icon: Icon(Icons.more_vert, color: jc.textMuted, size: 18),
                      padding: EdgeInsets.zero,
                      color: jc.bgSurface,
                      onSelected: (action) {
                        if (action == _ProjectAction.edit) widget.onEditProject?.call();
                        if (action == _ProjectAction.share) widget.onShareProject?.call();
                        if (action == _ProjectAction.archive) widget.onArchiveProject?.call();
                        if (action == _ProjectAction.delete) widget.onDeleteProject?.call();
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: _ProjectAction.edit,
                          child: Row(children: [
                            Icon(Icons.edit_outlined, size: 16, color: jc.textSec),
                            const SizedBox(width: 10),
                            Text('Editar', style: GoogleFonts.plusJakartaSans(color: jc.textPrimary, fontSize: 13)),
                          ]),
                        ),
                        PopupMenuItem(
                          value: _ProjectAction.share,
                          child: Row(children: [
                            Icon(Icons.group_add_outlined, size: 16, color: jc.accent),
                            const SizedBox(width: 10),
                            Text('Compartir', style: GoogleFonts.plusJakartaSans(color: jc.accent, fontSize: 13, fontWeight: FontWeight.w600)),
                          ]),
                        ),
                        PopupMenuItem(
                          value: _ProjectAction.archive,
                          child: Row(children: [
                            Icon(Icons.archive_outlined, size: 16, color: jc.textMuted),
                            const SizedBox(width: 10),
                            Text('Archivar', style: GoogleFonts.plusJakartaSans(color: jc.textPrimary, fontSize: 13)),
                          ]),
                        ),
                        PopupMenuItem(
                          value: _ProjectAction.delete,
                          child: Row(children: [
                            const Icon(Icons.delete_outline, size: 16, color: Color(0xFFDC2626)),
                            const SizedBox(width: 10),
                            Text('Eliminar', style: GoogleFonts.plusJakartaSans(color: const Color(0xFFDC2626), fontSize: 13)),
                          ]),
                        ),
                      ],
                    ),
                  ],
                ),

                // ── Row 2: status chips (only when relevant) ─────────
                const SizedBox(height: 5),
                Padding(
                  padding: const EdgeInsets.only(left: 19),
                  child: Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    children: [
                      if (statusCounts[TaskStatus.overdue]! > 0)
                        _StatusChip(
                          label: '${statusCounts[TaskStatus.overdue]} vencida${statusCounts[TaskStatus.overdue]! > 1 ? "s" : ""}',
                          color: TaskStatusColors.overdueText,
                          bgColor: TaskStatusColors.overdueText.withValues(alpha: 0.1),
                          jc: jc,
                        ),
                      if (statusCounts[TaskStatus.warning]! > 0)
                        _StatusChip(
                          label: '${statusCounts[TaskStatus.warning]} por vencer',
                          color: TaskStatusColors.warningText,
                          bgColor: TaskStatusColors.warningText.withValues(alpha: 0.1),
                          jc: jc,
                        ),
                      Tooltip(
                        message: '$pending pendientes · $done completadas',
                        preferBelow: true,
                        child: _StatusChip(
                          label: '${pending + done} tareas',
                          subLabel: '$done hechas',
                          jc: jc,
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Progress bar ─────────────────────────────────────
                if (allTasks.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const SizedBox(width: 20),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: pct,
                            minHeight: 4,
                            backgroundColor: jc.bgElevated,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              pct == 1.0 ? TaskStatusColors.doneText : p.color,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${(pct * 100).round()}%',
                        style: GoogleFonts.dmMono(
                          color: pct == 1.0
                              ? TaskStatusColors.doneText
                              : jc.textFaint,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Map<TaskStatus, int> _getStatusCounts(List<AppTask> tasks) {
    final counts = {
      TaskStatus.overdue: 0,
      TaskStatus.warning: 0,
      TaskStatus.ok: 0,
      TaskStatus.done: 0,
    };
    for (final t in tasks) {
      final s = getTaskStatus(t.dueDate, t.done);
      counts[s] = (counts[s] ?? 0) + 1;
    }
    return counts;
  }
}

// ── TaskRow ──────────────────────────────────────────────────────

class _TaskRow extends StatefulWidget {
  const _TaskRow({
    required this.task,
    required this.projectColor,
    required this.expanded,
    required this.onTap,
    required this.jc,
    this.onToggle,
    this.onEdit,
    this.onDelete,
    this.onAddComment,
    this.onEditComment,
    this.onDeleteComment,
  });

  final AppTask task;
  final Color projectColor;
  final bool expanded;
  final VoidCallback onTap;
  final VoidCallback? onToggle;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final Future<void> Function(String text)? onAddComment;
  final void Function(AppComment comment)? onEditComment;
  final void Function(int commentId)? onDeleteComment;
  final JapandiColors jc;

  @override
  State<_TaskRow> createState() => _TaskRowState();
}

class _TaskRowState extends State<_TaskRow> {
  final _commentCtrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final task        = widget.task;
    final jc          = widget.jc;
    final status      = getTaskStatus(task.dueDate, task.done);
    final statusColor = _statusBadgeColor(status);
    final statusLabel = _statusLabel(status);
    final hasExpand   = task.comments.isNotEmpty || widget.onAddComment != null;

    return Column(
      children: [
        InkWell(
          onTap: hasExpand ? widget.onTap : null,
          onLongPress: (widget.onEdit != null || widget.onDelete != null)
              ? () => _showTaskMenu(context)
              : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: _statusBorderColor(status), width: 3),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Checkbox
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: GestureDetector(
                    onTap: widget.onToggle,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: task.done ? statusColor : Colors.transparent,
                        border: Border.all(color: statusColor, width: 2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: task.done
                          ? const Icon(Icons.check,
                              size: 12, color: Color(0xFF0F172A))
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              task.title,
                              style: GoogleFonts.plusJakartaSans(
                                color: task.done
                                    ? jc.textFaint
                                    : status == TaskStatus.overdue
                                        ? TaskStatusColors.overdueText
                                        : status == TaskStatus.warning
                                            ? TaskStatusColors.warningText
                                            : jc.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                decoration:
                                    task.done ? TextDecoration.lineThrough : null,
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Description preview
                      if (task.description != null &&
                          task.description!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          task.description!,
                          style: GoogleFonts.plusJakartaSans(
                            color: jc.textFaint,
                            fontSize: 11,
                            height: 1.3,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],

                      // Meta row
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        children: [
                          if (task.responsible != null) ...[
                            _MetaChip(
                              icon: Icons.person_outline,
                              label: task.responsible!,
                              color: jc.textMuted,
                              jc: jc,
                            ),
                          ],
                          if (task.dueDate != null)
                            _MetaChip(
                              icon: Icons.calendar_today_outlined,
                              label: DateFormat('dd/MM/yy').format(task.dueDate!),
                              color: status == TaskStatus.overdue
                                  ? TaskStatusColors.overdueText
                                  : status == TaskStatus.warning
                                      ? TaskStatusColors.warningText
                                      : jc.textMuted,
                              jc: jc,
                            ),
                          if (task.createdAt != null)
                            _MetaChip(
                              icon: Icons.schedule_outlined,
                              label: DateFormat('dd/MM/yy').format(task.createdAt!),
                              color: jc.textFaint,
                              jc: jc,
                            ),
                          if (task.comments.isNotEmpty)
                            _MetaChip(
                              icon: Icons.chat_bubble_outline,
                              label: '${task.comments.length}',
                              color: jc.textMuted,
                              jc: jc,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 6),

                // Status badge + expand
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        border: Border.all(
                            color: statusColor.withValues(alpha: 0.35)),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 5, height: 5,
                            decoration: BoxDecoration(
                                color: statusColor, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 4),
                          Text(statusLabel,
                              style: GoogleFonts.dmMono(
                                color: statusColor,
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                              )),
                        ],
                      ),
                    ),
                    if (hasExpand) ...[
                      const SizedBox(height: 4),
                      AnimatedRotation(
                        turns: widget.expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 150),
                        child: Icon(Icons.keyboard_arrow_down,
                            size: 14, color: jc.textMuted),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),

        // Comments section
        if (widget.expanded && hasExpand)
          Container(
            margin: const EdgeInsets.only(left: 32, right: 14, bottom: 8),
            decoration: BoxDecoration(
              color: jc.bgElevated,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: jc.borderSoft),
            ),
            child: Column(
              children: [
                ...task.comments.map((c) => _CommentTile(
                      comment: c,
                      projectColor: widget.projectColor,
                      jc: jc,
                      onEdit: widget.onEditComment != null
                          ? () => widget.onEditComment!(c)
                          : null,
                      onDelete: widget.onDeleteComment != null
                          ? () => widget.onDeleteComment!(c.id)
                          : null,
                    )),
                if (widget.onAddComment != null) ...[
                  if (task.comments.isNotEmpty)
                    Divider(height: 1, color: jc.borderSoft),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _commentCtrl,
                            style: GoogleFonts.plusJakartaSans(
                                color: jc.textPrimary, fontSize: 12),
                            decoration: InputDecoration(
                              hintText: 'Agregar comentario…',
                              hintStyle: GoogleFonts.plusJakartaSans(
                                  color: jc.textFaint, fontSize: 12),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              filled: true,
                              fillColor: jc.bgSurface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide:
                                    BorderSide(color: jc.borderSoft),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide:
                                    BorderSide(color: jc.borderSoft),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide: BorderSide(
                                    color: jc.accent, width: 1.5),
                              ),
                            ),
                            onSubmitted: (_) => _submitComment(),
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: _sending ? null : _submitComment,
                          child: Container(
                            width: 32, height: 32,
                            decoration: BoxDecoration(
                              color: jc.accent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: _sending
                                ? Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: jc.btnPrimaryText),
                                  )
                                : Icon(Icons.send_rounded,
                                    size: 14, color: jc.btnPrimaryText),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

        Divider(height: 1, color: jc.border),
      ],
    );
  }

  Future<void> _submitComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _commentCtrl.clear();
    await widget.onAddComment?.call(text);
    if (mounted) setState(() => _sending = false);
  }

  void _showTaskMenu(BuildContext context) {
    final jc = widget.jc;
    showModalBottomSheet(
      context: context,
      backgroundColor: jc.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36, height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(
                color: jc.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                widget.task.title,
                style: GoogleFonts.plusJakartaSans(
                    color: jc.textMuted, fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Divider(height: 1),
            if (widget.onEdit != null)
              ListTile(
                leading: Icon(Icons.edit_outlined, color: jc.textSec, size: 20),
                title: Text('Editar tarea',
                    style: GoogleFonts.plusJakartaSans(
                        color: jc.textPrimary, fontSize: 14)),
                onTap: () {
                  Navigator.pop(context);
                  widget.onEdit?.call();
                },
              ),
            if (widget.onDelete != null)
              ListTile(
                leading: const Icon(Icons.delete_outline,
                    color: Color(0xFFDC2626), size: 20),
                title: Text('Eliminar tarea',
                    style: GoogleFonts.plusJakartaSans(
                        color: const Color(0xFFDC2626), fontSize: 14)),
                onTap: () {
                  Navigator.pop(context);
                  widget.onDelete?.call();
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Color _statusBadgeColor(TaskStatus status) => switch (status) {
        TaskStatus.overdue => TaskStatusColors.overdueText,
        TaskStatus.warning => TaskStatusColors.warningText,
        TaskStatus.done    => TaskStatusColors.doneText,
        TaskStatus.ok      => TaskStatusColors.okText,
      };

  Color _statusBorderColor(TaskStatus status) => switch (status) {
        TaskStatus.overdue => TaskStatusColors.overdueBorder,
        TaskStatus.warning => TaskStatusColors.warningBorder,
        TaskStatus.done    => TaskStatusColors.doneBorder,
        TaskStatus.ok      => TaskStatusColors.okBorder,
      };

  String _statusLabel(TaskStatus status) => switch (status) {
        TaskStatus.overdue => 'Vencida',
        TaskStatus.warning => 'Por vencer',
        TaskStatus.done    => 'Completada',
        TaskStatus.ok      => 'A tiempo',
      };
}

// ── Priority dot ─────────────────────────────────────────────────

class _PriorityDot extends StatelessWidget {
  const _PriorityDot({required this.priority});
  final String priority;

  @override
  Widget build(BuildContext context) {
    final color = switch (priority) {
      'high'   => const Color(0xFFDC2626),
      'medium' => const Color(0xFFF59E0B),
      'low'    => const Color(0xFF22C55E),
      _        => const Color(0xFF94A3B8),
    };
    return Container(
      width: 7, height: 7,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

// ── Meta chip ────────────────────────────────────────────────────

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.jc,
  });
  final IconData icon;
  final String label;
  final Color color;
  final JapandiColors jc;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: color),
        const SizedBox(width: 3),
        Text(label,
            style: GoogleFonts.plusJakartaSans(color: color, fontSize: 11)),
      ],
    );
  }
}

// ── Notes Section ────────────────────────────────────────────────

class _NotesSection extends StatefulWidget {
  const _NotesSection({
    required this.jc,
    required this.notes,
    this.onAddNote,
    this.onEditNote,
    this.onDeleteNote,
  });
  final JapandiColors jc;
  final List<AppProjectNote> notes;
  final Future<void> Function(String text)? onAddNote;
  final void Function(AppProjectNote note)? onEditNote;
  final void Function(int noteId)? onDeleteNote;

  @override
  State<_NotesSection> createState() => _NotesSectionState();
}

class _NotesSectionState extends State<_NotesSection> {
  bool _expanded = false;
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
    await widget.onAddNote?.call(text);
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final jc = widget.jc;
    return Column(
      children: [
        Container(height: 1, color: jc.border),
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Icon(Icons.sticky_note_2_outlined,
                    size: 13, color: jc.textMuted),
                const SizedBox(width: 6),
                Text(
                  'Notas (${widget.notes.length})',
                  style: GoogleFonts.plusJakartaSans(
                    color: jc.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                AnimatedRotation(
                  turns: _expanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(Icons.keyboard_arrow_down,
                      size: 14, color: jc.textFaint),
                ),
              ],
            ),
          ),
        ),
        if (_expanded) ...[
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            decoration: BoxDecoration(
              color: jc.bgElevated,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: jc.borderSoft),
            ),
            child: Column(
              children: [
                ...widget.notes.map((n) => _NoteTile(
                      note: n,
                      jc: jc,
                      onEdit: widget.onEditNote != null
                          ? () => widget.onEditNote!(n)
                          : null,
                      onDelete: widget.onDeleteNote != null
                          ? () => widget.onDeleteNote!(n.id)
                          : null,
                    )),
                if (widget.onAddNote != null) ...[
                  if (widget.notes.isNotEmpty)
                    Divider(height: 1, color: jc.borderSoft),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _ctrl,
                            style: GoogleFonts.plusJakartaSans(
                                color: jc.textPrimary, fontSize: 12),
                            decoration: InputDecoration(
                              hintText: 'Agregar nota…',
                              hintStyle: GoogleFonts.plusJakartaSans(
                                  color: jc.textFaint, fontSize: 12),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              filled: true,
                              fillColor: jc.bgSurface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide: BorderSide(color: jc.borderSoft),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide: BorderSide(color: jc.borderSoft),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide:
                                    BorderSide(color: jc.accent, width: 1.5),
                              ),
                            ),
                            onSubmitted: (_) => _submit(),
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: _sending ? null : _submit,
                          child: Container(
                            width: 32, height: 32,
                            decoration: BoxDecoration(
                              color: jc.textMuted,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: _sending
                                ? Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: jc.bgBase),
                                  )
                                : Icon(Icons.send_rounded,
                                    size: 14, color: jc.bgBase),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _NoteTile extends StatelessWidget {
  const _NoteTile({required this.note, required this.jc, this.onEdit, this.onDelete});
  final AppProjectNote note;
  final JapandiColors jc;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: onEdit,
      child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.sticky_note_2_outlined, size: 13, color: jc.textFaint),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(note.text,
                    style: GoogleFonts.plusJakartaSans(
                        color: jc.textPrimary, fontSize: 12, height: 1.4)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(note.author,
                        style: GoogleFonts.plusJakartaSans(
                            color: jc.textMuted, fontSize: 10,
                            fontWeight: FontWeight.w500)),
                    const SizedBox(width: 6),
                    Text(
                      DateFormat('dd/MM/yy').format(note.createdAt),
                      style: GoogleFonts.dmMono(
                          color: jc.textFaint, fontSize: 10),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onEdit != null)
                GestureDetector(
                  onTap: onEdit,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 6, top: 2),
                    child: Icon(Icons.edit_outlined, size: 13, color: jc.textMuted),
                  ),
                ),
              if (onDelete != null)
                GestureDetector(
                  onTap: onDelete,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 6, top: 2),
                    child: Icon(Icons.close, size: 12, color: jc.textFaint),
                  ),
                ),
            ],
          ),
        ],
      ),
      ),
    );
  }
}

// ── Comment Tile ─────────────────────────────────────────────────

class _CommentTile extends StatelessWidget {
  const _CommentTile({
    required this.comment,
    required this.projectColor,
    required this.jc,
    this.onEdit,
    this.onDelete,
  });
  final AppComment comment;
  final Color projectColor;
  final JapandiColors jc;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: onEdit,
      child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22, height: 22,
            decoration: BoxDecoration(
                color: projectColor, shape: BoxShape.circle),
            child: Center(
              child: Text(
                comment.author.isNotEmpty
                    ? comment.author[0].toUpperCase()
                    : '?',
                style: GoogleFonts.plusJakartaSans(
                    color: Colors.white, fontSize: 10,
                    fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(comment.author,
                        style: GoogleFonts.plusJakartaSans(
                            color: jc.textSec, fontSize: 11,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(width: 6),
                    Text(
                      DateFormat('dd/MM/yy HH:mm').format(comment.createdAt),
                      style: GoogleFonts.dmMono(
                          color: jc.textFaint, fontSize: 10),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(comment.text,
                    style: GoogleFonts.plusJakartaSans(
                        color: jc.textPrimary, fontSize: 12, height: 1.4)),
              ],
            ),
          ),
          if (onEdit != null)
            GestureDetector(
              onTap: onEdit,
              child: Padding(
                padding: const EdgeInsets.only(left: 6, top: 2),
                child: Icon(Icons.edit_outlined, size: 12, color: jc.textMuted),
              ),
            ),
          if (onDelete != null)
            GestureDetector(
              onTap: onDelete,
              child: Padding(
                padding: const EdgeInsets.only(left: 6, top: 2),
                child: Icon(Icons.close, size: 12, color: jc.textFaint),
              ),
            ),
        ],
      ),
      ),
    );
  }
}

// ── Status Chip ──────────────────────────────────────────────────

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.jc,
    this.subLabel,
    this.color,
    this.bgColor,
  });

  final String label;
  final String? subLabel;
  final JapandiColors jc;
  final Color? color;
  final Color? bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor ?? jc.bgElevated,
        border: Border.all(
            color: (color ?? jc.borderSoft).withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: subLabel != null
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label,
                    style: GoogleFonts.dmMono(
                        color: color ?? jc.textMuted, fontSize: 10)),
                Container(
                  width: 1, height: 10,
                  margin: const EdgeInsets.symmetric(horizontal: 5),
                  color: (color ?? jc.borderSoft).withValues(alpha: 0.4),
                ),
                Icon(Icons.check, size: 9,
                    color: TaskStatusColors.doneText.withValues(alpha: 0.8)),
                const SizedBox(width: 2),
                Text(subLabel!,
                    style: GoogleFonts.dmMono(
                        color: TaskStatusColors.doneText.withValues(alpha: 0.8),
                        fontSize: 10)),
              ],
            )
          : Text(label,
              style: GoogleFonts.dmMono(
                  color: color ?? jc.textMuted, fontSize: 10)),
    );
  }
}
