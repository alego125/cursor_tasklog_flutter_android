import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/api_client.dart';
import '../../domain/models/models.dart';

class ProjectsState {
  const ProjectsState({
    this.projects = const [],
    this.isLoading = false,
    this.error,
  });

  final List<AppProject> projects;
  final bool isLoading;
  final String? error;

  ProjectsState copyWith({
    List<AppProject>? projects,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) =>
      ProjectsState(
        projects: projects ?? this.projects,
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : (error ?? this.error),
      );
}

class ProjectsNotifier extends StateNotifier<ProjectsState> {
  ProjectsNotifier() : super(const ProjectsState());

  // ── Load ─────────────────────────────────────────────────────────

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final data = await ApiClient.getProjects();
      final projects = data
          .map((e) => AppProject.fromJson(e as Map<String, dynamic>))
          .toList();
      state = ProjectsState(projects: projects);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: ApiClient.parseError(e),
      );
    }
  }

  // ── Toggle task ───────────────────────────────────────────────────

  Future<void> toggleTask(int projectId, int taskId) async {
    final snapshot = state.projects;
    state = state.copyWith(
      projects: state.projects.map((p) {
        if (p.id != projectId) return p;
        return p.copyWith(
          tasks: p.tasks
              .map((t) => t.id == taskId
                  ? t.copyWith(done: !t.done, doneAt: !t.done ? DateTime.now() : null)
                  : t)
              .toList(),
        );
      }).toList(),
    );
    try {
      final updated = await ApiClient.toggleTask(taskId);
      final updatedTask = AppTask.fromJson(updated);
      state = state.copyWith(
        projects: state.projects.map((p) {
          if (p.id != projectId) return p;
          return p.copyWith(
            tasks: p.tasks.map((t) => t.id == taskId ? updatedTask : t).toList(),
          );
        }).toList(),
      );
    } catch (e) {
      state = state.copyWith(projects: snapshot, error: ApiClient.parseError(e));
    }
  }

  // ── Add project ───────────────────────────────────────────────────

  Future<void> addProject(String name, String colorHex) async {
    try {
      final data = await ApiClient.createProject(name, colorHex);
      final project = AppProject.fromJson(data);
      state = state.copyWith(projects: [...state.projects, project]);
    } catch (e) {
      state = state.copyWith(error: ApiClient.parseError(e));
    }
  }

  // ── Edit project ──────────────────────────────────────────────────

  Future<void> editProject(int id, String name, String colorHex) async {
    final snapshot = state.projects;
    state = state.copyWith(
      projects: state.projects
          .map((p) => p.id == id ? p.copyWith(name: name, colorHex: colorHex) : p)
          .toList(),
    );
    try {
      final data = await ApiClient.updateProject(id, name, colorHex);
      final updated = AppProject.fromJson(data);
      state = state.copyWith(
        projects: state.projects.map((p) => p.id == id ? updated : p).toList(),
      );
    } catch (e) {
      state = state.copyWith(projects: snapshot, error: ApiClient.parseError(e));
    }
  }

  // ── Delete project ────────────────────────────────────────────────

  Future<void> deleteProject(int id) async {
    final snapshot = state.projects;
    state = state.copyWith(
      projects: state.projects.where((p) => p.id != id).toList(),
    );
    try {
      await ApiClient.deleteProject(id);
    } catch (e) {
      state = state.copyWith(projects: snapshot, error: ApiClient.parseError(e));
    }
  }

  // ── Archive / Unarchive ───────────────────────────────────────────

  Future<void> archiveProject(int id) async {
    final snapshot = state.projects;
    state = state.copyWith(
      projects: state.projects
          .map((p) => p.id == id ? p.copyWith(archived: true) : p)
          .toList(),
    );
    try {
      await ApiClient.archiveProject(id);
    } catch (e) {
      state = state.copyWith(projects: snapshot, error: ApiClient.parseError(e));
    }
  }

  Future<void> unarchiveProject(int id) async {
    final snapshot = state.projects;
    state = state.copyWith(
      projects: state.projects
          .map((p) => p.id == id ? p.copyWith(archived: false) : p)
          .toList(),
    );
    try {
      await ApiClient.unarchiveProject(id);
    } catch (e) {
      state = state.copyWith(projects: snapshot, error: ApiClient.parseError(e));
    }
  }

  // ── Add task ──────────────────────────────────────────────────────

  Future<void> addTask(int projectId, Map<String, dynamic> taskData) async {
    try {
      final payload = {'project_id': projectId, ...taskData};
      final data = await ApiClient.createTask(payload);
      final task = AppTask.fromJson(data);
      state = state.copyWith(
        projects: state.projects.map((p) {
          if (p.id != projectId) return p;
          return p.copyWith(tasks: [...p.tasks, task]);
        }).toList(),
      );
    } catch (e) {
      state = state.copyWith(error: ApiClient.parseError(e));
    }
  }

  // ── Edit task ─────────────────────────────────────────────────────

  Future<void> editTask(
      int projectId, int taskId, Map<String, dynamic> data) async {
    final snapshot = state.projects;
    try {
      final updated = await ApiClient.updateTask(taskId, data);
      final updatedTask = AppTask.fromJson(updated);
      state = state.copyWith(
        projects: state.projects.map((p) {
          if (p.id != projectId) return p;
          return p.copyWith(
            tasks: p.tasks.map((t) => t.id == taskId ? updatedTask : t).toList(),
          );
        }).toList(),
      );
    } catch (e) {
      state = state.copyWith(projects: snapshot, error: ApiClient.parseError(e));
    }
  }

  // ── Delete task ───────────────────────────────────────────────────

  Future<void> deleteTask(int projectId, int taskId) async {
    final snapshot = state.projects;
    state = state.copyWith(
      projects: state.projects.map((p) {
        if (p.id != projectId) return p;
        return p.copyWith(tasks: p.tasks.where((t) => t.id != taskId).toList());
      }).toList(),
    );
    try {
      await ApiClient.deleteTask(taskId);
    } catch (e) {
      state = state.copyWith(projects: snapshot, error: ApiClient.parseError(e));
    }
  }

  // ── Notes ─────────────────────────────────────────────────────────

  Future<void> addNote(int projectId, String text) async {
    try {
      final data = await ApiClient.createProjectNote(
          {'project_id': projectId, 'text': text});
      final note = AppProjectNote.fromJson(data);
      state = state.copyWith(
        projects: state.projects.map((p) {
          if (p.id != projectId) return p;
          return p.copyWith(notes: [...p.notes, note]);
        }).toList(),
      );
    } catch (e) {
      state = state.copyWith(error: ApiClient.parseError(e));
    }
  }

  Future<void> editNote(
      int projectId, int noteId, String text, DateTime? createdAt) async {
    final snapshot = state.projects;
    try {
      final data = await ApiClient.updateProjectNote(noteId, text, createdAt);
      final updated = AppProjectNote.fromJson(data);
      state = state.copyWith(
        projects: state.projects.map((p) {
          if (p.id != projectId) return p;
          return p.copyWith(
            notes: p.notes.map((n) => n.id == noteId ? updated : n).toList(),
          );
        }).toList(),
      );
    } catch (e) {
      state = state.copyWith(projects: snapshot, error: ApiClient.parseError(e));
    }
  }

  Future<void> deleteNote(int projectId, int noteId) async {
    final snapshot = state.projects;
    state = state.copyWith(
      projects: state.projects.map((p) {
        if (p.id != projectId) return p;
        return p.copyWith(notes: p.notes.where((n) => n.id != noteId).toList());
      }).toList(),
    );
    try {
      await ApiClient.deleteProjectNote(noteId);
    } catch (e) {
      state = state.copyWith(projects: snapshot, error: ApiClient.parseError(e));
    }
  }

  // ── Comments ──────────────────────────────────────────────────────

  Future<void> addComment(int projectId, int taskId, String text) async {
    try {
      final data =
          await ApiClient.createComment({'task_id': taskId, 'text': text});
      final comment = AppComment.fromJson(data);
      state = state.copyWith(
        projects: state.projects.map((p) {
          if (p.id != projectId) return p;
          return p.copyWith(
            tasks: p.tasks.map((t) {
              if (t.id != taskId) return t;
              return t.copyWith(comments: [...t.comments, comment]);
            }).toList(),
          );
        }).toList(),
      );
    } catch (e) {
      state = state.copyWith(error: ApiClient.parseError(e));
    }
  }

  Future<void> editComment(int projectId, int taskId, int commentId,
      String text, DateTime? createdAt) async {
    final snapshot = state.projects;
    try {
      final data = await ApiClient.updateComment(commentId, text, createdAt);
      final updated = AppComment.fromJson(data);
      state = state.copyWith(
        projects: state.projects.map((p) {
          if (p.id != projectId) return p;
          return p.copyWith(
            tasks: p.tasks.map((t) {
              if (t.id != taskId) return t;
              return t.copyWith(
                comments: t.comments
                    .map((c) => c.id == commentId ? updated : c)
                    .toList(),
              );
            }).toList(),
          );
        }).toList(),
      );
    } catch (e) {
      state = state.copyWith(projects: snapshot, error: ApiClient.parseError(e));
    }
  }

  Future<void> deleteComment(int projectId, int taskId, int commentId) async {
    final snapshot = state.projects;
    state = state.copyWith(
      projects: state.projects.map((p) {
        if (p.id != projectId) return p;
        return p.copyWith(
          tasks: p.tasks.map((t) {
            if (t.id != taskId) return t;
            return t.copyWith(
                comments: t.comments.where((c) => c.id != commentId).toList());
          }).toList(),
        );
      }).toList(),
    );
    try {
      await ApiClient.deleteComment(commentId);
    } catch (e) {
      state = state.copyWith(projects: snapshot, error: ApiClient.parseError(e));
    }
  }

  // ── Members ───────────────────────────────────────────────────────

  Future<void> addMember(int projectId, int userId) async {
    try {
      final data = await ApiClient.addMember(projectId, userId);
      final member = AppMember.fromJson(data['member'] as Map<String, dynamic>);
      state = state.copyWith(
        projects: state.projects.map((p) {
          if (p.id != projectId) return p;
          return p.copyWith(members: [...p.members, member]);
        }).toList(),
      );
    } catch (e) {
      state = state.copyWith(error: ApiClient.parseError(e));
    }
  }

  Future<void> removeMember(int projectId, int userId) async {
    final snapshot = state.projects;
    state = state.copyWith(
      projects: state.projects.map((p) {
        if (p.id != projectId) return p;
        return p.copyWith(
            members: p.members.where((m) => m.id != userId).toList());
      }).toList(),
    );
    try {
      await ApiClient.removeMember(projectId, userId);
    } catch (e) {
      state = state.copyWith(projects: snapshot, error: ApiClient.parseError(e));
    }
  }

  void clearError() => state = state.copyWith(clearError: true);
}

final projectsProvider =
    StateNotifierProvider<ProjectsNotifier, ProjectsState>(
  (ref) => ProjectsNotifier(),
);
