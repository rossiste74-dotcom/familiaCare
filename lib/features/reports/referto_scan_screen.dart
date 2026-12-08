import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/ui/ui.dart';
import '../../../core/utils/app_dates.dart';
import '../../../data/app_store.dart';
import '../../../data/models/referto_file_input.dart';
import '../../../data/models/referto_medico.dart';
import '../../../data/services/ai_service.dart';
import 'sheets/valore_referto_sheet.dart';

enum _AcquisitionMode { singolo, batch }

class _BatchItem {
  final RefertoFileInput file;
  BatchItemStatus status = BatchItemStatus.pending;
  RefertoMedico? referto;
  String? error;

  _BatchItem({required this.file});
}

/// Schermata per acquisire uno o più referti medici tramite fotocamera, galleria
/// o selezione multipla di immagini/PDF con AI (singolo o batch), oppure manualmente.
class RefertoScanScreen extends StatefulWidget {
  final int personaId;
  final RefertoMedico? existing;
  final bool startManual;

  /// Se true, alla pressione di "Salva" restituisce il [RefertoMedico] modificato
  /// tramite `Navigator.pop` senza salvarlo subito su [AppStore] (usato per la revisione batch).
  final bool returnOnly;

  /// Override opzionale per i test.
  final AiService? aiService;

  /// Override opzionale del file picker (immagini/PDF) per i test.
  final Future<List<RefertoFileInput>> Function()? onPickFiles;

  const RefertoScanScreen({
    super.key,
    required this.personaId,
    this.existing,
    this.startManual = false,
    this.returnOnly = false,
    this.aiService,
    this.onPickFiles,
  });

  @override
  State<RefertoScanScreen> createState() => _RefertoScanScreenState();
}

class _RefertoScanScreenState extends State<RefertoScanScreen> {
  final _picker = ImagePicker();
  late final AiService _aiService;
  final _titoloCtrl = TextEditingController();
  final _labCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  final List<RefertoFileInput> _files = [];
  final List<_BatchItem> _batchItems = [];

  late DateTime _data;
  late List<ValoreReferto> _valori;
  late bool _showScanner;
  _AcquisitionMode _mode = _AcquisitionMode.singolo;
  bool _modeManuallySelected = false;
  bool _analyzing = false;
  bool _cancelRequested = false;
  bool _saving = false;
  String? _aiError;

  bool get _isBatchView =>
      widget.existing == null &&
      !widget.returnOnly &&
      _mode == _AcquisitionMode.batch &&
      _batchItems.isNotEmpty;

  int get _batchProcessedCount => _batchItems
      .where((i) =>
          i.status == BatchItemStatus.completed ||
          i.status == BatchItemStatus.error ||
          i.status == BatchItemStatus.saved)
      .length;

  int get _batchReadyToSaveCount =>
      _batchItems.where((i) => i.status == BatchItemStatus.completed && i.referto != null).length;

  int get _batchSavedCount => _batchItems.where((i) => i.status == BatchItemStatus.saved).length;

  int get _batchErrorCount => _batchItems.where((i) => i.status == BatchItemStatus.error).length;

  int get _batchPendingCount =>
      _batchItems.where((i) => i.status == BatchItemStatus.pending || i.status == BatchItemStatus.error).length;

  @override
  void initState() {
    super.initState();
    _aiService = widget.aiService ?? AiService();
    final e = widget.existing;
    _titoloCtrl.text = e?.titolo ?? '';
    _labCtrl.text = e?.laboratorio ?? '';
    _noteCtrl.text = e?.note ?? '';
    _data = e?.data ?? DateTime.now();
    _valori = List.of(e?.valori ?? []);
    _showScanner = e == null && !widget.startManual && !widget.returnOnly;
  }

