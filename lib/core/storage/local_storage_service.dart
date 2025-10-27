import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_task_manager/features/tasks/domain/entities/task.dart';

// Provider for LocalStorageService
final localStorageServiceProvider = Provider<LocalStorageService>((ref) {
  return LocalStorageService();
});

class LocalStorageService {
  static const String _tasksKey = 'saved_tasks';

  Future<List<Task>> loadTasks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final tasksJson = prefs.getString(_tasksKey);

      if (tasksJson == null) {
        return [];
      }

      final List<dynamic> tasksList = json.decode(tasksJson) as List<dynamic>;
      return tasksList
          .map(
            (json) => Task(
              id: json['id'] as int?,
              title: json['title'] as String,
              description: json['description'] as String,
              completed: json['completed'] as bool? ?? false,
            ),
          )
          .toList();
    } catch (e) {
      print('❌ Error loading tasks from storage: $e');
      return [];
    }
  }

  Future<void> saveTasks(List<Task> tasks) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final tasksJson = tasks
          .map(
            (task) => {
              'id': task.id,
              'title': task.title,
              'description': task.description,
              'completed': task.completed,
            },
          )
          .toList();

      await prefs.setString(_tasksKey, json.encode(tasksJson));
      print('✅ Tasks saved successfully! Count: ${tasks.length}');
    } catch (e) {
      print('❌ Error saving tasks to storage: $e');
    }
  }

  Future<void> clearTasks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tasksKey);
      print('✅ Tasks cleared from storage');
    } catch (e) {
      print('❌ Error clearing tasks from storage: $e');
    }
  }
}
