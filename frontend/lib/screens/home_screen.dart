import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import 'task_list_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Lists'),
        actions: [
          if (!kIsWeb) const _SyncButton(),
        ],
      ),
      body: const _Body(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddListDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('New List'),
      ),
    );
  }

  void _showAddListDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => const _AddListDialog(),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.lists.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.checklist_rounded,
                size: 64,
                color: Theme.of(context).colorScheme.outlineVariant),
            const SizedBox(height: 16),
            Text('No lists yet',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('Tap + to create your first list',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.outline,
                    )),
          ],
        ),
      );
    }

    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
      onReorder: (oldIndex, newIndex) =>
          context.read<AppState>().reorderLists(oldIndex, newIndex),
      itemCount: state.lists.length,
      itemBuilder: (context, index) {
        final list = state.lists[index];
        final taskCount = state.tasksFor(list.id).length;
        final doneCount =
            state.tasksFor(list.id).where((t) => t.completed).length;

        return Card(
          key: ValueKey(list.id),
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor:
                  Theme.of(context).colorScheme.primaryContainer,
              child: Text(
                list.title.isNotEmpty
                    ? list.title[0].toUpperCase()
                    : '?',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(list.title,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: taskCount > 0
                ? Text('$doneCount / $taskCount done')
                : const Text('No tasks'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (taskCount > 0)
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: CircularProgressIndicator(
                      value: taskCount > 0 ? doneCount / taskCount : 0,
                      strokeWidth: 3,
                      backgroundColor: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                    ),
                  ),
                const SizedBox(width: 8),
                PopupMenuButton<String>(
                  onSelected: (v) => _onMenuAction(context, v, list.id, list.title),
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'rename', child: Text('Rename')),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete', style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              ],
            ),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TaskListScreen(
                  listId: list.id,
                  listTitle: list.title,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _onMenuAction(
      BuildContext context, String action, String listId, String title) {
    if (action == 'rename') {
      _showRenameDialog(context, listId, title);
    } else if (action == 'delete') {
      _showDeleteConfirm(context, listId, title);
    }
  }

  void _showRenameDialog(
      BuildContext context, String listId, String currentTitle) {
    final ctrl = TextEditingController(text: currentTitle);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename List'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'List name',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (_) => _doRename(ctx, listId, ctrl.text),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => _doRename(ctx, listId, ctrl.text),
              child: const Text('Save')),
        ],
      ),
    );
  }

  void _doRename(BuildContext context, String listId, String title) {
    if (title.trim().isEmpty) return;
    context.read<AppState>().updateListTitle(listId, title.trim());
    Navigator.pop(context);
  }

  void _showDeleteConfirm(
      BuildContext context, String listId, String title) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete List?'),
        content: Text('Delete "$title" and all its tasks?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () {
              context.read<AppState>().deleteList(listId);
              Navigator.pop(ctx);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _AddListDialog extends StatefulWidget {
  const _AddListDialog();

  @override
  State<_AddListDialog> createState() => _AddListDialogState();
}

class _AddListDialogState extends State<_AddListDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (_ctrl.text.trim().isEmpty) return;
    context.read<AppState>().addList(_ctrl.text.trim());
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New List'),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'List name',
          border: OutlineInputBorder(),
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(onPressed: _submit, child: const Text('Create')),
      ],
    );
  }
}

class _SyncButton extends StatelessWidget {
  const _SyncButton();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    if (state.isSyncing) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    return IconButton(
      icon: Stack(
        children: [
          const Icon(Icons.sync),
          if (state.syncError != null)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.error,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
      tooltip: state.lastSyncTime != null
          ? 'Last sync: ${_formatTime(state.lastSyncTime!)}'
          : 'Sync with server',
      onPressed: () async {
        await context.read<AppState>().syncWithServer();
        if (context.mounted && state.syncError != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Sync failed: ${state.syncError}'),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        } else if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Synced successfully')),
          );
        }
      },
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }
}