  @override
  void dispose() {
    _cancelRequested = true;
    _titoloCtrl.dispose();
    _labCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _appendFiles(List<RefertoFileInput> added, {bool preferBatchIfMultiple = false}) {
    if (added.isEmpty) return;
    setState(() {
      _files.addAll(added);
      for (final f in added) {
        _batchItems.add(_BatchItem(file: f));
      }
      _aiError = null;
      _showScanner = true;
      if (widget.existing == null &&
          !widget.returnOnly &&
          !_modeManuallySelected &&
          _files.length > 1 &&
          (preferBatchIfMultiple || _files.any((f) => f.isPdf))) {
        _mode = _AcquisitionMode.batch;
      }
    });
  }

  void _removeFileAt(int idx) {
    setState(() {
      _files.removeAt(idx);
      _batchItems.removeAt(idx);
      if (_files.length <= 1 && _mode == _AcquisitionMode.batch) {
        _mode = _AcquisitionMode.singolo;
      }
    });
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
    final name = file.name.trim().isNotEmpty ? file.name : 'foto_${_files.length + 1}.jpg';
    _appendFiles([
      RefertoFileInput(nome: name, bytes: bytes, mimeType: file.mimeType),
    ]);
  }

  Future<void> _pickGallery() async {
    final files = await _picker.pickMultiImage(
      imageQuality: 85,
      maxWidth: 2048,
    );
    if (files.isEmpty || !mounted) return;
    final list = <RefertoFileInput>[];
    for (var i = 0; i < files.length; i++) {
      final f = files[i];
      final bytes = await f.readAsBytes();
      final name = f.name.trim().isNotEmpty ? f.name : 'immagine_${_files.length + i + 1}.jpg';
      list.add(RefertoFileInput(nome: name, bytes: bytes, mimeType: f.mimeType));
    }
    if (!mounted) return;
    _appendFiles(list);
  }

  Future<void> _pickFiles() async {
    try {
      final picked = widget.onPickFiles != null
          ? await widget.onPickFiles!()
          : await _defaultPickFiles();
      if (picked.isEmpty || !mounted) return;
      _appendFiles(picked, preferBatchIfMultiple: picked.length > 1);
    } catch (e) {
      if (!mounted) return;
      setState(() => _aiError = 'Impossibile selezionare i file: $e');
    }
  }

  Future<List<RefertoFileInput>> _defaultPickFiles() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: kRefertoAllowedExtensions,
    );
    if (files.isEmpty) return const [];

