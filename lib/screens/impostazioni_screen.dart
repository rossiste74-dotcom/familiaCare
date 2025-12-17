// ignore_for_file: library_private_types_in_public_api
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'rules_screen.dart';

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

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sezione Account
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.account_circle, size: 40, color: Colors.brown),
                        SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Account',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                user?.email ?? 'Non disponibile',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[600],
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
            
            SizedBox(height: 20),
            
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
            
            SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
