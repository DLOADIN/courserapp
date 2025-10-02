import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/time_entry.dart';
import '../models/project.dart';
import '../models/task.dart';
import '../services/data_service.dart';

class AddTimeEntryScreen extends StatefulWidget {
  const AddTimeEntryScreen({super.key});

  @override
  State<AddTimeEntryScreen> createState() => _AddTimeEntryScreenState();
}

class _AddTimeEntryScreenState extends State<AddTimeEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();

  List<Project> _projects = [];
  List<Task> _tasks = [];
  Project? _selectedProject;
  Task? _selectedTask;
  DateTime _selectedDate = DateTime.now();
  int _hours = 0;
  int _minutes = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final projects = await DataService.getProjects();
    final tasks = await DataService.getTasks();

    setState(() {
      _projects = projects;
      _tasks = tasks;
      _isLoading = false;
    });
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  List<Task> get _filteredTasks {
    if (_selectedProject == null) return _tasks;
    return _tasks
        .where((task) => task.projectId == _selectedProject!.id)
        .toList();
  }

  Future<void> _saveTimeEntry() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedProject == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a project')),
        );
        return;
      }

      if (_selectedTask == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Please select a task')));
        return;
      }

      final totalTime = Duration(hours: _hours, minutes: _minutes);

      final entry = TimeEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        projectName: _selectedProject!.name,
        taskName: _selectedTask!.name,
        notes: _notesController.text,
        date: _selectedDate,
        totalTime: totalTime,
      );

      await DataService.saveTimeEntry(entry);

      if (mounted) {
        Navigator.pop(context, true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Time Entry'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Form(
        key: _formKey,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Total Time
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Total Time',
                  hintText: 'Enter time in hours and minutes',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter total time';
                  }
                  return null;
                },
                onChanged: (value) {
                  final parts = value.split(':');
                  if (parts.length == 2) {
                    _hours = int.tryParse(parts[0]) ?? 0;
                    _minutes = int.tryParse(parts[1]) ?? 0;
                  }
                },
              ),
              const SizedBox(height: 16),

              // Project Dropdown
              DropdownButtonFormField<Project>(
                decoration: const InputDecoration(labelText: 'Project Name'),
                value: _selectedProject,
                items: _projects.map((Project project) {
                  return DropdownMenuItem<Project>(
                    value: project,
                    child: Text(project.name),
                  );
                }).toList(),
                onChanged: (Project? newValue) {
                  setState(() {
                    _selectedProject = newValue;
                    _selectedTask = null; // Reset task when project changes
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return 'Please select a project';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Task Dropdown
              DropdownButtonFormField<Task>(
                decoration: const InputDecoration(labelText: 'Task Name'),
                value: _selectedTask,
                items: _filteredTasks.map((Task task) {
                  return DropdownMenuItem<Task>(
                    value: task,
                    child: Text(task.name),
                  );
                }).toList(),
                onChanged: (Task? newValue) {
                  setState(() {
                    _selectedTask = newValue;
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return 'Please select a task';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Notes
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  hintText: 'Enter any additional notes',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),

              // Date
              InkWell(
                onTap: _selectDate,
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Date'),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(DateFormat('dd/MM/yyyy').format(_selectedDate)),
                      const Icon(Icons.calendar_today),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Save Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveTimeEntry,
                  child: const Text('Save Time Entry'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
