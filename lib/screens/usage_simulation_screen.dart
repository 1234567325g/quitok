// lib/screens/usage_simulation_screen.dart
// Adaptador de compatibilidad: reusa la nueva SimulationScreen.

import 'package:flutter/material.dart';
import 'simulation_screen.dart';

/// Si en el proyecto se usaba `UsageSimulationScreen`, mantenemos el nombre.
class UsageSimulationScreen extends StatelessWidget {
  const UsageSimulationScreen({super.key});

  @override
  Widget build(BuildContext context) => const SimulationScreen();
}

/// Si en algún sitio quedó el nombre más corto `UsageSimulation`,
/// lo mantenemos también como alias.
class UsageSimulation extends StatelessWidget {
  const UsageSimulation({super.key});

  @override
  Widget build(BuildContext context) => const SimulationScreen();
}
