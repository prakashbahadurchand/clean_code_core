import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'devtools_graphql_link.dart';
import 'devtools_pretty.dart';

/// GraphQL Inspector tab view.
///
/// Shows the list beside the details on wide screens, and opens the details in
/// a bottom sheet on narrow ones.
class DevtoolsGraphqlInspectorTabView extends StatefulWidget {
  const DevtoolsGraphqlInspectorTabView({
    super.key,
    this.mobileSplitBreakpoint = 720,
  });

  /// Width from which the split view is used.
  final double mobileSplitBreakpoint;

  @override
  State<DevtoolsGraphqlInspectorTabView> createState() =>
      _DevtoolsGraphqlInspectorTabViewState();
}

class _DevtoolsGraphqlInspectorTabViewState
    extends State<DevtoolsGraphqlInspectorTabView>
    with AutomaticKeepAliveClientMixin {
  final _controller = DevtoolsGraphqlController.instance;
  final Set<String> _types = {};
  String _search = '';
  bool _errorsOnly = false;
  bool _inFlightOnly = false;
  String? _selectedId;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final entries = _filtered;
        return Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              _buildToolbar(context),
              const SizedBox(height: 8),
              _buildFilters(),
              const SizedBox(height: 8),
              Expanded(child: _buildBody(entries)),
            ],
          ),
        );
      },
    );
  }

  List<DevtoolsGraphqlEntry> get _filtered {
    final search = _search.trim().toLowerCase();
    return _controller.entries.where((e) {
      if (_errorsOnly && !e.hasError) return false;
      if (_inFlightOnly && !e.inFlight) return false;
      if (_types.isNotEmpty && !_types.contains(e.operationType)) return false;
      return search.isEmpty ||
          [
            e.operationName,
            e.query,
            e.errorMessage,
            e.errorCode,
            e.statusCode,
          ].join(' ').toLowerCase().contains(search);
    }).toList();
  }

  Widget _buildToolbar(BuildContext context) {
    final theme = Theme.of(context);
    final all = _controller.entries;
    final errors = all.where((e) => e.hasError).length;
    final durations = [
      for (final e in all)
        if (e.operationType != 'Subscription') ?e.duration?.inMilliseconds,
    ];
    final average = durations.isEmpty
        ? null
        : durations.reduce((a, b) => a + b) ~/ durations.length;

    return Row(
      children: [
        const Icon(Icons.graphic_eq, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('GraphQL', style: theme.textTheme.titleMedium),
              Text(
                [
                  '${all.length} operations',
                  '$errors failed',
                  if (average != null) 'avg $average ms',
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'How to connect',
          onPressed: () => _showHowTo(context),
          icon: const Icon(Icons.help_outline),
        ),
        IconButton(
          tooltip: _controller.paused ? 'Resume capture' : 'Pause capture',
          onPressed: () => _controller.setPaused(!_controller.paused),
          icon: Icon(_controller.paused ? Icons.play_arrow : Icons.pause),
        ),
        IconButton(
          tooltip: 'Clear',
          onPressed: _controller.clear,
          icon: const Icon(Icons.delete_sweep),
        ),
      ],
    );
  }

  Widget _buildFilters() => Column(
    children: [
      TextField(
        textInputAction: TextInputAction.search,
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: 'Search name / document / error / status…',
          isDense: true,
          border: OutlineInputBorder(),
        ),
        onChanged: (value) => setState(() => _search = value),
      ),
      const SizedBox(height: 8),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: 8,
          children: [
            FilterChip(
              label: const Text('Errors'),
              selected: _errorsOnly,
              onSelected: (value) => setState(() => _errorsOnly = value),
            ),
            FilterChip(
              label: const Text('In-flight'),
              selected: _inFlightOnly,
              onSelected: (value) => setState(() => _inFlightOnly = value),
            ),
            for (final type in const ['Query', 'Mutation', 'Subscription'])
              FilterChip(
                label: Text(type),
                selected: _types.contains(type),
                onSelected: (value) => setState(
                  () => value ? _types.add(type) : _types.remove(type),
                ),
              ),
          ],
        ),
      ),
    ],
  );

  Widget _buildBody(List<DevtoolsGraphqlEntry> entries) => LayoutBuilder(
    builder: (context, constraints) {
      final isWide = constraints.maxWidth >= widget.mobileSplitBreakpoint;
      final list = Card(
        clipBehavior: Clip.antiAlias,
        child: entries.isEmpty
            ? _EmptyState(
                message: _controller.entries.isNotEmpty
                    ? 'No operations match the filters'
                    : _controller.paused
                    ? 'GraphQL capture paused'
                    : 'No GraphQL operations yet',
                onHowTo: _controller.entries.isEmpty
                    ? () => _showHowTo(context)
                    : null,
              )
            : ListView.separated(
                itemCount: entries.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  return _EntryTile(
                    entry: entry,
                    selected: isWide && entry.id == _selectedId,
                    onTap: () {
                      setState(() => _selectedId = entry.id);
                      if (!isWide) _openSheet(context, entry);
                    },
                  );
                },
              ),
      );
      if (!isWide) return list;

      final selected = entries.where((e) => e.id == _selectedId).firstOrNull;
      return Row(
        spacing: 10,
        children: [
          Expanded(flex: 4, child: list),
          Expanded(
            flex: 6,
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: selected == null
                  ? const Center(child: Text('Select an operation'))
                  : _EntryDetails(key: ValueKey(selected.id), entry: selected),
            ),
          ),
        ],
      );
    },
  );

  void _openSheet(BuildContext context, DevtoolsGraphqlEntry entry) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (context) => SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.88,
          // Follows the entry, so a pending operation updates while open.
          child: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) => _EntryDetails(
              entry: _controller.entries.firstWhere(
                (e) => e.id == entry.id,
                orElse: () => entry,
              ),
            ),
          ),
        ),
      ),
    );
  }

  static void _showHowTo(BuildContext context) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (context) => const SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Add DevtoolsGraphqlLink just before the terminating link of '
                'your client (Ferry, graphql, or any gql client):',
              ),
              SizedBox(height: 12),
              DevtoolsPrettyBlock(
                value:
                    'Link.from([\n'
                    '  DevtoolsGraphqlLink(enabled: kDebugMode),\n'
                    "  HttpLink('https://your-api/graphql'),\n"
                    ']);',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color _typeColor(String type) => switch (type) {
  'Query' => Colors.lightBlue,
  'Mutation' => Colors.orange,
  _ => Colors.purpleAccent,
};

String _statusLabel(DevtoolsGraphqlEntry entry) {
  if (entry.isCancelled) return 'Cancelled';
  final events = entry.operationType == 'Subscription'
      ? '${entry.responseCount} events'
      : null;
  if (entry.inFlight) return events == null ? 'Pending…' : 'Live · $events';
  return [
    ?entry.statusCode?.toString(),
    ?events,
    if (entry.duration case final duration?) '${duration.inMilliseconds} ms',
  ].join(' · ');
}

class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.type});
  final String type;

  @override
  Widget build(BuildContext context) {
    final color = _typeColor(type);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        type,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.entry,
    required this.selected,
    required this.onTap,
  });

  final DevtoolsGraphqlEntry entry;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, color) = switch (entry) {
      _ when entry.hasError => (Icons.error, theme.colorScheme.error),
      _ when entry.isCancelled => (Icons.block, theme.hintColor),
      _ when entry.inFlight => (Icons.sync, theme.colorScheme.primary),
      _ => (Icons.check_circle, Colors.green),
    };

    return ListTile(
      dense: true,
      selected: selected,
      selectedTileColor: theme.colorScheme.primary.withValues(alpha: 0.07),
      onTap: onTap,
      leading: Icon(icon, color: color, size: 20),
      title: Text(
        entry.operationName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        [
          _statusLabel(entry),
          if (entry.hasError) entry.errorCode ?? entry.errorMessage,
        ].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall,
      ),
      trailing: _TypeBadge(type: entry.operationType),
    );
  }
}