    final out = <RefertoFileInput>[];
    var skipped = 0;
    for (final f in files) {
      try {
        final bytes = await f.readAsBytes();
        if (bytes.isEmpty) {
          skipped++;
          continue;
        }
        out.add(RefertoFileInput(nome: f.name, bytes: bytes));
      } catch (_) {
        skipped++;
      }
    }
    if (skipped > 0 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            skipped == 1
                ? '1 file non leggibile è stato ignorato.'
                : '$skipped file non leggibili sono stati ignorati.',
          ),
        ),
      );
    }
    return out;
  }

  Future<void> _extractSingleWithAi() async {
    if (_files.isEmpty || _analyzing) return;
    setState(() {
      _analyzing = true;
      _aiError = null;
    });
    try {
      final parsed = await _aiService.analizzaReferto(
        _files,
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

  Future<void> _extractBatchWithAi() async {
    if (_batchItems.isEmpty || _analyzing) return;

    // Raccoglie solo gli indici pendenti o in errore (per supportare aggiunta nuovi file o retry).
    final targetIndices = <int>[];
    for (var i = 0; i < _batchItems.length; i++) {
      final s = _batchItems[i].status;
      if (s == BatchItemStatus.pending || s == BatchItemStatus.error) {
        targetIndices.add(i);
      }
    }
    if (targetIndices.isEmpty) return;

    setState(() {
      _analyzing = true;
      _cancelRequested = false;
      _aiError = null;
      for (final idx in targetIndices) {
        _batchItems[idx].status = BatchItemStatus.pending;
        _batchItems[idx].error = null;
      }
    });

    final targetFiles = targetIndices.map((i) => _batchItems[i].file).toList();

    try {
      await _aiService.analizzaRefertiBatch(
        targetFiles,
        personaId: widget.personaId,
        isCancelled: () => _cancelRequested || !mounted,
        onItemStart: (localIdx, _) {
          if (!mounted) return;
          final idx = targetIndices[localIdx];
          setState(() {
            _batchItems[idx].status = BatchItemStatus.processing;
            _batchItems[idx].error = null;
          });
        },
        onItemDone: (result) {
          if (!mounted) return;
          final idx = targetIndices[result.index];
          setState(() {
            if (result.isSuccess) {
              _batchItems[idx].referto = result.referto;
              _batchItems[idx].status = BatchItemStatus.completed;
              _batchItems[idx].error = null;
            } else {
              _batchItems[idx].status = BatchItemStatus.error;
              _batchItems[idx].error = result.error?.toString() ?? 'Errore durante l\'analisi';
            }
          });
        },
      );

      if (!mounted) return;
      final ok = _batchReadyToSaveCount;
      final errs = _batchErrorCount;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _cancelRequested
                ? 'Elaborazione batch interrotta ($ok pronti al salvataggio).'
                : errs == 0
                    ? 'Batch completato: $ok ${ok == 1 ? 'referto pronto' : 'referti pronti'} da salvare.'
                    : 'Batch completato: $ok pronti, $errs con errore.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _aiError = e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _analyzing = false;
          _cancelRequested = false;
        });
      }
    }
  }

  Future<void> _retryBatchItem(int index) async {
    if (_analyzing || index < 0 || index >= _batchItems.length) return;
    final item = _batchItems[index];
    setState(() {
      _analyzing = true;
      item.status = BatchItemStatus.processing;
      item.error = null;
    });
    try {
      final parsed = await _aiService.analizzaReferto([item.file], personaId: widget.personaId);
      if (!mounted) return;
      setState(() {
        item.referto = parsed;
        item.status = BatchItemStatus.completed;
        item.error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        item.status = BatchItemStatus.error;
        item.error = e.toString();
      });
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  Future<void> _reviewBatchItem(int index) async {
    final item = _batchItems[index];
    final existing = item.referto;
    if (existing == null) return;
    final edited = await Navigator.push<RefertoMedico>(
      context,
      MaterialPageRoute(
        builder: (_) => RefertoScanScreen(
          personaId: widget.personaId,
          existing: existing,
          returnOnly: true,
        ),
      ),
    );
    if (edited != null && mounted) {
      setState(() {
        item.referto = edited;
      });
    }
  }

  Future<void> _saveBatchItem(int index) async {
    if (_saving || index < 0 || index >= _batchItems.length) return;
    final item = _batchItems[index];
    final referto = item.referto;
    if (referto == null || item.status == BatchItemStatus.saved) return;

    setState(() => _saving = true);
    final store = context.read<AppStore>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      await store.addReferto(referto);
      if (!mounted) return;
      setState(() => item.status = BatchItemStatus.saved);
      messenger.showSnackBar(
        SnackBar(content: Text('Salvato "${referto.titolo}" (${referto.valori.length} parametri)')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveBatchAll() async {
    if (_saving || _analyzing) return;
    final ready = _batchItems
        .where((i) => i.status == BatchItemStatus.completed && i.referto != null)
        .toList();
    if (ready.isEmpty) return;

    setState(() => _saving = true);
    final store = context.read<AppStore>();
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    var savedNow = 0;
    try {
      for (final item in ready) {
        await store.addReferto(item.referto!);
        item.status = BatchItemStatus.saved;
        savedNow++;
      }
      if (!mounted) return;
      setState(() {});
      final allDone = _batchItems.every((i) => i.status == BatchItemStatus.saved);
      if (allDone && nav.canPop()) {
        nav.pop(true);
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            savedNow == 1
                ? '1 referto salvato nello storico'
                : '$savedNow referti salvati nello storico',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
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

    if (widget.returnOnly) {
      Navigator.of(context).pop(referto);
      return;
    }

    setState(() => _saving = true);
    final store = context.read<AppStore>();
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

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

  Widget _buildFilePreviewTile(RefertoFileInput file, int idx, AppColors c) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 82,
            height: 96,
            decoration: BoxDecoration(
              color: file.isPdf ? c.primarySoft : c.surfaceAlt,
              border: Border.all(color: c.border),
              borderRadius: BorderRadius.circular(12),
            ),
            child: file.isPdf
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(6, 18, 6, 18),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.picture_as_pdf_outlined, color: c.primary, size: 26),
                        const SizedBox(height: 4),
                        Text(
                          file.nome,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: c.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  )
                : Image.memory(
                    file.bytes,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.image_outlined, color: c.primary, size: 24),
                          const SizedBox(height: 4),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              file.nome,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 9, color: c.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: _analyzing ? null : () => _removeFileAt(idx),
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
              file.isPdf ? '${idx + 1} · PDF' : '${idx + 1}',
              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBatchQueueSection(AppColors c) {
    final total = _batchItems.length;
    final processed = _batchProcessedCount;
    final progress = total > 0 ? processed / total : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Coda batch AI',
          badge: '$processed/$total',
          subtitle: _batchSavedCount > 0
              ? '$_batchSavedCount salvati • $_batchReadyToSaveCount pronti'
              : (_batchErrorCount > 0 ? '$_batchErrorCount con errore' : null),
        ),
        if (_analyzing || processed > 0) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: _analyzing && processed == 0 ? null : progress,
              minHeight: 6,
            ),
          ),
        ],
        const SizedBox(height: 10),
        ..._batchItems.asMap().entries.map((entry) {
          final idx = entry.key;
          final item = entry.value;
          final referto = item.referto;
          final out = referto?.fuoriRangeCount ?? 0;

          final (IconData icon, Color iconColor, String statusLabel, Severity severity) =
              switch (item.status) {
            BatchItemStatus.pending => (
                item.file.isPdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
                c.textSecondary,
                'In attesa',
                Severity.info,
              ),
            BatchItemStatus.processing => (
                Icons.auto_awesome,
                c.primary,
                'Analisi AI...',
                Severity.info,
              ),
            BatchItemStatus.completed => (
                Icons.check_circle_outline,
                c.ok,
                'Pronto',
                Severity.ok,
              ),
            BatchItemStatus.saved => (
                Icons.cloud_done_outlined,
                c.ok,
                'Salvato',
                Severity.ok,
              ),
            BatchItemStatus.error => (
                Icons.error_outline,
                c.critical,
                'Errore',
                Severity.critical,
              ),
          };

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                onTap: item.status == BatchItemStatus.completed ? () => _reviewBatchItem(idx) : null,
                leading: item.status == BatchItemStatus.processing
                    ? const SizedBox(
                        width: 28,
                        height: 28,
                        child: Padding(
                          padding: EdgeInsets.all(2),
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        ),
                      )
                    : CircleAvatar(
                        radius: 18,
                        backgroundColor: iconColor.withValues(alpha: 0.14),
                        child: Icon(icon, size: 18, color: iconColor),
                      ),
                title: Text(
                  referto != null ? referto.titolo : item.file.nome,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: statusLabel, severity: severity, compact: true),
                          Text(
                            item.file.isPdf ? 'PDF' : 'Immagine',
                            style: TextStyle(fontSize: 11, color: c.textSecondary, fontWeight: FontWeight.w600),
                          ),
                          if (referto != null) ...[
                            Text(
                              '${AppDates.date(referto.data)} • ${referto.valori.length} parametri',
                              style: TextStyle(fontSize: 11, color: c.textSecondary),
                            ),
                            if (out > 0)
                              StatusChip(label: '$out fuori', severity: Severity.warning, compact: true),
                          ],
                        ],
                      ),
                      if (referto != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            item.file.nome,
                            style: TextStyle(fontSize: 11, color: c.textSecondary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      if (item.error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            item.error!,
                            style: TextStyle(fontSize: 11, color: c.critical),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (item.status == BatchItemStatus.error)
                      IconButton(
                        tooltip: 'Riprova analisi',
                        icon: Icon(Icons.refresh, size: 20, color: c.primary),
                        onPressed: _analyzing ? null : () => _retryBatchItem(idx),
                      ),
                    if (item.status == BatchItemStatus.completed) ...[
                      IconButton(
                        tooltip: 'Rivedi e modifica',
                        icon: Icon(Icons.edit_outlined, size: 19, color: c.primary),
                        onPressed: _saving ? null : () => _reviewBatchItem(idx),
                      ),
                      IconButton(
                        tooltip: 'Salva questo referto',
                        icon: Icon(Icons.save_outlined, size: 19, color: c.ok),
                        onPressed: _saving ? null : () => _saveBatchItem(idx),
                      ),
                    ],
                    if (!_analyzing && item.status != BatchItemStatus.saved)
                      IconButton(
                        tooltip: 'Rimuovi dalla coda',
                        icon: Icon(Icons.delete_outline, size: 19, color: c.critical),
                        onPressed: () => _removeFileAt(idx),
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
        if (_batchReadyToSaveCount > 0) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: (_saving || _analyzing) ? null : _saveBatchAll,
            icon: const Icon(Icons.save_outlined),
            label: Text(
              _saving
                  ? 'Salvataggio in corso...'
                  : 'Salva tutti i referti ($_batchReadyToSaveCount)',
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final fuoriRange = _valori.where((v) => v.stato.isFuoriRange).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.returnOnly
              ? 'Rivedi referto'
              : (widget.existing == null ? 'Acquisisci referto' : 'Modifica referto'),
        ),
        actions: [
          if (!_showScanner && !widget.returnOnly)
            IconButton(
              icon: const Icon(Icons.document_scanner_outlined),
              tooltip: 'Scansiona o carica file',
              onPressed: () => setState(() => _showScanner = true),
            ),
          if (_isBatchView)
            TextButton.icon(
              onPressed: (_saving || _analyzing || _batchReadyToSaveCount == 0)
                  ? null
                  : _saveBatchAll,
              icon: const Icon(Icons.check),
              label: Text('Salva ($_batchReadyToSaveCount)'),
            )
          else
            TextButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(widget.returnOnly ? 'Applica' : 'Salva'),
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
                          decoration: BoxDecoration(
                            color: c.primarySoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.document_scanner_outlined, color: c.primary, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Fotografa o carica immagini e PDF',
                                style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary),
                              ),
                              Text(
                                'Supporta referti multi-pagina e selezione multipla (immagini o PDF) con elaborazione batch AI.',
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
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _analyzing ? null : _pickFiles,
                      icon: const Icon(Icons.upload_file_outlined, size: 18),
                      label: const Text('Seleziona file (Immagini o PDF)'),
                    ),
                    if (_files.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 96,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _files.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 10),
                          itemBuilder: (_, idx) => _buildFilePreviewTile(_files[idx], idx, c),
                        ),
                      ),
                      if (widget.existing == null && !widget.returnOnly && _files.length > 1) ...[
                        const SizedBox(height: 14),
                        SegmentedButton<_AcquisitionMode>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: _AcquisitionMode.batch,
                              label: Text('Batch (1 per file)'),
                              icon: Icon(Icons.layers_outlined, size: 17),
                            ),
                            ButtonSegment(
                              value: _AcquisitionMode.singolo,
                              label: Text('Unico referto'),
                              icon: Icon(Icons.description_outlined, size: 17),
                            ),
                          ],
                          selected: {_mode},
                          onSelectionChanged: _analyzing
                              ? null
                              : (sel) => setState(() {
                                    _mode = sel.first;
                                    _modeManuallySelected = true;
                                  }),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _mode == _AcquisitionMode.batch
                              ? 'Ogni file selezionato verrà elaborato separatamente dall\'AI come un referto distinto.'
                              : 'Tutti i file selezionati verranno analizzati insieme come pagine di un unico referto.',
                          style: TextStyle(fontSize: 11.5, color: c.textSecondary),
                        ),
                      ],
                      const SizedBox(height: 14),
                      if (_isBatchView)
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: (_analyzing || _batchPendingCount == 0)
                                    ? null
                                    : _extractBatchWithAi,
                                icon: _analyzing
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.auto_awesome),
                                label: Text(
                                  _analyzing
                                      ? 'Elaborazione $_batchProcessedCount / ${_batchItems.length}...'
                                      : _batchPendingCount == _batchItems.length
                                          ? 'Elabora batch con AI (${_batchItems.length} file)'
                                          : 'Elabora rimanenti ($_batchPendingCount file)',
                                ),
                              ),
                            ),
                            if (_analyzing) ...[
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: () => setState(() => _cancelRequested = true),
                                child: const Text('Stop'),
                              ),
                            ],
                          ],
                        )
                      else
                        FilledButton.icon(
                          onPressed: _analyzing ? null : _extractSingleWithAi,
                          icon: _analyzing
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.auto_awesome),
                          label: Text(
                            _analyzing
                                ? 'Estrazione valori in corso...'
                                : 'Estrai valori con AI (${_files.length} file)',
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
                          style: TextStyle(
                            fontSize: 12,
                            color: c.critical,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (_isBatchView)
            _buildBatchQueueSection(c)
          else ...[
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
                subtitle:
                    'Scatta una foto, carica immagini/PDF oppure aggiungi i singoli valori manualmente.',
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
                              TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: c.textPrimary,
                              ),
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
                            StatusChip(
                              label: v.stato.label,
                              severity: v.stato.severity,
                              compact: true,
                            ),
                            Text(
                              v.categoria,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: c.textSecondary,
                              ),
                            ),
                            if (rng.isNotEmpty)
                              Text(
                                'Rif: $rng',
                                style: AppTheme.tabular(
                                  TextStyle(fontSize: 11, color: c.textSecondary),
                                ),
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
              label: Text(
                widget.returnOnly
                    ? 'Applica modifiche'
                    : (_saving ? 'Salvataggio...' : 'Salva referto'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
