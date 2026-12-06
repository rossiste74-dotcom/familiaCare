import 'package:flutter/material.dart';
import '../../../core/ui/ui.dart';
import '../../../data/models/therapy_rule.dart';
import '../../../data/services/rules_service.dart';

class RulesView extends StatefulWidget {
  const RulesView({super.key});

  @override
  State<RulesView> createState() => _RulesViewState();
}

class _RulesViewState extends State<RulesView> {
  final RulesService _rulesService = RulesService();
  List<TherapyRule> _rules = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadRules();
  }

  Future<void> _loadRules() async {
    setState(() => _loading = true);
    final rules = await _rulesService.getRules();
    if (mounted) {
      setState(() {
        _rules = rules;
        _loading = false;
      });
    }
  }

  Future<void> _openRuleSheet([TherapyRule? existing]) async {
    final saved = await showAppBottomSheet<TherapyRule>(
      context: context,
      title: existing == null ? 'Nuova regola terapia' : 'Modifica regola',
      builder: (ctx) => _RuleForm(existing: existing),
    );
    if (saved != null) {
      await _rulesService.saveRule(saved);
      await _loadRules();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Regola salvata')),
        );
      }
    }
  }

  Future<void> _deleteRule(TherapyRule rule) async {
    final ok = await showConfirmSheet(
      context: context,
      title: 'Eliminare regola?',
      message: 'Vuoi eliminare "${rule.name}"?',
      confirmLabel: 'Elimina',
      destructive: true,
    );
    if (ok) {
      await _rulesService.deleteRule(rule.id);
      await _loadRules();
    }
  }

  Future<void> _resetDefaults() async {
    final ok = await showConfirmSheet(
      context: context,
      title: 'Ripristinare regole default?',
      message: 'Le regole personalizzate verranno sostituite da quelle predefinite.',
      confirmLabel: 'Ripristina',
    );
    if (ok) {
      await _rulesService.resetToDefaults();
      await _loadRules();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Regole predefinite ripristinate')),
        );
      }
    }
  }

  (IconData, Color) _styleFor(AppColors c, RuleType type) => switch (type) {
        RuleType.dosage => (Icons.medication_liquid, c.info),
        RuleType.frequency => (Icons.access_time, c.accent),
        RuleType.duration => (Icons.calendar_today, c.ok),
        RuleType.timing => (Icons.schedule, c.primary),
        RuleType.interaction => (Icons.warning_amber_rounded, c.critical),
        RuleType.maxDose => (Icons.shield_outlined, c.warning),
        RuleType.conditional => (Icons.thermostat, AppColors.chartSeries[1]),
      };

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _loadRules,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          SectionHeader(
            title: 'Regole parsing terapie',
            badge: '${_rules.where((r) => r.enabled).length}/${_rules.length}',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.restart_alt),
                  tooltip: 'Ripristina default',
                  onPressed: _resetDefaults,
                ),
                IconButton(
                  icon: Icon(Icons.add_circle, color: c.primary),
                  tooltip: 'Nuova regola',
                  onPressed: () => _openRuleSheet(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (_rules.isEmpty)
            EmptyState(
              icon: Icons.rule_outlined,
              title: 'Nessuna regola configurata',
              actionLabel: 'Nuova regola',
              onAction: () => _openRuleSheet(),
            )
          else
            ..._rules.map((rule) {
              final (icon, color) = _styleFor(c, rule.type);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      leading: CircleAvatar(
                        backgroundColor: color.withValues(alpha: 0.14),
                        child: Icon(icon, color: color, size: 20),
                      ),
                      title: Text(
                        rule.name,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                          decoration: rule.enabled ? null : TextDecoration.lineThrough,
                        ),
                      ),
                      subtitle: Text(
                        rule.type.name,
                        style: TextStyle(fontSize: 12, color: c.textSecondary),
                      ),
                      trailing: Switch(
                        value: rule.enabled,
                        onChanged: (v) async {
                          await _rulesService.toggleRule(rule.id, v);
                          await _loadRules();
                        },
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Divider(),
                              const SizedBox(height: 8),
                              _DetailRow(label: 'Pattern', value: rule.pattern, icon: Icons.code),
                              const SizedBox(height: 6),
                              _DetailRow(label: 'Azione', value: rule.action.name, icon: Icons.play_arrow_outlined),
                              if (rule.customMessage != null) ...[
                                const SizedBox(height: 6),
                                _DetailRow(label: 'Messaggio', value: rule.customMessage!, icon: Icons.message_outlined),
                              ],
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    onPressed: () => _openRuleSheet(rule),
                                    icon: const Icon(Icons.edit_outlined, size: 17),
                                    label: const Text('Modifica'),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton.icon(
                                    onPressed: () => _deleteRule(rule),
                                    icon: Icon(Icons.delete_outline, size: 17, color: c.critical),
                                    label: Text('Elimina', style: TextStyle(color: c.critical)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _DetailRow({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: c.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textSecondary)),
              Text(value, style: TextStyle(fontSize: 13, color: c.textPrimary)),
            ],
          ),
        ),
      ],
    );
  }
}

class _RuleForm extends StatefulWidget {
  final TherapyRule? existing;
  const _RuleForm({this.existing});

  @override
  State<_RuleForm> createState() => _RuleFormState();
}

class _RuleFormState extends State<_RuleForm> {
  late final TextEditingController _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
  late final TextEditingController _patternCtrl = TextEditingController(text: widget.existing?.pattern ?? '');
  late final TextEditingController _msgCtrl = TextEditingController(text: widget.existing?.customMessage ?? '');
  late RuleType _type = widget.existing?.type ?? RuleType.dosage;
  late RuleAction _action = widget.existing?.action ?? RuleAction.track;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _patternCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _nameCtrl,
          decoration: const InputDecoration(labelText: 'Nome regola', prefixIcon: Icon(Icons.label_outline)),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _patternCtrl,
          decoration: const InputDecoration(
            labelText: 'Pattern (regex)',
            hintText: r'es. (\d+)\s*mg',
            prefixIcon: Icon(Icons.code),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<RuleType>(
                initialValue: _type,
                decoration: const InputDecoration(labelText: 'Tipo'),
                items: RuleType.values.map((t) => DropdownMenuItem(value: t, child: Text(t.name))).toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _type = v);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<RuleAction>(
                initialValue: _action,
                decoration: const InputDecoration(labelText: 'Azione'),
                items: RuleAction.values.map((a) => DropdownMenuItem(value: a, child: Text(a.name))).toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _action = v);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _msgCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Messaggio personalizzato (opzionale)',
            prefixIcon: Icon(Icons.message_outlined),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Annulla'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: () {
                  if (_nameCtrl.text.trim().isEmpty || _patternCtrl.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Nome e pattern sono obbligatori')),
                    );
                    return;
                  }
                  Navigator.pop(
                    context,
                    TherapyRule(
                      id: widget.existing?.id ?? 'rule_${DateTime.now().millisecondsSinceEpoch}',
                      name: _nameCtrl.text.trim(),
                      pattern: _patternCtrl.text.trim(),
                      type: _type,
                      action: _action,
                      enabled: widget.existing?.enabled ?? true,
                      customMessage: _msgCtrl.text.trim().isEmpty ? null : _msgCtrl.text.trim(),
                    ),
                  );
                },
                child: const Text('Salva'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