class _EntryDetails extends StatelessWidget {
  const _EntryDetails({super.key, required this.entry});
  final DevtoolsGraphqlEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DefaultTabController(
      length: 3,
      initialIndex: 2,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 0),
            child: Row(
              spacing: 8,
              children: [
                _TypeBadge(type: entry.operationType),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.operationName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(
                        _statusLabel(entry),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                _CopyButton(
                  tooltip: 'Copy request as JSON',
                  text: entry.requestJson,
                  icon: Icons.data_object,
                ),
              ],
            ),
          ),
          const TabBar(
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Request'),
              Tab(text: 'Response'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [_overview(theme), _request(), _response(theme)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _overview(ThemeData theme) {
    final rows = {
      'Type': entry.operationType,
      'Status': _statusLabel(entry),
      'HTTP status': entry.statusCode?.toString(),
      'Error code': entry.errorCode,
      'Responses': '${entry.responseCount}',
      'Started': _time(entry.startedAt),
      'Finished': switch (entry.completedAt) {
        final time? => _time(time),
        null => null,
      },
    };
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        for (final MapEntry(:key, :value) in rows.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 92,
                  child: Text(
                    key,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.hintColor,
                    ),
                  ),
                ),
                Expanded(child: SelectableText(value ?? '—')),
              ],
            ),
          ),
      ],
    );
  }

  Widget _request() => _sections([
    _section('Document', entry.query, child: _GraphqlDocument(entry.query)),
    _section('Variables', devtoolsPrettyText(entry.variables)),
    if (entry.requestHeaders.isNotEmpty)
      _section('Headers', devtoolsPrettyText(entry.requestHeaders)),
  ]);

  Widget _response(ThemeData theme) => _sections([
    if (entry.hasError) _section('Error', entry.errorMessage),
    if (entry.responseBody != null)
      _section('Body', entry.responseBody)
    else if (!entry.hasError)
      Center(child: Text(entry.inFlight ? 'Waiting…' : 'No response body')),
    if (entry.responseHeaders.isNotEmpty)
      _section('Headers', devtoolsPrettyText(entry.responseHeaders)),
  ]);

  Widget _sections(List<Widget> children) => ListView.separated(
    padding: const EdgeInsets.all(12),
    itemCount: children.length,
    separatorBuilder: (_, _) => const SizedBox(height: 10),
    itemBuilder: (_, index) => children[index],
  );

  Widget _section(String title, String? text, {Widget? child}) =>
      DevtoolsSection(
        title: title,
        trailing: _CopyButton(
          tooltip: 'Copy ${title.toLowerCase()}',
          text: text ?? '',
        ),
        child: child ?? DevtoolsPrettyBlock(value: text),
      );

  static String _time(DateTime time) =>
      time.toIso8601String().split('T').last.split('.').first;
}

