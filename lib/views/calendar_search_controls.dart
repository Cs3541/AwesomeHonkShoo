// Renders journal search and rating controls owned by the calendar presenter.
import 'package:flutter/material.dart';

import '../presenters/calendar_presenter.dart';

// This view uses the screen-owned presenter and never disposes it.
class CalendarSearchControls extends StatefulWidget {
  // Receive the same presenter as the screen so all controls share state.
  const CalendarSearchControls({super.key, required this.presenter});

  final CalendarPresenter presenter;

  @override
  State<CalendarSearchControls> createState() => _CalendarSearchControlsState();
}

class _CalendarSearchControlsState extends State<CalendarSearchControls> {
  late final TextEditingController _journalController;

  @override
  void initState() {
    super.initState();
    _journalController = TextEditingController(
      text: widget.presenter.journalQuery,
    );
  }

  @override
  void dispose() {
    _journalController.dispose();
    super.dispose();
  }

  // Present active criteria and leave query execution in the presenter.
  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Search is applied when the user presses the Search button.
            TextField(
              controller: _journalController,
              onChanged: widget.presenter.updateJournalQuery,
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'Search journal entries',
                hintText: 'Enter a word or phrase',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            // Choose a rating and apply it with the journal query on Search.
            Wrap(
              spacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Keep Any last in the menu and map it to null in the model.
                SizedBox(
                  width: 180,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Star rating',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: widget.presenter.selectedRating ?? -1,
                        isExpanded: true,
                        items: [
                          for (int rating = 0; rating <= 5; rating++)
                            DropdownMenuItem(
                              value: rating,
                              child: Text(
                                '$rating ${rating == 1 ? 'star' : 'stars'}',
                              ),
                            ),
                          const DropdownMenuItem(value: -1, child: Text('Any')),
                        ],
                        onChanged: (value) => widget.presenter
                            .setSelectedRating(value == -1 ? null : value),
                      ),
                    ),
                  ),
                ),
                // Search both entered text and selected rating for this month.
                FilledButton.icon(
                  onPressed:
                      !widget.presenter.loading && widget.presenter.canSearch
                      ? widget.presenter.search
                      : null,
                  icon: const Icon(Icons.search),
                  label: const Text('Search'),
                ),
              ],
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              visualDensity: VisualDensity.compact,
              title: const Text('Naps only'),
              value: widget.presenter.napsOnly,
              onChanged: (value) =>
                  widget.presenter.setNapsOnly(value ?? false),
            ),
            const SizedBox(height: 8),
            const Text('Search matches journal text and the selected rating.'),
          ],
        ),
      ),
    );
  }
}
