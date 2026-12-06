import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/ui/ui.dart';
import '../../../core/utils/app_dates.dart';
import '../../../data/app_store.dart';
import '../../../data/models/malattia.dart';
import '../../../data/models/therapy_rule.dart';
import '../../../data/services/ai_service.dart';
import '../../../data/services/therapy_parser.dart';

/// Crea una nuova malattia e restituisce il suo id, oppure `null`.
Future<int?> showAddMalattiaSheet(BuildContext context, {int? initialPersonaId}) {
  final store = context.read<AppStore>();
  if (store.persone.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Aggiungi prima almeno un familiare')),
    );
    return Future.value(null);
  }
  return showAppBottomSheet<int>(
    context: context,
    title: 'Nuova malattia',
    subtitle: 'Registra un episodio clinico per monitorare febbre e terapie.',
    builder: (ctx) => _AddMalattiaForm(initialPersonaId: initialPersonaId),
  );
}

class _AddMalattiaForm extends StatefulWidget {
  final int? initialPersonaId;
  const _AddMalattiaForm({this.initialPersonaId});

  @override
  State<_AddMalattiaForm> createState() => _AddMalattiaFormState();
}

class _AddMalattiaFormState extends State<_AddMalattiaForm> {
  final _formKey = GlobalKey<FormState>();
  final _nomeCtrl = TextEditingController();
  late int _personaId;
  DateTime _dataInizio = DateTime.now();
  DateTime? _dataFine;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final persone = context.read<AppStore>().persone;
    _personaId = widget.initialPersonaId ?? persone.first.id!;
  }

  @override
  void dispose() {
    _nomeCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    try {
      final id = await context.read<AppStore>().addMalattia(
            Malattia(
              nome: _nomeCtrl.text.trim(),
              dataInizio: _dataInizio,
              dataFine: _dataFine,
              personaId: _personaId,
            ),
          );
      if (mounted) Navigator.pop(context, id);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final persone = context.watch<AppStore>().persone;
    final c = context.appColors;

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<int>(
            initialValue: persone.any((p) => p.id == _personaId) ? _personaId : persone.first.id,
            decoration: const InputDecoration(
              labelText: 'Familiare',
              prefixIcon: Icon(Icons.person_outline),
            ),
            items: persone
                .where((p) => p.id != null)
                .map((p) => DropdownMenuItem(value: p.id!, child: Text(p.nome)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _personaId = v);
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _nomeCtrl,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nome malattia o episodio',
              hintText: 'es. Influenza, Otite, Raffreddore',
              prefixIcon: Icon(Icons.healing_outlined),
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Inserisci il nome' : null,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _DatePickTile(
                  label: 'Inizio',
                  value: AppDates.date(_dataInizio),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _dataInizio,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setState(() => _dataInizio = picked);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DatePickTile(
                  label: 'Fine (opz.)',
                  value: _dataFine != null ? AppDates.date(_dataFine!) : 'In corso',
                  trailing: _dataFine != null
                      ? GestureDetector(
                          onTap: () => setState(() => _dataFine = null),
                          child: Icon(Icons.close, size: 16, color: c.textSecondary),
                        )
                      : null,
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _dataFine ?? _dataInizio,
                      firstDate: _dataInizio,
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setState(() => _dataFine = picked);
                  },
                ),
              ),
            ],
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
                  onPressed: _saving ? null : _save,
                  child: const Text('Salva'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Registra una misurazione di temperatura per una malattia.
Future<bool> showAddFebbreSheet(BuildContext context, {required int malattiaId}) async {
  final res = await showAppBottomSheet<bool>(
    context: context,
    title: 'Misura febbre',
    builder: (ctx) => _AddFebbreForm(malattiaId: malattiaId),
  );
  return res ?? false;
}

class _AddFebbreForm extends StatefulWidget {
  final int malattiaId;
  const _AddFebbreForm({required this.malattiaId});

  @override
  State<_AddFebbreForm> createState() => _AddFebbreFormState();
}

class _AddFebbreFormState extends State<_AddFebbreForm> {
  final _formKey = GlobalKey<FormState>();
  final _tempCtrl = TextEditingController();
  DateTime _date = DateTime.now();
  TimeOfDay _time = TimeOfDay.now();
  bool _saving = false;

  static const _presets = ['36.5', '37.5', '38.0', '38.5', '39.0'];

  @override
  void dispose() {
    _tempCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    final val = double.parse(_tempCtrl.text.trim().replaceAll(',', '.'));
    final dt = DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);
    setState(() => _saving = true);
    try {
      await context.read<AppStore>().addMisurazioneFebbre(widget.malattiaId, val, ora: dt);
      if (mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _presets.map((p) {
              return ActionChip(
                label: Text('$p°C'),
                onPressed: () => setState(() => _tempCtrl.text = p),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _tempCtrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Temperatura (°C)',
              prefixIcon: Icon(Icons.thermostat),
              hintText: 'es. 38.2',
            ),
            validator: (v) {
              final d = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
              if (d == null || d < 34.0 || d > 43.0) {
                return 'Inserisci un valore valido (34 - 43 °C)';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _DatePickTile(
                  label: 'Data',
                  value: AppDates.date(_date),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setState(() => _date = picked);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DatePickTile(
                  label: 'Ora',
                  icon: Icons.access_time,
                  value: '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}',
                  onTap: () async {
                    final picked = await showTimePicker(context: context, initialTime: _time);
                    if (picked != null) setState(() => _time = picked);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Annulla'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: const Text('Salva'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Registra una somministrazione medicinale con calcolo automatico dose per età.
Future<bool> showAddSomministrazioneSheet(
  BuildContext context, {
  required Malattia malattia,
}) async {
  final store = context.read<AppStore>();
  if (store.medicinali.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Aggiungi prima almeno un medicinale in Cure')),
    );
    return false;
  }
  if (store.personaById(malattia.personaId) == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Impossibile recuperare i dati della persona')),
    );
    return false;
  }

  final res = await showAppBottomSheet<bool>(
    context: context,
    title: 'Nuova somministrazione',
    builder: (ctx) => _AddSomministrazioneForm(malattia: malattia),
  );
  return res ?? false;
}

class _AddSomministrazioneForm extends StatefulWidget {
  final Malattia malattia;
  const _AddSomministrazioneForm({required this.malattia});

  @override
  State<_AddSomministrazioneForm> createState() => _AddSomministrazioneFormState();
}

class _AddSomministrazioneFormState extends State<_AddSomministrazioneForm> {
  late int _medicinaleId;
  DateTime _date = DateTime.now();
  TimeOfDay _time = TimeOfDay.now();
  final _manualDoseCtrl = TextEditingController();
  final _manualFreqCtrl = TextEditingController(text: '8');
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _medicinaleId = context.read<AppStore>().medicinali.first.id!;
  }

  @override
  void dispose() {
    _manualDoseCtrl.dispose();
    _manualFreqCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final c = context.appColors;
    final persona = store.personaById(widget.malattia.personaId);
    final eta = persona?.etaAnni ?? 0;
    final medicinali = store.medicinali;
    final selectedMed = medicinali.firstWhere(
      (m) => m.id == _medicinaleId,
      orElse: () => medicinali.first,
    );
    final fascia = selectedMed.getDosePerEta(eta);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (persona != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: c.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                PersonAvatar(persona: persona, radius: 16),
                const SizedBox(width: 10),
                Text(
                  '${persona.nome} • ${persona.etaLabel}',
                  style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          initialValue: selectedMed.id,
          decoration: const InputDecoration(
            labelText: 'Medicinale',
            prefixIcon: Icon(Icons.medication_outlined),
          ),
          items: medicinali
              .where((m) => m.id != null)
              .map((m) => DropdownMenuItem(value: m.id!, child: Text(m.nome)))
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => _medicinaleId = v);
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _DatePickTile(
                label: 'Data',
                value: AppDates.date(_date),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setState(() => _date = picked);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DatePickTile(
                label: 'Ora',
                icon: Icons.access_time,
                value: '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}',
                onTap: () async {
                  final picked = await showTimePicker(context: context, initialTime: _time);
                  if (picked != null) setState(() => _time = picked);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (fascia != null)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: c.okBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.ok.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.check_circle, color: c.ok, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Dose automatica (${fascia.etaMin}-${fascia.etaMax} anni)',
                      style: TextStyle(fontWeight: FontWeight.w700, color: c.ok, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${fascia.dose} • ogni ${fascia.frequenzaOre} ore',
                  style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary),
                ),
              ],
            ),
          )
        else ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: selectedMed.fasceDose.isEmpty ? c.warningBg : c.criticalBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              selectedMed.fasceDose.isEmpty
                  ? 'Nessuna fascia configurata per questo medicinale: inserisci la dose manualmente.'
                  : 'Nessuna fascia per età $eta anni: inserisci la dose manualmente.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selectedMed.fasceDose.isEmpty ? c.warning : c.critical,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _manualDoseCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Dose',
                    hintText: 'es. 5 ml',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _manualFreqCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'Ogni (h)'),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Annulla'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _saving
                    ? null
                    : () async {
                        final dose = fascia?.dose ?? _manualDoseCtrl.text.trim();
                        final freq = fascia?.frequenzaOre ?? (int.tryParse(_manualFreqCtrl.text.trim()) ?? 8);
                        if (dose.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Inserisci la dose')),
                          );
                          return;
                        }
                        if (widget.malattia.id == null || selectedMed.id == null) return;
                        final nav = Navigator.of(context);
                        final messenger = ScaffoldMessenger.of(context);
                        setState(() => _saving = true);
                        try {
                          final dt = DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);
                          await store.addSomministrazione(
                            SomministrazioneMedicina(
                              malattiaId: widget.malattia.id!,
                              ora: dt,
                              medicinaleId: selectedMed.id!,
                              dose: dose,
                              frequenzaOre: freq,
                            ),
                          );
                          if (mounted) {
                            nav.pop(true);
                            messenger.showSnackBar(
                              SnackBar(content: Text('Somministrazione registrata: $dose ogni ${freq}h')),
                            );
                          }
                        } finally {
                          if (mounted) setState(() => _saving = false);
                        }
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

/// Annota un sintomo su una malattia.
Future<void> showAddSintomoSheet(BuildContext context, {required Malattia malattia}) async {
  final ctrl = TextEditingController();
  final text = await showAppBottomSheet<String>(
    context: context,
    title: 'Nuovo sintomo',
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: ctrl,
          autofocus: true,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Descrizione sintomi',
            hintText: 'es. Tosse secca serale, mal di gola',
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Annulla'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
                child: const Text('Salva'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  ctrl.dispose();

  if (text != null && text.isNotEmpty && context.mounted) {
    final store = context.read<AppStore>();
    await store.updateMalattia(
      malattia.copyWith(
        descrizioni: [...malattia.descrizioni, NotaDescrizione(testo: text, data: DateTime.now())],
      ),
    );
  }
}

/// Aggiunge una terapia con parsing live e scansione ricetta AI.
Future<void> showAddTerapiaSheet(BuildContext context, {required Malattia malattia}) {
  return showAppBottomSheet<void>(
    context: context,
    title: 'Nuova terapia',
    subtitle: 'Scrivi la prescrizione o scansiona la ricetta con la fotocamera.',
    builder: (ctx) => _AddTerapiaForm(malattia: malattia),
  );
}

class _AddTerapiaForm extends StatefulWidget {
  final Malattia malattia;
  const _AddTerapiaForm({required this.malattia});

  @override
  State<_AddTerapiaForm> createState() => _AddTerapiaFormState();
}

class _AddTerapiaFormState extends State<_AddTerapiaForm> {
  final _ctrl = TextEditingController();
  final _ai = AiService();
  final _picker = ImagePicker();
  TherapyAnalysis? _analysis;
  bool _scanning = false;
  bool _saving = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _analyzeText(String text) async {
    if (text.trim().isEmpty) {
      if (mounted) setState(() => _analysis = null);
      return;
    }
    final med = text.trim().split(RegExp(r'\s+')).first;
    final res = await TherapyParser.parseTherapy(text, medicineName: med);
    if (mounted) setState(() => _analysis = res);
  }

  Future<void> _scanPrescription() async {
    final image = await _picker.pickImage(source: ImageSource.camera, imageQuality: 70);
    if (image == null || !mounted) return;
    setState(() => _scanning = true);
    try {
      final bytes = await image.readAsBytes();
      final result = await _ai.analizzaRicetta(bytes);
      if (!mounted) return;
      _ctrl.text = result;
      await _analyzeText(result);
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _save() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _saving) return;
    setState(() => _saving = true);
    final store = context.read<AppStore>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      await store.updateMalattia(
        widget.malattia.copyWith(
          terapie: [...widget.malattia.terapie, NotaTerapia(testo: text, data: DateTime.now())],
        ),
      );

      if (_analysis != null && _analysis!.schedules.isNotEmpty && widget.malattia.id != null) {
        var medicineName = 'Medicinale';
        final farmaci = _analysis!.parsedInfo.where((p) => p.key.toLowerCase().contains('farmaco'));
        if (farmaci.isNotEmpty) {
          medicineName = farmaci.first.value.toString();
        } else {
          final words = text.split(RegExp(r'\s+'));
          if (words.isNotEmpty) medicineName = words.first;
        }
        try {
          await store.reminderService.createRemindersFromTherapy(
            malattiaId: widget.malattia.id!.toString(),
            terapiaText: text,
            medicineName: medicineName,
          );
          await store.reloadReminders();
          if (mounted) Navigator.pop(context);
          messenger.showSnackBar(
            const SnackBar(content: Text('Terapia salvata e reminder programmati')),
          );
          return;
        } catch (_) {
          if (mounted) Navigator.pop(context);
          messenger.showSnackBar(
            const SnackBar(content: Text('Terapia salvata, errore nella creazione reminder')),
          );
          return;
        }
      }

      if (mounted) Navigator.pop(context);
      messenger.showSnackBar(const SnackBar(content: Text('Terapia salvata')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _ctrl,
          maxLines: 3,
          autofocus: true,
          onChanged: _analyzeText,
          decoration: InputDecoration(
            labelText: 'Descrizione terapia',
            hintText: 'es. Tachipirina 500mg ogni 6 ore per 3 giorni',
            suffixIcon: _scanning
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : IconButton(
                    icon: Icon(Icons.camera_alt_outlined, color: c.primary),
                    tooltip: 'Scansiona ricetta con AI',
                    onPressed: _scanPrescription,
                  ),
          ),
        ),
        if (_analysis != null &&
            (_analysis!.parsedInfo.isNotEmpty ||
                _analysis!.suggestions.isNotEmpty ||
                _analysis!.warnings.isNotEmpty)) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: c.primarySoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.primary.withValues(alpha: 0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Analisi automatica',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: c.primary),
                ),
                if (_analysis!.parsedInfo.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _analysis!.parsedInfo
                        .map((info) => StatusChip(
                              label: '${info.key}: ${info.value}${info.unit ?? ''}',
                              severity: Severity.info,
                              compact: true,
                            ))
                        .toList(),
                  ),
                ],
                if (_analysis!.suggestions.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ..._analysis!.suggestions.map(
                    (s) => Text(s, style: TextStyle(fontSize: 12, color: c.ok)),
                  ),
                ],
                if (_analysis!.warnings.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  ..._analysis!.warnings.map(
                    (w) => Text(w, style: TextStyle(fontSize: 12, color: c.warning, fontWeight: FontWeight.w600)),
                  ),
                ],
              ],
            ),
          ),
        ],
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
                onPressed: _saving ? null : _save,
                child: const Text('Salva'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DatePickTile extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;
  final IconData icon;
  final Widget? trailing;

  const _DatePickTile({
    required this.label,
    required this.value,
    required this.onTap,
    this.icon = Icons.calendar_today_outlined,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.border),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: c.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 10, color: c.textSecondary)),
                  Text(
                    value,
                    style: AppTheme.tabular(
                      TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.textPrimary),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}