class _CopyButton extends StatelessWidget {
  const _CopyButton({
    required this.tooltip,
    required this.text,
    this.icon = Icons.copy,
  });

  final String tooltip;
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    icon: Icon(icon, size: 18),
    onPressed: () async {
      await Clipboard.setData(ClipboardData(text: text));
      if (!context.mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Copied'), duration: Duration(seconds: 2)),
      );
    },
  );
}

/// GraphQL document with lightweight syntax highlighting.
class _GraphqlDocument extends StatelessWidget {
  const _GraphqlDocument(this.source);
  final String? source;

  static final _token = RegExp(
    r'(?<comment>#[^\n]*)'
    r'|(?<string>"(?:\\.|[^"\\])*")'
    r'|(?<keyword>\b(?:query|mutation|subscription|fragment|on)\b)'
    r'|(?<variable>\$\w+)'
    r'|(?<directive>@\w+)'
    r'|(?<type>\b[A-Z]\w*)',
  );

  @override
  Widget build(BuildContext context) {
    final text = source ?? '';
    final spans = <TextSpan>[];
    var index = 0;
    for (final match in _token.allMatches(text)) {
      spans.add(TextSpan(text: text.substring(index, match.start)));
      final color = switch (match) {
        _ when match.namedGroup('comment') != null => Colors.grey,
        _ when match.namedGroup('string') != null => const Color(0xFF98C379),
        _ when match.namedGroup('keyword') != null => const Color(0xFFC678DD),
        _ when match.namedGroup('variable') != null => const Color(0xFFD19A66),
        _ when match.namedGroup('directive') != null => const Color(0xFFE06C75),
        _ => const Color(0xFF61AFEF),
      };
      spans.add(
        TextSpan(
          text: match[0],
          style: TextStyle(color: color),
        ),
      );
      index = match.end;
    }
    spans.add(TextSpan(text: text.substring(index)));

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SelectableText.rich(
        TextSpan(children: spans),
        style: const TextStyle(
          fontFamily: 'monospace',
          fontFamilyFallback: ['Courier', 'Menlo', 'Monaco'],
          fontSize: 13,
          height: 1.4,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message, this.onHowTo});
  final String message;
  final VoidCallback? onHowTo;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message),
        if (onHowTo != null)
          TextButton(onPressed: onHowTo, child: const Text('How to connect')),
      ],
    ),
  );
}
