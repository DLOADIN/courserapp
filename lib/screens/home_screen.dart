import 'package:flutter/material.dart';
import '../models/time_entry.dart';
import '../services/data_service.dart';
import 'add_time_entry_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  List<TimeEntry> _timeEntries = [];
  bool _isLoading = true;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadTimeEntries();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadTimeEntries() async {
    setState(() {
      _isLoading = true;
    });

    final entries = await DataService.getTimeEntries();
    setState(() {
      _timeEntries = entries;
      _isLoading = false;
    });
  }

  Future<void> _deleteTimeEntry(String id) async {
    await DataService.deleteTimeEntry(id);
    await _loadTimeEntries();
  }

  void _showDeleteConfirmation(TimeEntry entry) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Entry'),
          content: Text('Are you sure you want to delete this time entry?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _deleteTimeEntry(entry.id);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.timer_off, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No time entries yet',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the + button to add your first time entry',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildTimeEntryCard(TimeEntry entry) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primary,
          child: Text(
            entry.formattedTime,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(entry.projectName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Task: ${entry.taskName}'),
            if (entry.notes.isNotEmpty) Text('Notes: ${entry.notes}'),
            Text('Date: ${entry.formattedDate}'),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete, color: Colors.red),
          onPressed: () => _showDeleteConfirmation(entry),
        ),
        isThreeLine: true,
      ),
    );
  }

  Widget _buildGroupedEntries() {
    final groupedEntries = <String, List<TimeEntry>>{};

    for (final entry in _timeEntries) {
      if (!groupedEntries.containsKey(entry.projectName)) {
        groupedEntries[entry.projectName] = [];
      }
      groupedEntries[entry.projectName]!.add(entry);
    }

    return ListView.builder(
      itemCount: groupedEntries.length,
      itemBuilder: (context, index) {
        final projectName = groupedEntries.keys.elementAt(index);
        final entries = groupedEntries[projectName]!;

        return Card(
          margin: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  projectName,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              ...entries.map((entry) => _buildTimeEntryCard(entry)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAllEntries() {
    return ListView.builder(
      itemCount: _timeEntries.length,
      itemBuilder: (context, index) {
        return _buildTimeEntryCard(_timeEntries[index]);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Time Tracker'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadTimeEntries,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'All Entries'),
            Tab(text: 'By Project'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _timeEntries.isEmpty
          ? _buildEmptyState()
          : TabBarView(
              controller: _tabController,
              children: [_buildAllEntries(), _buildGroupedEntries()],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddTimeEntryScreen()),
          );
          if (result == true) {
            _loadTimeEntries();
          }
        },
        tooltip: 'Add Time Entry',
        child: const Icon(Icons.add),
      ),
    );
  }
}
