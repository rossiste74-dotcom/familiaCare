import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/ui/ui.dart';
import '../../../core/utils/app_dates.dart';
import '../../../data/app_store.dart';
import '../../../data/models/referto_medico.dart';
import '../../../data/services/ai_service.dart';
import 'sheets/valore_referto_sheet.dart';

/// Schermata per acquisire un referto medico tramite foto + AI oppure manualmente,
/// rivedere e modificare i singoli parametri estratti e salvarli nello storico.
class RefertoScanScreen extends StatefulWidget {
  final int personaId;
  final RefertoMedico? existing;
  final bool startManual;

  const RefertoScanScreen({
    super.key,
    required this.personaId,
    this.existing,
    this.startManual = false,
  });

  @override
  State<RefertoScanScreen> createState() => _RefertoScanScreenState();
}

class _RefertoScanScreenState extends State<RefertoScanScreen> {
  final _picker = ImagePicker();
  final _aiService = AiService();
  final _titoloCtrl = TextEditingController();
  final _labCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  final List<Uint8List> _pages = [];
  late DateTime _data;
  late List<ValoreReferto> _valori;
  late bool _showScanner;
  bool _analyzing = false;
  bool _saving = false;
  String? _aiError;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titoloCtrl.text = e?.titolo ?? '';
    _labCtrl.text = e?.laboratorio ?? '';
    _noteCtrl.text = e?.note ?? '';
    _data = e?.data ?? DateTime.now();
    _valori = List.of(e?.valori ?? []);
    _showScanner = e == null && !widget.startManual;
  }

  @override
  void dispose() {
    _titoloCtrl.dispose();
    _labCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickCamera() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
      maxWidth: 2048,
    );
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _pages.add(bytes);
      _aiError = null;
      _showScanner = true;
    });
  }

  Future<void> _pickGallery() async {
    final files = await _picker.pickMultiImage(
      imageQuality: 85,
      maxWidth: 2048,
    );
    if (files.isEmpty || !mounted) return;
    final list = <Uint8List>[];
    for (final f in files) {
      list.add(await f.readAsBytes());
    }
    if (!mounted) return;
    setState(() {
      _pages.addAll(list);
      _aiError = null;
      _showScanner = true;
    });
  }

  Future<void> _extractWithAi() async {
    if (_pages.isEmpty || _analyzing) return;
    setState(() {
      _analyzing = true;
      _aiError = null;
    });
    try {
      final parsed = await _aiService.analizzaReferto(
        _pages,
        personaId: widget.personaId,
      );
      if (!mounted) return;
      setState(() {
        if (_titoloCtrl.text.trim().isEmpty || _titoloCtrl.text.trim() == 'Referto medico') {
          _titoloCtrl.text = parsed.titolo;
        }
        _data = parsed.data;
        if (_labCtrl.text.trim().isEmpty && (parsed.laboratorio?.isNotEmpty ?? false)) {
          _labCtrl.text = parsed.laboratorio!;
        }
        if (_noteCtrl.text.trim().isEmpty && (parsed.note?.isNotEmpty ?? false)) {
          _noteCtrl.text = parsed.note!;
        }
        _valori = [...parsed.valori];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            parsed.valori.isEmpty
                ? 'Nessun valore strutturato individuato: puoi aggiungerli manualmente.'
                : 'Estratti ${parsed.valori.length} parametri: controlla prima di salvare.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _aiError = e.toString());
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  Future<void> _addOrEditValore([int? index]) async {
    final existing = index != null ? _valori[index] : null;
    final res = await showValoreRefertoSheet(context, existing: existing);
    if (res == null || !mounted) return;
    setState(() {
      if (index != null) {
        _valori[index] = res;
      } else {
        _valori.add(res);
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _data.isAfter(DateTime.now()) ? DateTime.now() : _data,
      firstDate: DateTime(1950),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) setState(() => _data = picked);
  }

  Future<void> _save() async {
    if (_saving) return;
    final titolo = _titoloCtrl.text.trim().isEmpty ? 'Referto medico' : _titoloCtrl.text.trim();
    if (_valori.isEmpty && _noteCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aggiungi almeno un parametro o una nota al referto')),
      );
      return;
    }

    setState(() => _saving = true);
    final store = context.read<AppStore>();
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final lab = _labCtrl.text.trim();
    final note = _noteCtrl.text.trim();

    final referto = RefertoMedico(
      id: widget.existing?.id,
      personaId: widget.personaId,
      data: _data,
      titolo: titolo,
      laboratorio: lab.isEmpty ? null : lab,
      note: note.isEmpty ? null : note,
      valori: List.of(_valori),
    );

    try {
      if (widget.existing == null) {
        await store.addReferto(referto);
      } else {
        await store.updateReferto(referto);
      }
      if (mounted) {
        nav.pop(true);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              widget.existing == null
                  ? 'Referto salvato (${_valori.length} parametri)'
                  : 'Referto aggiornato',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final fuoriRange = _valori.where((v) => v.stato.isFuoriRange).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Acquisisci referto' : 'Modifica referto'),
        actions: [
          if (!_showScanner)
            IconButton(
              icon: const Icon(Icons.document_scanner_outlined),
              tooltip: 'Scansiona con fotocamera',
              onPressed: () => setState(() => _showScanner = true),
            ),
          TextButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.check),
            label: const Text('Salva'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          if (_showScanner) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(10)),
                          child: Icon(Icons.document_scanner_outlined, color: c.primary, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Fotografa o carica pagine',
                                style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary),
                              ),
                              Text(
                                'Supporta referti a più pagine. Gemini estrae i singoli valori.',
                                style: TextStyle(fontSize: 12, color: c.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: _analyzing ? null : _pickCamera,
                            icon: const Icon(Icons.camera_alt_outlined, size: 18),
                            label: const Text('Fotocamera'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _analyzing ? null : _pickGallery,
                            icon: const Icon(Icons.photo_library_outlined, size: 18),
                            label: const Text('Galleria'),
                          ),
                        ),
                      ],
                    ),
                    if (_pages.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 92,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _pages.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 10),
                          itemBuilder: (_, idx) => Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  width: 72,
                                  height: 92,
                                  decoration: BoxDecoration(border: Border.all(color: c.border)),
                                  child: Image.memory(_pages[idx], fit: BoxFit.cover),
                                ),
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: GestureDetector(
                                  onTap: _analyzing
                                      ? null
                                      : () => setState(() => _pages.removeAt(idx)),
                                  child: Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.65),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.close, size: 14, color: Colors.white),
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 4,
                                left: 4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.65),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${idx + 1}',
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: _analyzing ? null : _extractWithAi,
                        icon: _analyzing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.auto_awesome),
                        label: Text(
                          _analyzing
                              ? 'Estrazione valori in corso...'
                              : 'Estrai valori con AI (${_pages.length} ${_pages.length == 1 ? 'pagina' : 'pagine'})',
                        ),
                      ),
                    ],
                    if (_aiError != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: c.criticalBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: c.critical.withValues(alpha: 0.35)),
                        ),
                        child: Text(
                          _aiError!,
                          style: TextStyle(fontSize: 12, color: c.critical, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          const SectionHeader(title: 'Dettagli referto'),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  TextField(
                    controller: _titoloCtrl,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Titolo referto',
                      hintText: 'es. Esami del sangue completi',
                      prefixIcon: Icon(Icons.description_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                      decoration: BoxDecoration(
                        color: c.surfaceAlt,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: c.border),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today_outlined, size: 18, color: c.primary),
                          const SizedBox(width: 10),
                          Text('Data esame', style: TextStyle(fontSize: 13, color: c.textSecondary)),
                          const Spacer(),
                          Text(
                            AppDates.date(_data),
                            style: AppTheme.tabular(
                              TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _labCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Laboratorio / struttura (opzionale)',
                      prefixIcon: Icon(Icons.local_hospital_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _noteCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Note (opzionale)',
                      prefixIcon: Icon(Icons.notes_outlined),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),
          SectionHeader(
            title: 'Valori rilevati',
            badge: '${_valori.length}',
            subtitle: fuoriRange > 0 ? '$fuoriRange fuori range' : null,
            trailing: FilledButton.tonalIcon(
              onPressed: () => _addOrEditValore(),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Aggiungi'),
            ),
          ),
          const SizedBox(height: 10),
          if (_valori.isEmpty)
            EmptyState(
              compact: true,
              icon: Icons.biotech_outlined,
              title: 'Nessun parametro ancora inserito',
              subtitle: 'Scatta una foto al referto oppure aggiungi i singoli valori manualmente.',
              actionLabel: 'Aggiungi valore',
              onAction: () => _addOrEditValore(),
            )
          else
            ..._valori.asMap().entries.map((entry) {
              final idx = entry.key;
              final v = entry.value;
              final rng = v.displayRange;

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    onTap: () => _addOrEditValore(idx),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            v.nome,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          v.displayValore,
                          style: AppTheme.tabular(
                            TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: c.textPrimary),
                          ),
                        ),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: v.stato.label, severity: v.stato.severity, compact: true),
                          Text(
                            v.categoria,
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c.textSecondary),
                          ),
                          if (rng.isNotEmpty)
                            Text(
                              'Rif: $rng',
                              style: AppTheme.tabular(TextStyle(fontSize: 11, color: c.textSecondary)),
                            ),
                        ],
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(Icons.edit_outlined, size: 19, color: c.primary),
                          onPressed: () => _addOrEditValore(idx),
                        ),
                        IconButton(
                          icon: Icon(Icons.delete_outline, size: 19, color: c.critical),
                          onPressed: () => setState(() => _valori.removeAt(idx)),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(_saving ? 'Salvataggio...' : 'Salva referto'),
          ),
        ],
      ),
    );
  }
}
