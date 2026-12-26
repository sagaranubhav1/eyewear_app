import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/optical_math.dart';
import '../../../domain/entities/prescription.dart';
import '../../widgets/ui_kit.dart';

class ToolsScreen extends StatefulWidget {
  const ToolsScreen({super.key});

  @override
  State<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends State<ToolsScreen> {
  final sph = TextEditingController(text: '-2.25');
  final cyl = TextEditingController(text: '-0.75');
  final axis = TextEditingController(text: '180');
  final vertexFrom = TextEditingController(text: '12');
  final vertexTo = TextEditingController(text: '14');
  final decentration = TextEditingController(text: '2');
  final ed = TextEditingController(text: '54');

  @override
  Widget build(BuildContext context) {
    final rx = EyeRx(
      sphere: double.tryParse(sph.text) ?? 0,
      cylinder: double.tryParse(cyl.text) ?? 0,
      axis: int.tryParse(axis.text) ?? 0,
    );
    final transposed = OpticalMath.transpose(rx);
    final se = OpticalMath.sphericalEquivalent(rx);
    final vertex = OpticalMath.vertexCorrect(
      power: rx.sphere,
      fromMm: double.tryParse(vertexFrom.text) ?? 12,
      toMm: double.tryParse(vertexTo.text) ?? 12,
    );
    final prism = OpticalMath.prentice(
      decentrationMm: double.tryParse(decentration.text) ?? 0,
      power: rx.sphere,
    );
    final blank = OpticalMath.minimumBlankSize(
      effectiveDiameter: double.tryParse(ed.text) ?? 0,
      decentrationMm: double.tryParse(decentration.text) ?? 0,
    );

    return ListView(
      children: [
        PageHeader(
          title: 'Optical tools',
          subtitle: 'Transposition, spherical equivalent, vertex, Prentice and blank size.',
          actions: [
            FilledButton(
              onPressed: () => context.go('/face-size'),
              child: const Text('Face size scan'),
            ),
          ],
        ),
        SectionCard(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: TextField(controller: sph, decoration: const InputDecoration(labelText: 'SPH'), onChanged: (_) => setState(() {}))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: cyl, decoration: const InputDecoration(labelText: 'CYL'), onChanged: (_) => setState(() {}))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: axis, decoration: const InputDecoration(labelText: 'AXIS'), onChanged: (_) => setState(() {}))),
                ],
              ),
              const SizedBox(height: 16),
              _result('Transposed', transposed.compact),
              _result('Spherical equivalent', se.toStringAsFixed(2)),
              const Divider(),
              Row(
                children: [
                  Expanded(child: TextField(controller: vertexFrom, decoration: const InputDecoration(labelText: 'Refraction vertex mm'), onChanged: (_) => setState(() {}))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: vertexTo, decoration: const InputDecoration(labelText: 'As-worn vertex mm'), onChanged: (_) => setState(() {}))),
                ],
              ),
              _result('Vertex-corrected sphere', vertex.toStringAsFixed(2)),
              if (OpticalMath.needsVertexCorrection(rx))
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'High power: confirm vertex before ordering.',
                    style: AppTypography.instance.body.copyWith(color: AppColors.warning),
                  ),
                ),
              const Divider(),
              Row(
                children: [
                  Expanded(child: TextField(controller: decentration, decoration: const InputDecoration(labelText: 'Decentration mm'), onChanged: (_) => setState(() {}))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: ed, decoration: const InputDecoration(labelText: 'ED mm'), onChanged: (_) => setState(() {}))),
                ],
              ),
              _result('Prentice prism', '${prism.toStringAsFixed(2)} Δ'),
              _result('Minimum blank', '${blank.toStringAsFixed(1)} mm'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _result(String label, String value) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: Text(value, style: AppTypography.instance.title),
    );
  }
}
