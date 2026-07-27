import 'package:flutter/material.dart';

Color hexToColor(String hex) {
  final val = hex.replaceAll('#', '');
  return Color(int.parse('FF$val', radix: 16));
}

enum TaskStatus { overdue, warning, ok, done }

TaskStatus getTaskStatus(DateTime? dueDate, bool done) {
  if (done) return TaskStatus.done;
  if (dueDate == null) return TaskStatus.ok;
  final today = DateTime.now();
  final todayOnly = DateTime(today.year, today.month, today.day);
  final dueOnly   = DateTime(dueDate.year, dueDate.month, dueDate.day);
  if (dueOnly.compareTo(todayOnly) <= 0) return TaskStatus.overdue;
  final diff = dueOnly.difference(todayOnly).inDays;
  if (diff <= 3) return TaskStatus.warning;
  return TaskStatus.ok;
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
  });

  final int id;
  final String name;
  final String username;
  final String email;

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as int,
        name: json['name'] as String,
        username: json['username'] as String? ?? '',
        email: json['email'] as String,
      );
}

class AppComment {
  const AppComment({
    required this.id,
    required this.taskId,
    required this.author,
    required this.text,
    required this.createdAt,
  });

  final int id;
  final int taskId;
  final String author;
  final String text;
  final DateTime createdAt;

  factory AppComment.fromJson(Map<String, dynamic> json) => AppComment(
        id: json['id'] as int,
        taskId: json['task_id'] as int,
        author: json['author'] as String? ?? '',
        text: json['text'] as String,
        createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'task_id': taskId,
        'author': author,
        'text': text,
        'created_at': createdAt.toIso8601String(),
      };
}

class AppTask {
  const AppTask({
    required this.id,
    required this.projectId,
    required this.title,
    this.description,
    this.responsible,
    this.dueDate,
    this.createdAt,
    required this.done,
    this.doneAt,
    this.priority,
    this.comments = const [],
  });

  final int id;
  final int projectId;
  final String title;
  final String? description;
  final String? responsible;
  final DateTime? dueDate;
  final DateTime? createdAt;
  final bool done;
  final DateTime? doneAt;
  final String? priority; // 'low' | 'medium' | 'high'
  final List<AppComment> comments;

  factory AppTask.fromJson(Map<String, dynamic> json) => AppTask(
        id: json['id'] as int,
        projectId: json['project_id'] as int,
        title: json['title'] as String,
        description: json['description'] as String?,
        responsible: json['responsible'] as String?,
        dueDate: json['due_date'] != null
            ? DateTime.tryParse(json['due_date'] as String)
            : null,
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'] as String)?.toLocal()
            : null,
        done: json['done'] as bool? ?? false,
        doneAt: json['done_at'] != null
            ? DateTime.tryParse(json['done_at'] as String)?.toLocal()
            : null,
        priority: json['priority'] as String?,
        comments: (json['comments'] as List<dynamic>? ?? [])
            .map((c) => AppComment.fromJson(c as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'project_id': projectId,
        'title': title,
        'description': description,
        'responsible': responsible,
        'due_date': dueDate?.toIso8601String(),
        'created_at': createdAt?.toIso8601String(),
        'done': done,
        'done_at': doneAt?.toIso8601String(),
        'priority': priority,
        'comments': comments.map((c) => c.toJson()).toList(),
      };

  AppTask copyWith({
    bool? done,
    DateTime? doneAt,
    String? title,
    String? description,
    bool clearDescription = false,
    String? responsible,
    bool clearResponsible = false,
    DateTime? dueDate,
    bool clearDueDate = false,
    String? priority,
    bool clearPriority = false,
    List<AppComment>? comments,
  }) =>
      AppTask(
        id: id,
        projectId: projectId,
        title: title ?? this.title,
        description:
            clearDescription ? null : (description ?? this.description),
        responsible:
            clearResponsible ? null : (responsible ?? this.responsible),
        dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
        createdAt: createdAt,
        done: done ?? this.done,
        doneAt: doneAt ?? this.doneAt,
        priority: clearPriority ? null : (priority ?? this.priority),
        comments: comments ?? this.comments,
      );
}

class AppProjectNote {
  const AppProjectNote({
    required this.id,
    required this.projectId,
    required this.text,
    required this.author,
    required this.createdAt,
  });

  final int id;
  final int projectId;
  final String text;
  final String author;
  final DateTime createdAt;

  factory AppProjectNote.fromJson(Map<String, dynamic> json) => AppProjectNote(
        id: json['id'] as int,
        projectId: json['project_id'] as int,
        text: json['text'] as String,
        author: json['author'] as String? ?? '',
        createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'project_id': projectId,
        'text': text,
        'author': author,
        'created_at': createdAt.toIso8601String(),
      };
}

class AppMember {
  const AppMember({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  final int id;
  final String name;
  final String email;
  final String role;

  factory AppMember.fromJson(Map<String, dynamic> json) => AppMember(
        id: json['id'] as int,
        name: json['name'] as String,
        email: json['email'] as String,
        role: json['role'] as String? ?? 'member',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role,
      };
}

class AppProject {
  const AppProject({
    required this.id,
    required this.name,
    required this.colorHex,
    this.archived = false,
    this.tasks = const [],
    this.notes = const [],
    this.members = const [],
  });

  final int id;
  final String name;
  final String colorHex;
  final bool archived;
  final List<AppTask> tasks;
  final List<AppProjectNote> notes;
  final List<AppMember> members;

  Color get color => hexToColor(colorHex);
  int get memberCount => members.length;
  int get noteCount => notes.length;

  int get overdueCount => tasks
      .where((t) => getTaskStatus(t.dueDate, t.done) == TaskStatus.overdue)
      .length;

  int get warningCount => tasks
      .where((t) => getTaskStatus(t.dueDate, t.done) == TaskStatus.warning)
      .length;

  double get progress {
    if (tasks.isEmpty) return 0.0;
    return tasks.where((t) => t.done).length / tasks.length;
  }

  factory AppProject.fromJson(Map<String, dynamic> json) => AppProject(
        id: json['id'] as int,
        name: json['name'] as String,
        colorHex: json['color'] as String? ?? '#6366f1',
        archived: json['archived'] as bool? ?? false,
        tasks: (json['tasks'] as List<dynamic>? ?? [])
            .map((t) => AppTask.fromJson(t as Map<String, dynamic>))
            .toList(),
        notes: (json['notes'] as List<dynamic>? ?? [])
            .map((n) => AppProjectNote.fromJson(n as Map<String, dynamic>))
            .toList(),
        members: (json['members'] as List<dynamic>? ?? [])
            .map((m) => AppMember.fromJson(m as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'color': colorHex,
        'archived': archived,
        'tasks': tasks.map((t) => t.toJson()).toList(),
        'notes': notes.map((n) => n.toJson()).toList(),
        'members': members.map((m) => m.toJson()).toList(),
      };

  AppProject copyWith({
    String? name,
    String? colorHex,
    bool? archived,
    List<AppTask>? tasks,
    List<AppProjectNote>? notes,
    List<AppMember>? members,
  }) =>
      AppProject(
        id: id,
        name: name ?? this.name,
        colorHex: colorHex ?? this.colorHex,
        archived: archived ?? this.archived,
        tasks: tasks ?? this.tasks,
        notes: notes ?? this.notes,
        members: members ?? this.members,
      );
}
