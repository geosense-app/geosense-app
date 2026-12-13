import 'package:material_ui/material_ui.dart';
import 'package:geosense_korelasi/components/bar/upper_navbar.dart';
import 'package:geosense_korelasi/components/radar/context_selection.dart';
import 'package:geosense_korelasi/components/radar/conditions_action.dart';
import 'package:geosense_korelasi/components/radar/hazard_info_card.dart';
import 'package:geosense_korelasi/navigation/alert_navigator.dart';

class Radar extends StatefulWidget {
  const Radar({super.key});

  @override
  State<Radar> createState() => _RadarState();
}

class _RadarState extends State<Radar> {
  // 0 = gempa (termasuk tsunami), 1 = gunung api, 2 = gerakan tanah
  int contextSelected = 0;

  // Target scroll otomatis dari tombol aksi di ContextSelection.
  final GlobalKey _conditionsKey = GlobalKey();

  void _scrollToConditions() {
    final target = _conditionsKey.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOutCubic,
      alignment: 0.02,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: UpperNavbar(),
      backgroundColor: Color(0xEEEEEEEE),

      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // Full-bleed: menempel ke navbar & tepi layar.
              ContextSelection(
                onChanged: (value) => setState(() => contextSelected = value),
                onActionTap: _scrollToConditions,
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    KeyedSubtree(
                      key: _conditionsKey,
                      child: ConditionsAction(
                        contextSelected: contextSelected,
                        onOpenGuardAlert: AlertNavigator.open,
                      ),
                    ),
                    const SizedBox(height: 16),
                    HazardInfoCard(contextSelected: contextSelected),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
