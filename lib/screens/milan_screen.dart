import 'package:flutter/material.dart';
import '../engine/kundali_engine.dart';
import '../models/kundali_models.dart';

class MilanScreen extends StatefulWidget {
  final List<BirthProfile> profiles;
  final VoidCallback onAddProfileRequested;

  const MilanScreen({
    super.key,
    required this.profiles,
    required this.onAddProfileRequested,
  });

  @override
  State<MilanScreen> createState() => _MilanScreenState();
}

class _MilanScreenState extends State<MilanScreen> {
  String? _boyId;
  String? _girlId;

  @override
  void didUpdateWidget(covariant MilanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncSelections();
  }

  @override
  void initState() {
    super.initState();
    _syncSelections();
  }

  void _syncSelections() {
    if (widget.profiles.isEmpty) {
      _boyId = null;
      _girlId = null;
      return;
    }
    if (_boyId == null || !widget.profiles.any((p) => p.id == _boyId)) {
      _boyId = widget.profiles.first.id;
    }
    if (_girlId == null || !widget.profiles.any((p) => p.id == _girlId)) {
      _girlId = widget.profiles.length > 1
          ? widget.profiles[1].id
          : widget.profiles.first.id;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.profiles.length < 2) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.favorite_outline, size: 64, color: Colors.deepOrange),
              const SizedBox(height: 16),
              Text(
                'Ashtakoota Gun Milan',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Add at least 2 birth profiles (Boy & Girl) to calculate 36-point Kundali compatibility.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: widget.onAddProfileRequested,
                icon: const Icon(Icons.person_add),
                label: const Text('Add Birth Profile'),
              ),
            ],
          ),
        ),
      );
    }

    final boyProfile = widget.profiles.firstWhere((p) => p.id == _boyId);
    final girlProfile = widget.profiles.firstWhere((p) => p.id == _girlId);

    final boyChart = KundaliEngine.calculate(boyProfile);
    final girlChart = KundaliEngine.calculate(girlProfile);
    final result = KundaliEngine.calculateAshtakoota(boyChart, girlChart);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _boyId,
                decoration: const InputDecoration(
                  labelText: 'Boy (Var)',
                  border: OutlineInputBorder(),
                ),
                items: widget.profiles
                    .map((p) => DropdownMenuItem(
                          value: p.id,
                          child: Text(p.name, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _boyId = v),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _girlId,
                decoration: const InputDecoration(
                  labelText: 'Girl (Vadhu)',
                  border: OutlineInputBorder(),
                ),
                items: widget.profiles
                    .map((p) => DropdownMenuItem(
                          value: p.id,
                          child: Text(p.name, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _girlId = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.55),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  '${result.totalObtained.toStringAsFixed(1)} / 36',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  result.verdict,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: (result.totalObtained / 36.0).clamp(0.0, 1.0),
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(5),
                ),
                const SizedBox(height: 12),
                Text(
                  result.manglikRemark,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Ashtakoota Breakdown',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        ...result.kootas.map(
          (k) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(
                '${k.name} (${k.obtained.toStringAsFixed(1)} / ${k.maximum.toInt()})',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${k.sanskritDescription}\nBoy: ${k.boyValue} • Girl: ${k.girlValue} • ${k.remark}',
              ),
              isThreeLine: true,
              trailing: Icon(
                k.obtained >= k.maximum * 0.5
                    ? Icons.check_circle
                    : Icons.warning_amber_rounded,
                color: k.obtained >= k.maximum * 0.5 ? Colors.green : Colors.orange,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
