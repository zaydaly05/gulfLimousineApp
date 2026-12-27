import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/mvvm/view_model_builder.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../data/models/trip_note.dart';
import '../view_models/trip_notes_view_model.dart';

/// Private notes for a trip (flight number, guests, meeting point), saved
/// on this phone.
class TripNotesScreen extends StatelessWidget {
  const TripNotesScreen({
    super.key,
    this.create = TripNotesViewModel.forCurrentUser,
  });

  final TripNotesViewModel Function() create;

  @override
  Widget build(BuildContext context) => ViewModelBuilder<TripNotesViewModel>(
    create: create,
    builder: (context, vm) => Scaffold(
      appBar: AppBar(title: Text(context.t('tripNotes'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: vm.notes == null ? null : () => _openForm(context, vm),
        backgroundColor: AppTheme.accent,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add),
        label: Text(context.t('addNote')),
      ),
      body: _body(context, vm),
    ),
  );

  Widget _body(BuildContext context, TripNotesViewModel vm) {
    if (vm.error != null) return ErrorView(error: vm.error);
    final notes = vm.notes;
    if (notes == null) return const Center(child: CircularProgressIndicator());
    if (notes.isEmpty) {
      return EmptyState(
        icon: Icons.sticky_note_2_outlined,
        message: context.t('noNotes'),
      );
    }
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        // Clear of the add button.
        88 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      itemCount: notes.length,
      itemBuilder: (context, index) {
        final note = notes[index];
        return Card(
          key: ValueKey(note.id),
          margin: const EdgeInsets.only(bottom: 12),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 8),
            title: Text(
              note.title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (note.body.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(note.body, maxLines: 4, overflow: TextOverflow.ellipsis),
                ],
                const SizedBox(height: 6),
                Text(
                  DateFormat('dd MMM yyyy, HH:mm').format(note.updatedAt),
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
              ],
            ),
            trailing: IconButton(
              tooltip: context.t('delete'),
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => _delete(context, vm, note),
            ),
            onTap: () => _openForm(context, vm, note),
          ),
        );
      },
    );
  }

  Future<void> _openForm(
    BuildContext context,
    TripNotesViewModel vm, [
    TripNote? note,
  ]) => showDialog<void>(
    context: context,
    builder: (_) => _NoteForm(vm: vm, note: note),
  );

  Future<void> _delete(
    BuildContext context,
    TripNotesViewModel vm,
    TripNote note,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.t('deleteNote')),
        content: Text(context.t('cannotBeUndone')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(context.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await vm.delete(note);
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showError(e);
    }
  }
}

/// Adds a note, or edits [note].
class _NoteForm extends StatefulWidget {
  const _NoteForm({required this.vm, this.note});

  final TripNotesViewModel vm;
  final TripNote? note;

  @override
  State<_NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends State<_NoteForm> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.note?.title);
  late final _body = TextEditingController(text: widget.note?.body);

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      await widget.vm.save(
        existing: widget.note,
        title: _title.text,
        body: _body.text,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.t(widget.note == null ? 'addNote' : 'editNote')),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Room for the first field's floating label.
              const SizedBox(height: 8),
              TextFormField(
                controller: _title,
                autofocus: true,
                maxLength: 60,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: context.t('noteTitle'),
                  border: const OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? tr('required') : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _body,
                minLines: 3,
                maxLines: 6,
                maxLength: 500,
                decoration: InputDecoration(
                  labelText: context.t('noteDetails'),
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.t('cancel')),
        ),
        ListenableBuilder(
          listenable: widget.vm,
          builder: (context, _) => ElevatedButton(
            onPressed: widget.vm.isBusy ? null : _save,
            child: Text(context.t('save')),
          ),
        ),
      ],
    );
  }
}
