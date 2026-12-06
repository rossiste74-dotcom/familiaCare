import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';
import '../../../../core/ui/ui.dart';
import '../../../../data/app_store.dart';
import '../../../../data/models/attivita_sportiva.dart';
import '../../../../data/models/persona.dart';
import '../../../../data/services/ai_service.dart';

class FitnessAiTab extends StatefulWidget {
  final Persona persona;

  const FitnessAiTab({super.key, required this.persona});

  @override
  State<FitnessAiTab> createState() => _FitnessAiTabState();
}

class _FitnessAiTabState extends State<FitnessAiTab> {
  final AiService _aiService = AiService();
  bool _loadingAi = false;

  Future<void> _editPreferences(AppStore store) async {
    final res = await showAppBottomSheet<(String, String)>(
      context: context,
      title: 'Preferenze allenamento',
      subtitle: 'Usate da Gemini per proporre schede su misura.',
      builder: (ctx) => _PreferencesForm(
        initialType: widget.persona.preferenzaAllenamento ?? '',
        initialDuration: widget.persona.durataAllenamento ?? '',
      ),
    );

    if (res != null) {
      await store.updatePersona(
        widget.persona.copyWith(
          preferenzaAllenamento: res.$1,
          durataAllenamento: res.$2,
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Preferenze salvate')),
        );
      }
    }
  }

  Future<void> _addSport(AppStore store) async {
    final activity = await showAppBottomSheet<AttivitaSportiva>(
      context: context,
      title: 'Aggiungi sport',
      builder: (ctx) => const _SportForm(),
    );

    if (activity != null) {
      final list = [...widget.persona.attivitaSportive, activity];
      await store.updatePersona(widget.persona.copyWith(attivitaSportive: list));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sport aggiunto')),
        );
      }
    }
  }

  Future<void> _removeSport(AppStore store, int index) async {
    final sportName = widget.persona.attivitaSportive[index].sport;
    final ok = await showConfirmSheet(
      context: context,
      title: 'Rimuovere $sportName?',
      message: 'L\'attività verrà rimossa dal profilo fitness.',
      confirmLabel: 'Rimuovi',
      destructive: true,
    );
    if (ok) {
      final list = [...widget.persona.attivitaSportive]..removeAt(index);
      await store.updatePersona(widget.persona.copyWith(attivitaSportive: list));
    }
  }

  Future<void> _runAi(AppStore store) async {
    setState(() => _loadingAi = true);
    try {
      final result = await _aiService.analizzaSalute(
        widget.persona,
        widget.persona.misurazioniOrdinate,
        referti: store.refertiDi(widget.persona.id),
      );
      await store.updatePersona(widget.persona.copyWith(ultimaAnalisiAi: result));
    } finally {
      if (mounted) setState(() => _loadingAi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final c = context.appColors;
    final persona = widget.persona;
    final analisi = persona.ultimaAnalisiAi;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        SectionHeader(
          title: 'Preferenze allenamento',
          trailing: TextButton.icon(
            onPressed: () => _editPreferences(store),
            icon: const Icon(Icons.tune, size: 18),
            label: const Text('Modifica'),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: _PrefCol(
                    icon: Icons.fitness_center,
                    label: 'Tipologia',
                    value: (persona.preferenzaAllenamento?.isNotEmpty ?? false)
                        ? persona.preferenzaAllenamento!
                        : 'Non impostata',
                  ),
                ),
                Container(width: 1, height: 36, color: c.border),
                const SizedBox(width: 14),
                Expanded(
                  child: _PrefCol(
                    icon: Icons.timer_outlined,
                    label: 'Durata sessione',
                    value: (persona.durataAllenamento?.isNotEmpty ?? false)
                        ? persona.durataAllenamento!
                        : 'Non impostata',
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),
        SectionHeader(
          title: 'Sport praticati',
          badge: '${persona.attivitaSportive.length}',
          trailing: FilledButton.icon(
            onPressed: () => _addSport(store),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Sport'),
          ),
        ),
        const SizedBox(height: 10),
        if (persona.attivitaSportive.isEmpty)
          EmptyState(
            compact: true,
            icon: Icons.directions_run,
            title: 'Nessuno sport registrato',
            subtitle: 'Indica attività, volume settimanale e obiettivi.',
            actionLabel: 'Aggiungi sport',
            onAction: () => _addSport(store),
          )
        else
          ...persona.attivitaSportive.asMap().entries.map((entry) {
            final idx = entry.key;
            final a = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: c.primarySoft,
                    child: Icon(Icons.directions_run, color: c.primary),
                  ),
                  title: Text(a.sport, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (a.kmOreSettimanali.isNotEmpty) Text('Volume: ${a.kmOreSettimanali}'),
                      if (a.obiettivi.isNotEmpty) Text('Obiettivo: ${a.obiettivi}'),
                    ],
                  ),
                  trailing: IconButton(
                    icon: Icon(Icons.delete_outline, color: c.critical),
                    onPressed: () => _removeSport(store, idx),
                  ),
                ),
              ),
            );
          }),

        const SizedBox(height: 20),
        SectionHeader(
          title: 'Analisi AI Gemini',
          trailing: analisi != null && !_loadingAi
              ? TextButton.icon(
                  onPressed: () => _runAi(store),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Rigenera'),
                )
              : null,
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _loadingAi
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 14),
                        Text(
                          'Gemini sta analizzando forma fisica, dieta e allenamento...',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: c.textSecondary, fontSize: 13),
                        ),
                      ],
                    ),
                  )
                : analisi == null
                    ? Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle),
                            child: Icon(Icons.auto_awesome, size: 28, color: c.primary),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Analisi stato fisico e piano allenamento',
                            style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Genera un report diviso tra stato fisico/dieta e scheda di allenamento su misura.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: c.textSecondary),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: () => _runAi(store),
                            icon: const Icon(Icons.auto_awesome),
                            label: const Text('Genera analisi AI'),
                          ),
                        ],
                      )
                    : MarkdownBody(
                        data: analisi,
                        selectable: true,
                        styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                          h3: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: c.primary,
                          ),
                          p: TextStyle(fontSize: 14, color: c.textPrimary, height: 1.45),
                          listBullet: TextStyle(color: c.primary),
                        ),
                      ),
          ),
        ),
      ],
    );
  }
}

