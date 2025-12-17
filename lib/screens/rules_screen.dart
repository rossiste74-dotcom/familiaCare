import 'package:flutter/material.dart';
import '../models/therapy_rule.dart';
import '../services/rules_service.dart';

class RulesScreen extends StatefulWidget {
  const RulesScreen({super.key});

  @override
  State<RulesScreen> createState() => _RulesScreenState();
}

class _RulesScreenState extends State<RulesScreen> {
  final RulesService _rulesService = RulesService();
  List<TherapyRule> _rules = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRules();
  }

  Future<void> _loadRules() async {
    setState(() => _isLoading = true);
    List<TherapyRule> rules = await _rulesService.getRules();
    setState(() {
      _rules = rules;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Regole Terapia'),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _resetToDefaults,
            tooltip: 'Ripristina default',
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadRules,
              child: _rules.isEmpty
                  ? Center(
                      child: Text(
                        'Nessuna regola configurata',
                        style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                      ),
                    )
                  : ListView.builder(
                      padding: EdgeInsets.all(16),
                      itemCount: _rules.length,
                      itemBuilder: (context, index) {
                        return _buildRuleCard(_rules[index]);
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddRuleDialog,
        backgroundColor: Color(0xFFFF8C42),
        child: Icon(Icons.add),
      ),
    );
  }

  Widget _buildRuleCard(TherapyRule rule) {
    IconData typeIcon;
    Color typeColor;

    switch (rule.type) {
      case RuleType.dosage:
        typeIcon = Icons.medication_liquid;
        typeColor = Colors.blue;
        break;
      case RuleType.frequency:
        typeIcon = Icons.access_time;
        typeColor = Colors.orange;
        break;
      case RuleType.duration:
        typeIcon = Icons.calendar_today;
        typeColor = Colors.green;
        break;
      case RuleType.timing:
        typeIcon = Icons.schedule;
        typeColor = Colors.purple;
        break;
      case RuleType.interaction:
        typeIcon = Icons.warning;
        typeColor = Colors.red;
        break;
      case RuleType.maxDose:
        typeIcon = Icons.shield;
        typeColor = Colors.deepOrange;
        break;
      case RuleType.conditional:
        typeIcon = Icons.thermostat;
        typeColor = Colors.teal;
        break;
    }

    return Card(
      margin: EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: typeColor.withOpacity(0.2),
          child: Icon(typeIcon, color: typeColor, size: 20),
        ),
        title: Text(
          rule.name,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            decoration: rule.enabled ? null : TextDecoration.lineThrough,
          ),
        ),
        subtitle: Text(
          rule.type.toString().split('.').last,
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        trailing: Switch(
          value: rule.enabled,
          onChanged: (value) async {
            await _rulesService.toggleRule(rule.id, value);
            _loadRules();
          },
          activeColor: Color(0xFFFF8C42),
        ),
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailRow('Pattern', rule.pattern, Icons.pattern),
                SizedBox(height: 8),
                _buildDetailRow(
                  'Azione',
                  rule.action.toString().split('.').last,
                  Icons.play_arrow,
                ),
                if (rule.customMessage != null) ...[
                  SizedBox(height: 8),
                  _buildDetailRow('Messaggio', rule.customMessage!, Icons.message),
                ],
                SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () => _showEditRuleDialog(rule),
                      icon: Icon(Icons.edit, size: 18),
                      label: Text('Modifica'),
                      style: TextButton.styleFrom(
                        foregroundColor: Color(0xFF6B3410),
                      ),
                    ),
                    SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: () => _deleteRule(rule),
                      icon: Icon(Icons.delete, size: 18),
                      label: Text('Elimina'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.red,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: Color(0xFF6B3410)),
        SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700],
                ),
              ),
              SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showAddRuleDialog() {
    _showRuleDialog(null);
  }

  void _showEditRuleDialog(TherapyRule rule) {
    _showRuleDialog(rule);
  }

  void _showRuleDialog(TherapyRule? existingRule) {
    final nameController = TextEditingController(text: existingRule?.name ?? '');
    final patternController = TextEditingController(text: existingRule?.pattern ?? '');
    final messageController = TextEditingController(text: existingRule?.customMessage ?? '');
    
    RuleType selectedType = existingRule?.type ?? RuleType.dosage;
    RuleAction selectedAction = existingRule?.action ?? RuleAction.track;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(existingRule == null ? 'Nuova Regola' : 'Modifica Regola'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'Nome regola',
                      prefixIcon: Icon(Icons.label),
                    ),
                  ),
                  SizedBox(height: 16),
                  TextField(
                    controller: patternController,
                    decoration: InputDecoration(
                      labelText: 'Pattern (regex)',
                      prefixIcon: Icon(Icons.pattern),
                      hintText: r'es. (\d+)\s*mg',
                    ),
                  ),
                  SizedBox(height: 16),
                  DropdownButtonFormField<RuleType>(
                    value: selectedType,
                    decoration: InputDecoration(
                      labelText: 'Tipo',
                      prefixIcon: Icon(Icons.category),
                    ),
                    items: RuleType.values.map((type) {
                      return DropdownMenuItem(
                        value: type,
                        child: Text(type.toString().split('.').last),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setDialogState(() {
                        selectedType = value!;
                      });
                    },
                  ),
                  SizedBox(height: 16),
                  DropdownButtonFormField<RuleAction>(
                    value: selectedAction,
                    decoration: InputDecoration(
                      labelText: 'Azione',
                      prefixIcon: Icon(Icons.play_arrow),
                    ),
                    items: RuleAction.values.map((action) {
                      return DropdownMenuItem(
                        value: action,
                        child: Text(action.toString().split('.').last),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setDialogState(() {
                        selectedAction = value!;
                      });
                    },
                  ),
                  SizedBox(height: 16),
                  TextField(
                    controller: messageController,
                    decoration: InputDecoration(
                      labelText: 'Messaggio personalizzato (opzionale)',
                      prefixIcon: Icon(Icons.message),
                    ),
                    maxLines: 3,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Annulla'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (nameController.text.isEmpty || patternController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Nome e pattern sono obbligatori')),
                    );
                    return;
                  }

                  String id = existingRule?.id ?? 
                      'rule_${DateTime.now().millisecondsSinceEpoch}';

                  TherapyRule newRule = TherapyRule(
                    id: id,
                    name: nameController.text,
                    pattern: patternController.text,
                    type: selectedType,
                    action: selectedAction,
                    enabled: existingRule?.enabled ?? true,
                    customMessage: messageController.text.isEmpty 
                        ? null 
                        : messageController.text,
                  );

                  await _rulesService.saveRule(newRule);
                  Navigator.pop(context);
                  _loadRules();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('✅ Regola salvata'),
                      backgroundColor: Colors.green,
                    ),
                  );
                },
                child: Text('Salva'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _deleteRule(TherapyRule rule) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Elimina Regola'),
        content: Text('Vuoi eliminare la regola "${rule.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _rulesService.deleteRule(rule.id);
              Navigator.pop(context);
              _loadRules();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('🗑️ Regola eliminata'),
                  backgroundColor: Colors.orange,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: Text('Elimina'),
          ),
        ],
      ),
    );
  }

  void _resetToDefaults() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Ripristina Regole Default'),
        content: Text(
          'Questa operazione eliminerà tutte le regole personalizzate e ripristinerà quelle predefinite. Continuare?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _rulesService.resetToDefaults();
              Navigator.pop(context);
              _loadRules();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('✅ Regole ripristinate'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: Text('Ripristina'),
          ),
        ],
      ),
    );
  }
}
