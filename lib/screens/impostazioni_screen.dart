// ignore_for_file: library_private_types_in_public_api
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'rules_screen.dart';
import '../services/data_migration_service.dart';

class ImpostazioniScreen extends StatefulWidget {
  const ImpostazioniScreen({super.key});

  @override
  _ImpostazioniScreenState createState() => _ImpostazioniScreenState();
}

class _ImpostazioniScreenState extends State<ImpostazioniScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<String> _utentiCondivisi = [];
  bool _isLoading = true;
  String? _userAvatar;

  final List<String> _availableAvatars = [
    '👨', '👩', '👴', '👵', '👶', '🧒', '👦', '👧',
    '🧑', '👨‍⚕️', '👩‍⚕️', '👨‍🎓', '👩‍🎓', '👨‍💼', '👩‍💼',
    '🐶', '🐱', '🐭', '🐹', '🐰', '🦊', '🐻', '🐼',
    '⭐', '💛', '💙', '💚', '💜', '🧡', '❤️', '🌟',
  ];

  @override
  void initState() {
    super.initState();
    _loadUtentiCondivisi();
  }

  Future<void> _loadUtentiCondivisi() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId != null) {
        final doc = await _firestore.collection('users').doc(userId).get();
        if (doc.exists && doc.data() != null) {
          final data = doc.data()!;
          setState(() {
            _utentiCondivisi = List<String>.from(data['utentiCondivisi'] ?? []);
            _userAvatar = data['avatar'];
            _isLoading = false;
          });
        } else {
          setState(() {
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      print('Errore caricamento utenti condivisi: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _showAggiungiUtenteDialog() async {
    final TextEditingController emailController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Condividi dati con un utente'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Inserisci l\'email dell\'utente con cui vuoi condividere i tuoi dati.',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(
                labelText: 'Email utente',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () async {
              final email = emailController.text.trim();
              if (email.isNotEmpty && email.contains('@')) {
                await _aggiungiUtente(email);
                if (!mounted) return;
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Inserisci un\'email valida')),
                );
              }
            },
            child: const Text('Aggiungi'),
          ),
        ],
      ),
    );
  }

  Future<void> _aggiungiUtente(String email) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId != null) {
        if (!_utentiCondivisi.contains(email)) {
          _utentiCondivisi.add(email);
          await _firestore.collection('users').doc(userId).set({
            'utentiCondivisi': _utentiCondivisi,
          }, SetOptions(merge: true));
          if (!mounted) return;
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Utente aggiunto con successo')),
          );
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Utente già presente nella lista')),
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore: $e')),
      );
    }
  }

  Future<void> _rimuoviUtente(String email) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId != null) {
        _utentiCondivisi.remove(email);
        await _firestore.collection('users').doc(userId).set({
          'utentiCondivisi': _utentiCondivisi,
        }, SetOptions(merge: true));
        
        setState(() {});
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Utente rimosso')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore: $e')),
      );
    }
  }

  Future<void> _showAvatarPicker() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Scegli il tuo avatar'),
        content: SizedBox(
          width: double.maxFinite,
          child: GridView.builder(
            shrinkWrap: true,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: _availableAvatars.length,
            itemBuilder: (context, index) {
              final avatar = _availableAvatars[index];
              final isSelected = avatar == _userAvatar;
              return InkWell(
                onTap: () => Navigator.pop(context, avatar),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFFF8C42).withOpacity(0.3) : Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                    border: isSelected 
                        ? Border.all(color: const Color(0xFFFF8C42), width: 3)
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      avatar,
                      style: const TextStyle(fontSize: 32),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla'),
          ),
        ],
      ),
    );

    if (selected != null) {
      try {
        final userId = _auth.currentUser?.uid;
        if (userId != null) {
          await _firestore.collection('users').doc(userId).set({
            'avatar': selected,
          }, SetOptions(merge: true));
          
          setState(() {
            _userAvatar = selected;
          });
          
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Avatar aggiornato!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Errore: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    final userEmail = user?.email ?? 'Non disponibile';
    final userInitial = userEmail.isNotEmpty ? userEmail[0].toUpperCase() : 'U';

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Impostazioni'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sezione Account con Avatar
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          GestureDetector(
                            onTap: _showAvatarPicker,
                            child: Stack(
                              children: [
                                CircleAvatar(
                                  radius: 40,
                                  backgroundColor: const Color(0xFFFF8C42),
                                  child: _userAvatar != null
                                      ? Text(
                                          _userAvatar!,
                                          style: const TextStyle(fontSize: 40),
                                        )
                                      : Text(
                                          userInitial,
                                          style: const TextStyle(
                                            fontSize: 32,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF6B3410),
                                          ),
                                        ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF6B3410),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 2),
                                    ),
                                    child: const Icon(
                                      Icons.edit,
                                      size: 16,
                                      color: Colors.white,
                                    ),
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
                                const Text(
                                  'Account',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  userEmail,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Tocca l\'avatar per cambiarlo',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[500],
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            
                // Sezione Regole Terapia
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Color(0xFFFF8C42).withOpacity(0.2),
                    child: Icon(Icons.rule, color: Color(0xFFFF8C42)),
                  ),
                  title: Text(
                    'Regole Terapia',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text('Gestisci regole di analisi automatica'),
                  trailing: Icon(Icons.chevron_right),
                  onTap: () {
                    if (!mounted) return;
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => RulesScreen()),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
              
              // Sezione Condivisione Dati
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Utenti con accesso ai tuoi dati',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.person_add, color: Colors.brown),
                    onPressed: _showAggiungiUtenteDialog,
                    tooltip: 'Aggiungi utente',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              
              _utentiCondivisi.isEmpty
                ? Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, color: Colors.grey),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Nessun utente ha accesso ai tuoi dati.\nAggiungi utenti per condividere le informazioni.',
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : Column(
                    children: _utentiCondivisi.map((email) {
                      return Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Colors.green,
                            child: Icon(Icons.person, color: Colors.white),
                          ),
                          title: Text(email),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Rimuovi accesso'),
                                  content: Text(
                                    'Vuoi rimuovere l\'accesso ai tuoi dati per $email?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('Annulla'),
                                    ),
                                    ElevatedButton(
                                      onPressed: () {
                                        _rimuoviUtente(email);
                                        Navigator.pop(context);
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.red,
                                      ),
                                      child: const Text('Rimuovi'),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      );
                    }).toList(),
                  ),
              
              const SizedBox(height: 20),
            
              // Info sulla privacy
              Card(
              color: Colors.brown[50],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.security, color: Colors.brown[700]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Privacy e Sicurezza',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.brown[900],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Gli utenti aggiunti potranno visualizzare tutte le informazioni inserite (persone, malattie, medicinali). Assicurati di condividere i dati solo con persone di fiducia.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.brown[800],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Sezione Migrazione Dati (temporanea)
            Card(
              color: Colors.blue[50],
              child: Column(
                children: [
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue,
                      child: Icon(Icons.sync, color: Colors.white),
                    ),
                    title: Text(
                      'Migrazione Dati',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text('Correggi ID per compatibilità Android/Web'),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Se i dati non vengono visualizzati correttamente su Android, esegui questa migrazione una volta.',
                          style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                        ),
                        SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final migrationService = DataMigrationService();
                              
                              // Verifica se necessita migrazione
                              bool needs = await migrationService.needsMigration();
                              
                              if (!needs) {
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('✅ Dati già aggiornati, nessuna migrazione necessaria'),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                                return;
                              }
                              
                              // Mostra dialog di conferma
                              bool? confirm = await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: Text('Conferma Migrazione'),
                                  content: Text(
                                    'Questa operazione aggiornerà i tuoi dati in Firebase per renderli compatibili tra web e Android.\n\nVuoi continuare?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, false),
                                      child: Text('Annulla'),
                                    ),
                                    ElevatedButton(
                                      onPressed: () => Navigator.pop(context, true),
                                      child: Text('Migra Dati'),
                                    ),
                                  ],
                                ),
                              );
                              
                              if (confirm == true) {
                                if (!mounted) return;
                                // Mostra loading
                                showDialog(
                                  context: context,
                                  barrierDismissible: false,
                                  builder: (context) => Center(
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
                                  Navigator.pop(context); // Chiudi loading
                                  
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('✅ Migrazione completata! Riavvia l\'app.'),
                                      backgroundColor: Colors.green,
                                      duration: Duration(seconds: 5),
                                    ),
                                  );
                                } catch (e) {
                                  if (!mounted) return;
                                  Navigator.pop(context); // Chiudi loading
                                  
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('❌ Errore: $e'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            },
                            icon: Icon(Icons.sync),
                            label: Text('Esegui Migrazione'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Pulsante Logout
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Disconnessione'),
                      content: const Text('Vuoi disconnetterti dall\'account?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Annulla'),
                        ),
                        ElevatedButton(
                          onPressed: () async {
                            await _auth.signOut();
                            if (!mounted) return;
                            Navigator.pop(context);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF6B3410),
                          ),
                          child: Text('Esci',style: TextStyle(color: Colors.grey[200])),
                        ),
                      ],
                    ),
                  );
                },
                icon: const Icon(Icons.logout),
                label: const Text('Disconnetti'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6B3410),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
