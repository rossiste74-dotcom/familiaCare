import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/ui/ui.dart';
import '../../data/app_store.dart';
import '../../data/models/malattia.dart';
import '../../data/models/medicinale.dart';
import '../../data/models/persona.dart';
import '../agenda/agenda_screen.dart';
import '../care/care_screen.dart';
import '../care/medicinale_fasce_screen.dart';
import '../care/sheets/malattia_sheets.dart';
import '../family/family_list_screen.dart';
import '../family/sheets/persona_form_sheet.dart';
import '../family/widgets/aggiungi_misurazione_dialog.dart';
import '../reports/referto_scan_screen.dart';
import '../settings/settings_screen.dart';
import '../today/today_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;

  static const _titles = ['Oggi', 'Famiglia', 'Cure', 'Agenda'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final store = context.read<AppStore>();
      if (!store.loadedOnce && !store.loading) {
        store.load();
      }
    });
  }

  void _selectTab(int idx) {
    setState(() => _currentIndex = idx);
  }

  Future<Malattia?> _pickActiveMalattia(AppStore store, String title) async {
    final attive = store.malattieInCorso;
    if (attive.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nessuna malattia attiva: creane prima una.')),
      );
      return null;
    }
    if (attive.length == 1) return attive.first;

    return showAppBottomSheet<Malattia>(
      context: context,
      title: title,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: attive
            .map((m) => ListTile(
                  leading: const Icon(Icons.healing),
                  title: Text(m.nome, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(store.nomePersona(m.personaId)),
                  onTap: () => Navigator.pop(ctx, m),
                ))
            .toList(),
      ),
    );
  }

  Future<Persona?> _pickPersona(AppStore store, String title) async {
    final persone = store.persone;
    if (persone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aggiungi prima un familiare.')),
      );
      return null;
    }
    if (persone.length == 1) return persone.first;

    return showAppBottomSheet<Persona>(
      context: context,
      title: title,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: persone
            .map((p) => ListTile(
                  leading: PersonAvatar(persona: p, radius: 18),
                  title: Text(p.nome, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(p.etaLabel),
                  onTap: () => Navigator.pop(ctx, p),
                ))
            .toList(),
      ),
    );
  }

  Future<void> _showQuickActions() async {
    final store = context.read<AppStore>();
    final action = await showAppBottomSheet<String>(
      context: context,
      title: 'Azione rapida',
      subtitle: 'Scegli cosa registrare',
      builder: (ctx) {
        final c = ctx.appColors;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _QuickActionTile(
              icon: Icons.thermostat,
              color: c.critical,
              title: 'Misura febbre',
              subtitle: 'Su una malattia in corso',
              onTap: () => Navigator.pop(ctx, 'febbre'),
            ),
            _QuickActionTile(
              icon: Icons.medication_outlined,
              color: c.primary,
              title: 'Registra dose',
              subtitle: 'Somministrazione medicinale',
              onTap: () => Navigator.pop(ctx, 'dose'),
            ),
            _QuickActionTile(
              icon: Icons.healing_outlined,
              color: c.warning,
              title: 'Nuova malattia',
              subtitle: 'Avvia monitoraggio sintomi e terapie',
              onTap: () => Navigator.pop(ctx, 'malattia'),
            ),
            _QuickActionTile(
              icon: Icons.monitor_weight_outlined,
              color: c.ok,
              title: 'Misurazione corpo / crescita',
              subtitle: 'Peso, altezza, composizione corporea',
              onTap: () => Navigator.pop(ctx, 'crescita'),
            ),
            _QuickActionTile(
              icon: Icons.document_scanner_outlined,
              color: c.primary,
              title: 'Scansiona referto medico',
              subtitle: 'Fotografa analisi e storicizza i singoli valori',
              onTap: () => Navigator.pop(ctx, 'referto'),
            ),
            _QuickActionTile(
              icon: Icons.person_add_outlined,
              color: c.info,
              title: 'Nuovo familiare',
              subtitle: 'Aggiungi profilo',
              onTap: () => Navigator.pop(ctx, 'persona'),
            ),
            _QuickActionTile(
              icon: Icons.medical_services_outlined,
              color: c.accent,
              title: 'Nuovo medicinale',
              subtitle: 'Aggiungi all\'armadietto con fasce età',
              onTap: () => Navigator.pop(ctx, 'medicinale'),
            ),
          ],
        );
      },
    );

    if (!mounted || action == null) return;

    switch (action) {
      case 'febbre':
        final m = await _pickActiveMalattia(store, 'Seleziona malattia');
        if (m?.id != null && mounted) {
          await showAddFebbreSheet(context, malattiaId: m!.id!);
        }
        break;
      case 'dose':
        final m = await _pickActiveMalattia(store, 'Seleziona malattia');
        if (m != null && mounted) {
          await showAddSomministrazioneSheet(context, malattia: m);
        }
        break;
      case 'malattia':
        await showAddMalattiaSheet(context);
        break;
      case 'crescita':
        final p = await _pickPersona(store, 'Seleziona familiare');
        if (p?.id != null && mounted) {
          final res = await showAddMisurazioneSheet(context, personaId: p!.id!);
          if (res != null) {
            await store.addMisurazioneCrescita(res);
          }
        }
        break;
      case 'referto':
        final p = await _pickPersona(store, 'Seleziona familiare');
        if (p?.id != null && mounted) {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => RefertoScanScreen(personaId: p!.id!)),
          );
        }
        break;
      case 'persona':
        final created = await showPersonaFormSheet(context);
        if (created != null) {
          await store.addPersona(created);
        }
        break;
      case 'medicinale':
        final med = await Navigator.push<Medicinale>(
          context,
          MaterialPageRoute(builder: (_) => const MedicinaleFasceScreen()),
        );
        if (med != null) {
          await store.addMedicinale(med);
        }
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Text(_titles[_currentIndex]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Impostazioni',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              },
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          TodayScreen(onNavigateTab: _selectTab),
          const FamilyListScreen(),
          const CareScreen(),
          const AgendaScreen(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showQuickActions,
        tooltip: 'Azione rapida',
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            decoration: BoxDecoration(
              color: c.surface.withValues(alpha: 0.86),
              border: Border(top: BorderSide(color: c.border, width: 1)),
            ),
            child: NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: _selectTab,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.today_outlined),
                  selectedIcon: Icon(Icons.today),
                  label: 'Oggi',
                ),
                NavigationDestination(
                  icon: Icon(Icons.people_outline),
                  selectedIcon: Icon(Icons.people),
                  label: 'Famiglia',
                ),
                NavigationDestination(
                  icon: Icon(Icons.medical_services_outlined),
                  selectedIcon: Icon(Icons.medical_services),
                  label: 'Cure',
                ),
                NavigationDestination(
                  icon: Icon(Icons.event_note_outlined),
                  selectedIcon: Icon(Icons.event_note),
                  label: 'Agenda',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.14),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: c.textSecondary)),
      trailing: Icon(Icons.chevron_right, color: c.textSecondary, size: 18),
      onTap: onTap,
    );
  }
}
