import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/ui/ui.dart';
import '../../../data/app_store.dart';
import '../../../data/models/medicinale.dart';
import '../medicinale_fasce_screen.dart';

class MedicinaliView extends StatefulWidget {
  const MedicinaliView({super.key});

  @override
  State<MedicinaliView> createState() => _MedicinaliViewState();
}

class _MedicinaliViewState extends State<MedicinaliView> {
  String _query = '';
  String _categoria = 'Tutte';

  Future<void> _openForm(AppStore store, [Medicinale? existing]) async {
    final result = await Navigator.push<Medicinale>(
      context,
      MaterialPageRoute(builder: (_) => MedicinaleFasceScreen(medicinale: existing)),
    );
    if (result != null) {
      if (existing == null) {
        await store.addMedicinale(result);
      } else {
        await store.updateMedicinale(result);
      }
    }
  }

  Future<void> _delete(AppStore store, Medicinale med) async {
    final ok = await showConfirmSheet(
      context: context,
      title: 'Eliminare ${med.nome}?',
      message: 'Questa azione è irreversibile.',
      confirmLabel: 'Elimina',
      destructive: true,
    );
    if (ok && med.id != null) {
      await store.deleteMedicinale(med);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${med.nome} eliminato')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final c = context.appColors;
    final all = store.medicinali;

    final categorie = <String>{'Tutte', ...all.map((m) => m.categoria)}.toList();
    final currentCat = categorie.contains(_categoria) ? _categoria : 'Tutte';

    final filtered = all.where((m) {
      final matchesCat = currentCat == 'Tutte' || m.categoria == currentCat;
      final q = _query.trim().toLowerCase();
      final matchesQ = q.isEmpty ||
          m.nome.toLowerCase().contains(q) ||
          m.descrizione.toLowerCase().contains(q);
      return matchesCat && matchesQ;
    }).toList();

    return RefreshIndicator(
      onRefresh: store.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          if (all.length > 3) ...[
            TextField(
              decoration: const InputDecoration(
                hintText: 'Cerca medicinale...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 10),
          ],
          if (categorie.length > 2) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: categorie
                    .map((cat) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(cat),
                            selected: currentCat == cat,
                            onSelected: (_) => setState(() => _categoria = cat),
                          ),
                        ))
                    .toList(),
              ),
            ),
            const SizedBox(height: 10),
          ],
          SectionHeader(
            title: 'Armadietto farmaci',
            badge: '${filtered.length}',
            trailing: TextButton.icon(
              onPressed: () => _openForm(store),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Aggiungi'),
            ),
          ),
          const SizedBox(height: 10),
          if (filtered.isEmpty)
            EmptyState(
              icon: Icons.medication_outlined,
              title: all.isEmpty ? 'Nessun medicinale inserito' : 'Nessun risultato',
              subtitle: all.isEmpty ? 'Configura i farmaci e le fasce di dosaggio per età.' : null,
              actionLabel: all.isEmpty ? 'Nuovo medicinale' : null,
              onAction: all.isEmpty ? () => _openForm(store) : null,
            )
          else
            ...filtered.map((med) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      leading: CircleAvatar(
                        backgroundColor: c.primarySoft,
                        child: Icon(Icons.medication_outlined, color: c.primary),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              med.nome,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusChip(label: med.categoria, severity: Severity.info, compact: true),
                        ],
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (med.descrizione.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(med.descrizione, maxLines: 2, overflow: TextOverflow.ellipsis),
                          ],
                          const SizedBox(height: 4),
                          Text(
                            med.fasceDose.isEmpty
                                ? 'Nessuna fascia configurata'
                                : '${med.fasceDose.length} ${med.fasceDose.length == 1 ? 'fascia' : 'fasce'} di età configurate',
                            style: TextStyle(fontSize: 12, color: c.textSecondary, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: Icon(Icons.edit_outlined, color: c.primary, size: 20),
                            onPressed: () => _openForm(store, med),
                          ),
                          IconButton(
                            icon: Icon(Icons.delete_outline, color: c.critical, size: 20),
                            onPressed: () => _delete(store, med),
                          ),
                        ],
                      ),
                      onTap: () => _openForm(store, med),
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}