class _PrefCol extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _PrefCol({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Row(
      children: [
        Icon(icon, size: 18, color: c.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 11, color: c.textSecondary)),
              Text(
                value,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.textPrimary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PreferencesForm extends StatefulWidget {
  final String initialType;
  final String initialDuration;
  const _PreferencesForm({required this.initialType, required this.initialDuration});

  @override
  State<_PreferencesForm> createState() => _PreferencesFormState();
}

class _PreferencesFormState extends State<_PreferencesForm> {
  late final TextEditingController _typeCtrl = TextEditingController(text: widget.initialType);
  late final TextEditingController _durationCtrl = TextEditingController(text: widget.initialDuration);

  static const _typePresets = ['Palestra con pesi', 'Corpo libero', 'Misto', 'Cardio / Outdoor'];
  static const _durationPresets = ['30 min', '45 min', '60 min', '90 min'];

  @override
  void dispose() {
    _typeCtrl.dispose();
    _durationCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: _typePresets.map((preset) {
            final selected = _typeCtrl.text.trim() == preset;
            return ChoiceChip(
              label: Text(preset),
              selected: selected,
              onSelected: (_) => setState(() => _typeCtrl.text = preset),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _typeCtrl,
          decoration: const InputDecoration(
            labelText: 'Tipologia allenamento',
            prefixIcon: Icon(Icons.fitness_center),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: _durationPresets.map((preset) {
            final selected = _durationCtrl.text.trim() == preset;
            return ChoiceChip(
              label: Text(preset),
              selected: selected,
              onSelected: (_) => setState(() => _durationCtrl.text = preset),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _durationCtrl,
          decoration: const InputDecoration(
            labelText: 'Durata singola sessione',
            prefixIcon: Icon(Icons.timer_outlined),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 20),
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
                onPressed: () => Navigator.pop(
                  context,
                  (_typeCtrl.text.trim(), _durationCtrl.text.trim()),
                ),
                child: const Text('Salva'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SportForm extends StatefulWidget {
  const _SportForm();

  @override
  State<_SportForm> createState() => _SportFormState();
}

class _SportFormState extends State<_SportForm> {
  final _sportCtrl = TextEditingController();
  final _volumeCtrl = TextEditingController();
  final _goalCtrl = TextEditingController();

  @override
  void dispose() {
    _sportCtrl.dispose();
    _volumeCtrl.dispose();
    _goalCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _sportCtrl,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Sport praticato',
            hintText: 'es. Corsa, Nuoto, Ciclismo',
            prefixIcon: Icon(Icons.directions_run),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _volumeCtrl,
          decoration: const InputDecoration(
            labelText: 'Km o ore settimanali',
            hintText: 'es. 25 km/settimana, 3 ore',
            prefixIcon: Icon(Icons.schedule),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _goalCtrl,
          decoration: const InputDecoration(
            labelText: 'Obiettivo',
            hintText: 'es. 10km sotto i 50 min, resistenza',
            prefixIcon: Icon(Icons.flag_outlined),
          ),
        ),
        const SizedBox(height: 20),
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
                  if (_sportCtrl.text.trim().isEmpty) return;
                  Navigator.pop(
                    context,
                    AttivitaSportiva(
                      sport: _sportCtrl.text.trim(),
                      kmOreSettimanali: _volumeCtrl.text.trim(),
                      obiettivi: _goalCtrl.text.trim(),
                    ),
                  );
                },
                child: const Text('Aggiungi'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
