import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/dates.dart';
import '../data/my_entry.dart';
import '../data/time_format.dart';
import '../theme.dart';

/// Full-screen form to add or edit the user's own calendar entry.
class EntryFormScreen extends StatefulWidget {
  final DateTime date; // pre-filled date (the day tapped)
  final MyEntry? existing; // null = adding a new entry
  const EntryFormScreen({super.key, required this.date, this.existing});

  @override
  State<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends State<EntryFormScreen> {
  static const types = ['Exam', 'Admit card', 'Result', 'Other'];

  late final _name = TextEditingController(text: widget.existing?.name);
  late final _centre = TextEditingController(text: widget.existing?.centre);
  late final _notes = TextEditingController(text: widget.existing?.notes);
  late DateTime _date = widget.existing?.date ?? widget.date;
  late String? _type = widget.existing?.type; // starts unselected
  late TimeOfDay? _time = widget.existing?.hasTime == true
      ? TimeOfDay(
          hour: widget.existing!.hour!,
          minute: widget.existing!.minute!,
        )
      : null;

  @override
  void dispose() {
    _name.dispose();
    _centre.dispose();
    _notes.dispose();
    super.dispose();
  }

  String? _text(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  void _save() {
    AppStateScope.of(context).saveEntry(
      MyEntry(
        id:
            widget.existing?.id ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        date: _date,
        name: _name.text.trim(),
        type: _type,
        hour: _time?.hour,
        minute: _time?.minute,
        centre: _text(_centre),
        notes: _text(_notes),
      ),
    );
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this entry?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.deadline),
            ),
          ),
        ],
      ),
    );
    if (yes == true && mounted) {
      AppStateScope.of(context).deleteEntry(widget.existing!.id);
      Navigator.of(context).pop();
    }
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 10, minute: 0),
      // Always 12-hour (AM/PM), as agreed.
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: false),
        child: child!,
      ),
    );
    if (t != null) setState(() => _time = t);
  }

  InputDecoration _box(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textSecondary),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.primary),
    ),
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    ),
  );

  /// Tappable white row used for Date and Time.
  Widget _pickerRow(
    IconData icon,
    String value,
    VoidCallback onTap, {
    Widget? trailing,
  }) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: AppColors.border),
      borderRadius: BorderRadius.circular(12),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.only(left: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.textSecondary),
            const SizedBox(width: 10),
            Expanded(child: Text(value, style: const TextStyle(fontSize: 15))),
            if (trailing != null) trailing,
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    icon: const Icon(Icons.arrow_back_ios_new),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    editing ? 'Edit exam' : 'Add exam',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                children: [
                  _label('Exam name *'),
                  TextField(
                    controller: _name,
                    autofocus: !editing,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => setState(() {}), // updates Save button
                    decoration: _box('e.g. SSC CGL Tier 1'),
                  ),
                  _label('Date'),
                  _pickerRow(
                    Icons.calendar_today_outlined,
                    formatDate(_date),
                    _pickDate,
                  ),
                  _label('Type'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in types)
                        ChoiceChip(
                          label: Text(t),
                          selected: _type == t,
                          showCheckmark: false,
                          selectedColor: AppColors.text,
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: _type == t
                                ? AppColors.text
                                : AppColors.border,
                          ),
                          labelStyle: TextStyle(
                            color: _type == t ? Colors.white : AppColors.text,
                          ),
                          // Tap again to unselect (type is optional).
                          onSelected: (on) =>
                              setState(() => _type = on ? t : null),
                        ),
                    ],
                  ),
                  _label('Time'),
                  _pickerRow(
                    Icons.schedule,
                    _time == null
                        ? 'Not set'
                        : formatTime(_time!.hour, _time!.minute),
                    _pickTime,
                    trailing: _time == null
                        ? null
                        : IconButton(
                            tooltip: 'Clear time',
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () => setState(() => _time = null),
                          ),
                  ),
                  _label('Centre / location'),
                  TextField(
                    controller: _centre,
                    textCapitalization: TextCapitalization.words,
                    decoration: _box('e.g. Delhi, ABC School'),
                  ),
                  _label('Notes'),
                  TextField(
                    controller: _notes,
                    minLines: 3,
                    maxLines: 6,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: _box('Roll number, documents to carry, etc.'),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Saved only on this phone. Uninstalling the app deletes it.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Row(
                children: [
                  if (editing) ...[
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.deadline,
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _delete,
                          child: const Text(
                            'Delete',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 52,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        // Disabled until an exam name is typed.
                        onPressed: _name.text.trim().isEmpty ? null : _save,
                        child: const Text(
                          'Save',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
