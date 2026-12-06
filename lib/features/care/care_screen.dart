import 'package:flutter/material.dart';
import 'views/malattie_view.dart';
import 'views/medicinali_view.dart';
import 'views/rules_view.dart';

enum CareSection { malattie, medicinali, regole }

/// Area unificata Cure: Malattie, Medicinali e Regole terapia.
class CareScreen extends StatefulWidget {
  final CareSection initialSection;

  const CareScreen({super.key, this.initialSection = CareSection.malattie});

  @override
  State<CareScreen> createState() => _CareScreenState();
}

class _CareScreenState extends State<CareScreen> {
  late CareSection _section = widget.initialSection;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<CareSection>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: CareSection.malattie,
                  label: Text('Malattie'),
                  icon: Icon(Icons.healing_outlined, size: 17),
                ),
                ButtonSegment(
                  value: CareSection.medicinali,
                  label: Text('Medicinali'),
                  icon: Icon(Icons.medication_outlined, size: 17),
                ),
                ButtonSegment(
                  value: CareSection.regole,
                  label: Text('Regole'),
                  icon: Icon(Icons.rule_outlined, size: 17),
                ),
              ],
              selected: {_section},
              onSelectionChanged: (sel) => setState(() => _section = sel.first),
            ),
          ),
        ),
        Expanded(
          child: switch (_section) {
            CareSection.malattie => const MalattieView(),
            CareSection.medicinali => const MedicinaliView(),
            CareSection.regole => const RulesView(),
          },
        ),
      ],
    );
  }
}
