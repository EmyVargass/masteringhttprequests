import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_task_manager/features/tasks/domain/entities/task.dart';
import 'package:smart_task_manager/core/network/dio_client.dart';
import 'package:smart_task_manager/core/storage/local_storage_service.dart';

// Provider for search term
final searchTermProvider = StateProvider<String>((ref) => '');

// Provider for filtered tasks
final filteredTasksProvider = Provider<List<Task>>((ref) {
  final tasks = ref.watch(tasksProvider);
  final searchTerm = ref.watch(searchTermProvider).toLowerCase();

  if (searchTerm.isEmpty) {
    return tasks;
  }

  return tasks
      .where(
        (task) =>
            task.title.toLowerCase().contains(searchTerm) ||
            task.description.toLowerCase().contains(searchTerm),
      )
      .toList();
});

// Simple provider for tasks
final tasksProvider = StateNotifierProvider<TasksNotifier, List<Task>>((ref) {
  return TasksNotifier(
    ref.read(dioClientProvider),
    ref.read(localStorageServiceProvider),
  );
});

class TasksNotifier extends StateNotifier<List<Task>> {
  TasksNotifier(this._dioClient, this._storageService) : super([]) {
    _loadTasksFromStorage();
  }

  final DioClient _dioClient;
  final LocalStorageService _storageService;

  // Load tasks from local storage on initialization
  Future<void> _loadTasksFromStorage() async {
    final savedTasks = await _storageService.loadTasks();
    if (savedTasks.isNotEmpty) {
      state = savedTasks;
      print('✅ Loaded ${savedTasks.length} tasks from storage');
    }
  }

  // Save tasks to local storage
  Future<void> _saveTasksToStorage() async {
    await _storageService.saveTasks(state);
  }

  Future<void> createTask(String title, String description) async {
    // Generate a unique local ID to avoid conflicts
    final localId = DateTime.now().millisecondsSinceEpoch;
    
    try {
      // Make real HTTP POST request to JSONPlaceholder API
      await _dioClient.post(
        '/posts',
        data: {
          'title': title,
          'body': description,
          'userId': 1,
        },
      );

      // Always use local ID to avoid conflicts (JSONPlaceholder always returns 101)
      final newTask = Task(
        id: localId,
        title: title,
        description: description,
      );

      // Add to local state
      state = [...state, newTask];

      // Save to storage
      await _saveTasksToStorage();

      print('✅ Task created successfully! Local ID: $localId');
    } catch (e) {
      print('❌ Error creating task: $e');
      // Still add to local state even if API call fails (offline functionality)
      final newTask = Task(
        id: localId,
        title: title,
        description: description,
      );
      state = [...state, newTask];

      // Save to storage
      await _saveTasksToStorage();
    }
  }

  Future<void> getTasks() async {
    try {
      // Make real HTTP GET request to JSONPlaceholder API
      final response = await _dioClient.get('/posts?userId=1');

      final responseData = response.data as List<dynamic>;
      final serverTasks = responseData.take(3).map((json) {
        final taskJson = json as Map<String, dynamic>;
        return Task(
          id: taskJson['id'] as int? ?? 0,
          title: taskJson['title'] as String? ?? '',
          description: taskJson['body'] as String? ?? '',
        );
      }).toList();

      // Combine existing local tasks with server tasks
      // Avoid duplicates by checking IDs
      final existingIds = state.map((task) => task.id).toSet();
      final newServerTasks = serverTasks
          .where((task) => !existingIds.contains(task.id))
          .toList();

      state = [...state, ...newServerTasks];

      // Save to storage if new tasks were added
      if (newServerTasks.isNotEmpty) {
        await _saveTasksToStorage();
      }

      print('✅ Tasks loaded successfully! Added: ${newServerTasks.length}, Total: ${state.length}');
    } catch (e) {
      print('❌ Error loading tasks: $e');
    }
  }

  // Update existing task
  Future<void> updateTask(int taskId, String title, String description) async {
    print('🔄 Attempting to update task with ID: $taskId');
    print('🔄 Current tasks in state: ${state.map((t) => 'ID: ${t.id}, Title: ${t.title}').toList()}');
    
    try {
      // Make real HTTP PUT request to JSONPlaceholder API
      await _dioClient.put(
        '/posts/$taskId',
        data: {
          'id': taskId,
          'title': title,
          'body': description,
          'userId': 1,
        },
      );

      print('✅ Task updated on server!');
    } catch (e) {
      print('❌ Error updating task on server: $e');
      // Continue with local update even if API call fails
    }

    // Update task in local state
    state = state.map((task) {
      if (task.id == taskId) {
        print('✅ Found task to update: ${task.id} -> New title: $title');
        return Task(
          id: taskId,
          title: title,
          description: description,
          completed: task.completed,
        );
      }
      return task;
    }).toList();

    // Save to storage
    await _saveTasksToStorage();

    // Verify update
    final updatedTask = state.firstWhere(
      (task) => task.id == taskId,
      orElse: () => Task(id: -1, title: '', description: ''),
    );
    
    if (updatedTask.id != -1) {
      print('✅ Task updated successfully: ID $taskId, Title: ${updatedTask.title}');
    } else {
      print('⚠️ Task with ID $taskId not found for update');
      print('Available task IDs: ${state.map((t) => t.id).toList()}');
    }
  }

  Future<void> clearAllTasks() async {
    state = [];
    await _storageService.clearTasks();
    print('✅ All tasks cleared');
  }

  Future<void> deleteTask(int taskId) async {
    try {
      // Make HTTP DELETE request
      await _dioClient.delete('/posts/$taskId');
      print('✅ Task deleted from server: $taskId');
    } catch (e) {
      print('❌ Error deleting task from server: $e');
      // Continue with local deletion even if API call fails
    }
    
    // Remove from local state
    final initialLength = state.length;
    state = state.where((task) => task.id != taskId).toList();
    final finalLength = state.length;
    
    // Save to storage
    await _saveTasksToStorage();
    
    if (initialLength > finalLength) {
      print('✅ Task deleted locally: $taskId');
    } else {
      print('⚠️ Task with ID $taskId not found');
    }
  }
}
