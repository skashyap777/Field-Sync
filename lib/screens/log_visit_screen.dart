import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/visit.dart';
import '../services/sync_service.dart';
import '../theme/app_theme.dart';
import '../widgets/primary_button.dart';
import '../widgets/visit_card.dart';
import '../widgets/visit_date_picker.dart';

class LogVisitScreen extends StatefulWidget {
  const LogVisitScreen({super.key});

  @override
  State<LogVisitScreen> createState() => _LogVisitScreenState();
}

class _LogVisitScreenState extends State<LogVisitScreen> {
  final _form = GlobalKey<FormState>();
  final _shopName = TextEditingController();
  final _note = TextEditingController();
  VisitOutcome _outcome = VisitOutcome.visited;
  DateTime _visitAt = DateTime.now();
  bool _saving = false;
  String? _error;

  Future<void> _pickDate() async {
    final date = await pickVisitDate(context, _visitAt);
    if (!mounted || date == null) return;
    setState(() {
      _visitAt = _visitAt.copyWith(
        year: date.year,
        month: date.month,
        day: date.day,
      );
    });
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_visitAt),
    );
    if (!mounted || time == null) return;
    setState(() {
      _visitAt = _visitAt.copyWith(
        hour: time.hour,
        minute: time.minute,
        second: 0,
        millisecond: 0,
        microsecond: 0,
      );
    });
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final service = context.read<SyncService>();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await service.saveVisit(
        shopName: _shopName.text,
        outcome: _outcome,
        note: _note.text,
        createdAt: _visitAt,
      );
      if (mounted) Navigator.of(context).pop(_visitAt);
    } catch (error) {
      if (!mounted) return;
      debugPrint('Field Sync save error: $error');
      setState(() {
        _saving = false;
        _error = 'Couldn’t save this visit. Try again.';
      });
    }
  }

  @override
  void dispose() {
    _shopName.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = MaterialLocalizations.of(
      context,
    ).formatCompactDate(_visitAt);
    final timeLabel = TimeOfDay.fromDateTime(_visitAt).format(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: PopScope(
        canPop: !_saving,
        child: Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: 'Back',
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(context).pop(),
                        style: IconButton.styleFrom(
                          backgroundColor: inputFill,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.arrow_back_rounded, size: 20),
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        child: Form(
                          key: _form,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  'Log a visit',
                                  style: appText(
                                    32,
                                    weight: FontWeight.w700,
                                    spacing: -1,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              const _FieldLabel('Shop name'),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _shopName,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  hintText: 'Enter shop name',
                                  prefixIcon: Icon(
                                    Icons.storefront_outlined,
                                    size: 20,
                                    color: muted,
                                  ),
                                ),
                                style: appText(15),
                                autovalidateMode:
                                    AutovalidateMode.onUserInteraction,
                                validator: (value) =>
                                    (value ?? '').trim().isEmpty
                                    ? 'Enter a shop name'
                                    : null,
                              ),
                              const SizedBox(height: 24),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _VisitTimeField(
                                      label: 'Date',
                                      value: dateLabel,
                                      icon: Icons.calendar_today_outlined,
                                      onPressed: _saving ? null : _pickDate,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _VisitTimeField(
                                      label: 'Time',
                                      value: timeLabel,
                                      icon: Icons.schedule_rounded,
                                      onPressed: _saving ? null : _pickTime,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              const _FieldLabel('Outcome'),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final outcome in VisitOutcome.values)
                                    _OutcomeChip(
                                      outcome: outcome,
                                      selected: outcome == _outcome,
                                      onTap: () =>
                                          setState(() => _outcome = outcome),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              const _FieldLabel('Note', optional: true),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _note,
                                keyboardType: TextInputType.multiline,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                minLines: 4,
                                maxLines: 6,
                                style: appText(15),
                                decoration: const InputDecoration(
                                  hintText: 'Add details from the visit',
                                ),
                              ),
                              if (_error case final message?) ...[
                                const SizedBox(height: 16),
                                Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    message,
                                    style: appText(
                                      14,
                                      color: const Color(0xFF991B1B),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      child: PrimaryButton(
                        label: _saving ? 'Saving…' : 'Save visit',
                        onPressed: _saving ? null : _save,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {this.optional = false});

  final String text;
  final bool optional;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: text,
      style: appText(14, weight: FontWeight.w500, spacing: 0.15),
      children: [
        if (optional)
          TextSpan(
            text: '  (optional)',
            style: appText(13, color: muted),
          ),
      ],
    ),
  );
}

class _VisitTimeField extends StatelessWidget {
  const _VisitTimeField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _FieldLabel(label),
      const SizedBox(height: 8),
      Tooltip(
        message: 'Select visit ${label.toLowerCase()}',
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: ink,
            backgroundColor: inputFill,
            disabledBackgroundColor: inputFill,
            minimumSize: const Size(0, 50),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 17, color: muted),
              const SizedBox(width: 8),
              Flexible(
                child: Text(value, style: appText(14, weight: FontWeight.w500)),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _OutcomeChip extends StatelessWidget {
  const _OutcomeChip({
    required this.outcome,
    required this.selected,
    required this.onTap,
  });

  final VisitOutcome outcome;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(8);
    final duration = motion(context, 160);
    final color = selected ? primary : ink;
    return Semantics(
      button: true,
      selected: selected,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEEEDFF) : Colors.white,
          border: Border.all(
            color: selected ? const Color(0xFFB9B5F7) : surfaceBorder,
          ),
          borderRadius: radius,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    outcomeIcon(outcome),
                    size: 16,
                    color: selected ? color : muted,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: AnimatedDefaultTextStyle(
                      duration: duration,
                      style: appText(
                        13,
                        weight: FontWeight.w500,
                        color: color,
                        spacing: 0.1,
                      ),
                      child: Text(outcome.label),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
