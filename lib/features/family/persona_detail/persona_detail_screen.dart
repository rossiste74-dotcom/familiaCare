import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/ui/ui.dart';
import '../../../core/utils/app_dates.dart';
import '../../../data/app_store.dart';
import '../../../data/models/persona.dart';
import '../sheets/persona_form_sheet.dart';
import '../../reports/referti_tab.dart';
import 'tabs/fitness_ai_tab.dart';
import 'tabs/growth_body_tab.dart';
import 'tabs/health_tab.dart';
import 'tabs/overview_tab.dart';

class PersonaDetailScreen extends StatefulWidget {
  static const int tabOverview = 0;
  static const int tabHealth = 1;
  static const int tabReports = 2;
  static const int tabGrowth = 3;
  static const int tabFitness = 4;

  final int personaId;
  final int initialTab;
  final Object? heroTag;

  const PersonaDetailScreen({
    super.key,
    required this.personaId,
    this.initialTab = tabOverview,
    this.heroTag,
  });

  @override
  State<PersonaDetailScreen> createState() => _PersonaDetailScreenState();
}

class _PersonaDetailScreenState extends State<PersonaDetailScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this, initialIndex: widget.initialTab);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _editPersona(AppStore store, Persona persona) async {
    final updated = await showPersonaFormSheet(context, existing: persona);
    if (updated != null) {
      await store.updatePersona(updated);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profilo aggiornato')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final persona = store.personaById(widget.personaId);
    final c = context.appColors;

    if (persona == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profilo')),
        body: const Center(child: Text('Profilo non trovato')),
      );
    }

    final severity = store.severityPersona(persona.id);

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            pinned: true,
            title: Text(persona.nome),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'Modifica profilo',
                onPressed: () => _editPersona(store, persona),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PersonAvatar(
                        persona: persona,
                        radius: 32,
                        heroTag: widget.heroTag,
                        showStatusDot: true,
                        severity: severity,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    persona.nome,
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                ),
                                if (persona.sesso != null)
                                  StatusChip(
                                    label: persona.sesso == 'F' ? 'F' : 'M',
                                    severity: Severity.info,
                                    compact: true,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${persona.etaLabel} • ${AppDates.date(persona.dataNascita)}',
                              style: TextStyle(fontSize: 13, color: c.textSecondary),
                            ),
                            if ((persona.allergie?.isNotEmpty ?? false) ||
                                (persona.intolleranze?.isNotEmpty ?? false)) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  if (persona.allergie?.isNotEmpty ?? false)
                                    StatusChip(
                                      label: 'Allergie: ${persona.allergie}',
                                      severity: Severity.critical,
                                      icon: Icons.warning_amber_rounded,
                                      compact: true,
                                    ),
                                  if (persona.intolleranze?.isNotEmpty ?? false)
                                    StatusChip(
                                      label: 'Intoll.: ${persona.intolleranze}',
                                      severity: Severity.warning,
                                      icon: Icons.no_food_outlined,
                                      compact: true,
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _PinnedTabBarDelegate(
              color: c.bg,
              borderColor: c.border,
              tabBar: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: const [
                  Tab(text: 'Panoramica'),
                  Tab(text: 'Salute'),
                  Tab(text: 'Referti'),
                  Tab(text: 'Crescita'),
                  Tab(text: 'Fitness & AI'),
                ],
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            OverviewTab(
              persona: persona,
              onSwitchTab: (i) => _tabController.animateTo(i),
            ),
            HealthTab(persona: persona),
            RefertiTab(persona: persona),
            GrowthBodyTab(persona: persona),
            FitnessAiTab(persona: persona),
          ],
        ),
      ),
    );
  }
}

class _PinnedTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  final Color color;
  final Color borderColor;

  _PinnedTabBarDelegate({
    required this.tabBar,
    required this.color,
    required this.borderColor,
  });

  @override
  double get minExtent => tabBar.preferredSize.height + 1;
  @override
  double get maxExtent => tabBar.preferredSize.height + 1;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        border: Border(bottom: BorderSide(color: borderColor, width: 1)),
      ),
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _PinnedTabBarDelegate oldDelegate) =>
      color != oldDelegate.color || borderColor != oldDelegate.borderColor;
}
