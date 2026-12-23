part of 'storely_ai.dart';

class _Thread {
  /// The server's conversation id; also scopes the day's AI allowance.
  final String id;
  DateTime date = DateTime.now();
  String title = '';
  List<Json> messages = [];

  /// Model memory in the neutral form of contract v3, sent back unchanged.
  List<Json> history = [];
  _Thread() : id = const Uuid().v4();
  _Thread.read(Json j)
    : id = j['id'] as String? ?? const Uuid().v4(),
      date = DateTime.parse(j['date']),
      title = j['title'],
      messages = List<Json>.from(j['messages']),
      history = switch (j) {
        {'memory': final List<dynamic> memory}
            when memory.every(isHistoryItem) =>
          memory.cast<Json>(),
        // Saved by contract v2. The messages above are kept either way.
        {'history': final List<dynamic> old} => convertV2History(old),
        _ => [],
      };
  Json json({bool memory = true}) => {
    'id': id,
    'title': title,
    'date': date.toIso8601String(),
    'messages': messages,
    if (memory && history.isNotEmpty) 'memory': history,
  };
  String get day {
    final now = DateTime.now();
    if (DateUtils.isSameDay(date, now)) return 'Today';
    if (DateUtils.isSameDay(date, DateTime(now.year, now.month, now.day - 1))) {
      return 'Yesterday';
    }
    return DateFormat.yMMMd().format(date);
  }
}

Widget _threadRow(
  _Thread c,
  VoidCallback open, {
  ValueChanged<String>? action,
}) {
  final m = c.messages.first;
  final cards = m['cards'] as List?;
  final kind = cards != null && cards.isNotEmpty
      ? (cards.first as Map)['kind']
      : m['kind'];
  return ListTile(
    dense: true,
    minLeadingWidth: 28,
    horizontalTitleGap: 10,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
    onTap: open,
    leading: _tile(switch (kind) {
      'photo' => Icons.document_scanner_outlined,
      'stock' => Icons.inventory_2_outlined,
      'bill' => Icons.receipt_long_outlined,
      _ => Icons.chat_bubble_outline_rounded,
    }),
    title: Text(
      c.title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
    ),
    subtitle: Text(m['q'], maxLines: 1, overflow: TextOverflow.ellipsis),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          DateFormat.jm().format(c.date),
          style: const TextStyle(fontSize: 12),
        ),
        if (action != null)
          PopupMenuButton<String>(
            onSelected: action,
            itemBuilder: (_) => [
              for (final name in ['Rename', 'Delete'])
                PopupMenuItem(value: name, child: Text(name)),
            ],
          ),
      ],
    ),
  );
}

class _History extends StatefulWidget {
  final List<_Thread> chats;
  final VoidCallback save;
  const _History(this.chats, this.save);
  @override
  State<_History> createState() => _HistoryState();
}

class _HistoryState extends State<_History> {
  String query = '';
  Future<void> edit(_Thread c, String action) async {
    if (action == 'Delete') {
      final index = widget.chats.indexOf(c);
      setState(() => widget.chats.remove(c));
      widget.save();
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('Conversation deleted'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () {
                if (!mounted) return;
                setState(
                  () => widget.chats.insert(
                    math.min(index, widget.chats.length),
                    c,
                  ),
                );
                widget.save();
              },
            ),
          ),
        );
      return;
    }
    String name = c.title;
    final title = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename conversation'),
        content: TextFormField(
          initialValue: name,
          autofocus: true,
          maxLength: 100,
          onChanged: (s) => name = s,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, name.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (mounted && title != null && title.isNotEmpty) {
      setState(() => c.title = title);
      widget.save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<_Thread>>{};
    for (final c in widget.chats) {
      if (query.isEmpty ||
          c.title.toLowerCase().contains(query) ||
          c.messages.any(
            (m) => m['q'].toString().toLowerCase().contains(query),
          )) {
        (groups[c.day] ??= []).add(c);
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Conversations')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              onChanged: (s) => setState(() => query = s.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search conversations',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppColors.surfaceOf(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            if (groups.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  query.isEmpty
                      ? 'Your chats will appear here.'
                      : 'No conversations found',
                  textAlign: TextAlign.center,
                ),
              ),
            for (final g in groups.entries) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 22, 0, 8),
                child: Text(
                  g.key,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              _card(
                context,
                Column(
                  children: [
                    for (final c in g.value)
                      _threadRow(
                        c,
                        () => Navigator.pop(context, c),
                        action: (s) => edit(c, s),
                      ),
                  ],
                ),
                padding: 0,
              ),
            ],
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Conversations are private to this account and shop on this device.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
