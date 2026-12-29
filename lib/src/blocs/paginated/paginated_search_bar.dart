import 'package:material_ui/material_ui.dart';

/// Search field shared by the paginated views.
///
/// Owns its controller, so clearing or resetting [query] also clears the text
/// the user sees.
class PaginatedSearchBar extends StatefulWidget {
  const PaginatedSearchBar({
    super.key,
    required this.query,
    required this.hintText,
    required this.onChanged,
  });

  /// The query currently applied to the list.
  final String query;
  final String hintText;
  final ValueChanged<String> onChanged;

  @override
  State<PaginatedSearchBar> createState() => _PaginatedSearchBarState();
}

class _PaginatedSearchBarState extends State<PaginatedSearchBar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.query);
  }

  @override
  void didUpdateWidget(PaginatedSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The applied query is trimmed; keep what the user is still typing.
    if (widget.query != oldWidget.query &&
        widget.query != _controller.text.trim()) {
      _controller.text = widget.query;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: SearchBar(
        controller: _controller,
        hintText: widget.hintText,
        leading: const Icon(Icons.search),
        trailing: widget.query.isEmpty
            ? null
            : [
                IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _controller.clear();
                    widget.onChanged('');
                  },
                ),
              ],
        onChanged: widget.onChanged,
        elevation: const WidgetStatePropertyAll(0.5),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
