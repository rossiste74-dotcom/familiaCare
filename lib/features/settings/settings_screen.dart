import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/ui/ui.dart';
import '../../data/app_store.dart';
import '../../data/services/data_migration_service.dart';
import '../../data/services/database_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  List<String> _utentiCondivisi = [];
  bool _isLoading = true;
  String? _userAvatar;

  static const List<String> _availableAvatars = [
    '👨', '👩', '👴', '👵', '👶', '🧒', '👦', '👧',
    '🧑', '👨‍⚕️', '👩‍⚕️', '👨‍🎓', '👩‍🎓', '👨‍💼', '👩‍💼',
    '🐶', '🐱', '🐭', '🐹', '🐰', '🦊', '🐻', '🐼',
    '⭐', '💛', '💙', '💚', '💜', '🧡', '❤️', '🌟',
  ];

  bool get _hasFirebase => Firebase.apps.isNotEmpty;
  String? get _userId => _hasFirebase ? FirebaseAuth.instance.currentUser?.uid : null;

  @override
  void initState() {
    super.initState();
    _loadUtentiCondivisi();
  }

  Future<void> _loadUtentiCondivisi() async {
    try {
      final userId = _userId;
      if (userId != null) {
        final doc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
        if (doc.exists && doc.data() != null && mounted) {
          final data = doc.data()!;
          setState(() {
            _utentiCondivisi = List<String>.from(data['utentiCondivisi'] ?? []);
            _userAvatar = data['avatar'] as String?;
            _isLoading = false;
          });
          return;
        }
      }
    } catch (e) {
      debugPrint('Errore caricamento utenti condivisi: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _showAggiungiUtenteSheet() async {
    final emailCtrl = TextEditingController();
    final email = await showAppBottomSheet<String>(
      context: context,
      title: 'Condividi dati',
      subtitle: 'Inserisci l\'email dell\'utente con cui condividere i dati della famiglia.',
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: emailCtrl,
            keyboardType: TextInputType.emailAddress,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Email utente',
              prefixIcon: Icon(Icons.email_outlined),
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
                  onPressed: () {
                    final v = emailCtrl.text.trim();
                    if (v.isEmpty || !v.contains('@')) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(content: Text('Inserisci un\'email valida')),
                      );
                      return;
                    }
                    Navigator.pop(ctx, v);
                  },
                  child: const Text('Aggiungi'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    emailCtrl.dispose();

    if (email != null) {
      await _aggiungiUtente(email);
    }
  }

  Future<void> _aggiungiUtente(String email) async {
    final userId = _userId;
    if (userId == null) return;
    try {
      if (_utentiCondivisi.contains(email)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Utente già presente nella lista')),
        );
        return;
      }
      final updated = [..._utentiCondivisi, email];
      await FirebaseFirestore.instance.collection('users').doc(userId).set({
        'utentiCondivisi': updated,
      }, SetOptions(merge: true));
      if (!mounted) return;
      setState(() => _utentiCondivisi = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Utente aggiunto con successo')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e')));
    }
  }

  Future<void> _rimuoviUtente(String email) async {
    final ok = await showConfirmSheet(
      context: context,
      title: 'Rimuovere accesso?',
      message: 'Vuoi rimuovere l\'accesso ai tuoi dati per $email?',
      confirmLabel: 'Rimuovi',
      destructive: true,
    );
    if (!ok) return;
    final userId = _userId;
    if (userId == null) return;
    try {
      final updated = [..._utentiCondivisi]..remove(email);
      await FirebaseFirestore.instance.collection('users').doc(userId).set({
        'utentiCondivisi': updated,
      }, SetOptions(merge: true));
      if (!mounted) return;
      setState(() => _utentiCondivisi = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Accesso rimosso')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e')));
    }
  }

  Future<void> _showAvatarPicker() async {
    final selected = await showAppBottomSheet<String>(
      context: context,
      title: 'Scegli avatar',
      builder: (ctx) {
        final c = ctx.appColors;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 6,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: _availableAvatars.length,
          itemBuilder: (_, index) {
            final avatar = _availableAvatars[index];
            final isSelected = avatar == _userAvatar;
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.pop(ctx, avatar),
              child: Container(
                decoration: BoxDecoration(
                  color: isSelected ? c.primarySoft : c.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? c.primary : c.border,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Center(child: Text(avatar, style: const TextStyle(fontSize: 24))),
              ),
            );
          },
        );
      },
    );

    if (selected == null) return;
    final userId = _userId;
    if (userId == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).set({
        'avatar': selected,
      }, SetOptions(merge: true));
      if (!mounted) return;
      setState(() => _userAvatar = selected);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Avatar aggiornato')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e')));
    }
  }

  Future<void> _runMigration() async {
    final migrationService = DataMigrationService();
    final needs = await migrationService.needsMigration();
    if (!mounted) return;
    if (!needs) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dati già aggiornati, nessuna migrazione necessaria')),
      );
      return;
    }

    final ok = await showConfirmSheet(
      context: context,
      title: 'Conferma migrazione',
      message: 'Questa operazione aggiornerà gli ID in Firebase per compatibilità tra web e Android. Continuare?',
      confirmLabel: 'Migra dati',
    );
    if (!ok || !mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Migrazione in corso...'),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      await migrationService.migrateAllData();
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Migrazione completata')),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e')));
    }
  }

  Future<void> _logout() async {
    final ok = await showConfirmSheet(
      context: context,
      title: 'Disconnessione',
      message: 'Vuoi disconnetterti dall\'account?',
      confirmLabel: 'Esci',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final store = context.read<AppStore>();
    final nav = Navigator.of(context);
    DatabaseService.reset();
    store.clear();
    if (_hasFirebase) {
      await FirebaseAuth.instance.signOut();
    }
    if (mounted) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final themeCtrl = context.watch<ThemeController>();
    final userEmail = _hasFirebase ? (FirebaseAuth.instance.currentUser?.email ?? 'Non disponibile') : 'Modalità locale';
    final userInitial = userEmail.isNotEmpty ? userEmail[0].toUpperCase() : 'U';

    return Scaffold(
      appBar: AppBar(title: const Text('Impostazioni')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
              children: [
                // Account
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: _userId != null ? _showAvatarPicker : null,
                          child: Stack(
                            children: [
                              CircleAvatar(
                                radius: 32,
                                backgroundColor: c.primarySoft,
                                child: _userAvatar != null
                                    ? Text(_userAvatar!, style: const TextStyle(fontSize: 32))
                                    : Text(
                                        userInitial,
                                        style: TextStyle(
                                          fontSize: 26,
                                          fontWeight: FontWeight.w800,
                                          color: c.primary,
                                        ),
                                      ),
                              ),
                              if (_userId != null)
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: c.primary,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: c.surface, width: 2),
                                    ),
                                    child: const Icon(Icons.edit, size: 12, color: Colors.white),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Account',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: c.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                userEmail,
                                style: TextStyle(fontSize: 13, color: c.textSecondary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (_userId != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Tocca l\'avatar per cambiarlo',
                                  style: TextStyle(fontSize: 11, color: c.primary, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),
                const SectionHeader(title: 'Aspetto'),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Tema applicazione',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.textSecondary),
                        ),
                        const SizedBox(height: 10),
                        SegmentedButton<ThemeMode>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              label: Text('Sistema'),
                              icon: Icon(Icons.brightness_auto, size: 16),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              label: Text('Chiaro'),
                              icon: Icon(Icons.light_mode_outlined, size: 16),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              label: Text('Scuro'),
                              icon: Icon(Icons.dark_mode_outlined, size: 16),
                            ),
                          ],
                          selected: {themeCtrl.mode},
                          onSelectionChanged: (sel) => themeCtrl.setMode(sel.first),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),
                SectionHeader(
                  title: 'Condivisione famiglia',
                  badge: _utentiCondivisi.isNotEmpty ? '${_utentiCondivisi.length}' : null,
                  trailing: IconButton(
                    icon: Icon(Icons.person_add_outlined, color: c.primary),
                    tooltip: 'Aggiungi utente',
                    onPressed: _userId != null ? _showAggiungiUtenteSheet : null,
                  ),
                ),
                const SizedBox(height: 8),
                if (_utentiCondivisi.isEmpty)
                  const EmptyState(
                    compact: true,
                    icon: Icons.group_outlined,
                    title: 'Nessun utente condiviso',
                    subtitle: 'Aggiungi email di familiari fidati per condividere i dati.',
                  )
                else
                  ..._utentiCondivisi.map((email) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: c.okBg,
                              child: Icon(Icons.person_outline, color: c.ok),
                            ),
                            title: Text(email, style: const TextStyle(fontWeight: FontWeight.w600)),
                            trailing: IconButton(
                              icon: Icon(Icons.delete_outline, color: c.critical),
                              onPressed: () => _rimuoviUtente(email),
                            ),
                          ),
                        ),
                      )),
                const SizedBox(height: 10),
                Card(
                  color: c.primarySoft,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: c.primary.withValues(alpha: 0.25)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.security_outlined, color: c.primary, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Gli utenti aggiunti potranno vedere persone, malattie e medicinali. Condividi solo con persone di fiducia.',
                            style: TextStyle(fontSize: 12, color: c.textPrimary, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),
                const SectionHeader(title: 'Strumenti dati'),
                const SizedBox(height: 10),
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: c.infoBg,
                      child: Icon(Icons.sync, color: c.info),
                    ),
                    title: const Text('Migrazione ID Firebase', style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: const Text('Allinea gli ID per compatibilità web e Android'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _runMigration,
                  ),
                ),

                if (_hasFirebase) ...[
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: _logout,
                    icon: Icon(Icons.logout, color: c.critical),
                    label: Text('Disconnetti', style: TextStyle(color: c.critical)),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: c.critical.withValues(alpha: 0.45)),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
