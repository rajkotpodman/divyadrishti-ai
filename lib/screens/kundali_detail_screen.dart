import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/vedic_constants.dart';
import '../models/agent_models.dart';
import '../models/kundali_models.dart';
import '../widgets/kundali_chart_widget.dart';

class KundaliDetailView extends StatefulWidget {
  final KundaliChartData chartData;
  final AppLanguage language;

  const KundaliDetailView({
    super.key,
    required this.chartData,
    this.language = AppLanguage.hiIN,
  });

  @override
  State<KundaliDetailView> createState() => _KundaliDetailViewState();
}

class _KundaliDetailViewState extends State<KundaliDetailView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  ChartStyle _chartStyle = ChartStyle.northIndian;
  ChartDivision _division = ChartDivision.lagnaD1;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          child: TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: widget.language == AppLanguage.hiIN
                ? const [
                    Tab(text: 'कुंडली व पंचांग'),
                    Tab(text: 'ग्रह स्थिति'),
                    Tab(text: 'विंशोत्तरी दशा'),
                    Tab(text: 'योग व दोष'),
                  ]
                : widget.language == AppLanguage.guIN
                    ? const [
                        Tab(text: 'કુંડળી અને પંચાંગ'),
                        Tab(text: 'ગ્રહ સ્થિતિ'),
                        Tab(text: 'વિંશોત્તરી દશા'),
                        Tab(text: 'યોગ અને દોષ'),
                      ]
                    : const [
                        Tab(text: 'Chart & Panchang'),
                        Tab(text: 'Graha (Planets)'),
                        Tab(text: 'Vimshottari Dasha'),
                        Tab(text: 'Yogas & Doshas'),
                      ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildChartAndPanchangTab(context),
              _buildPlanetsTab(context),
              _buildDashaTab(context),
              _buildYogasTab(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildChartAndPanchangTab(BuildContext context) {
    final c = widget.chartData;
    final lagnaRashi = kRashis[c.ascendantRashiIndex];
    final moonRashi = kRashis[c.moonRashiIndex];
    final moonNak = kNakshatras[c.moonNakshatraIndex];
    final dtFmt = DateFormat('dd MMM yyyy, hh:mm a');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.profile.name,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${dtFmt.format(c.profile.birthDateTime)} • ${c.profile.placeName}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const Divider(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _InfoChip(label: 'Lagna', value: '${lagnaRashi.sanskrit} (${lagnaRashi.english})'),
                    _InfoChip(label: 'Moon Rashi', value: moonRashi.sanskrit),
                    _InfoChip(
                      label: 'Nakshatra',
                      value: '${moonNak.name} (Pada ${c.moonNakshatraPada})',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: SegmentedButton<ChartDivision>(
                segments: const [
                  ButtonSegment(value: ChartDivision.lagnaD1, label: Text('Lagna')),
                  ButtonSegment(value: ChartDivision.navamshaD9, label: Text('D-9')),
                  ButtonSegment(value: ChartDivision.chandra, label: Text('Moon')),
                ],
                selected: {_division},
                onSelectionChanged: (s) => setState(() => _division = s.first),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ChoiceChip(
              label: const Text('North Indian'),
              selected: _chartStyle == ChartStyle.northIndian,
              onSelected: (_) =>
                  setState(() => _chartStyle = ChartStyle.northIndian),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('South Indian'),
              selected: _chartStyle == ChartStyle.southIndian,
              onSelected: (_) =>
                  setState(() => _chartStyle = ChartStyle.southIndian),
            ),
          ],
        ),
        const SizedBox(height: 12),
        KundaliChartWidget(
          chartData: c,
          style: _chartStyle,
          division: _division,
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Janma Panchang',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                _PanchangRow('Vaar (Day)', c.panchang.vaar),
                _PanchangRow('Paksha', c.panchang.paksha),
                _PanchangRow('Tithi', c.panchang.tithi),
                _PanchangRow('Nakshatra', '${c.panchang.nakshatra} (Pada ${c.panchang.nakshatraPada})'),
                _PanchangRow('Yoga', c.panchang.yoga),
                _PanchangRow('Karana', c.panchang.karana),
                _PanchangRow(
                  'Lahiri Ayanamsa',
                  '${c.panchang.ayanamsa.toStringAsFixed(4)}°',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPlanetsTab(BuildContext context) {
    final planets = widget.chartData.planets;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: planets.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (ctx, i) {
        final p = planets[i];
        final rashi = kRashis[p.rashiIndex];
        final nak = kNakshatras[p.nakshatraIndex];
        final navRashi = kRashis[p.navamshaRashiIndex];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Text(
                p.shortCode,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            title: Row(
              children: [
                Text(
                  '${p.name} (${p.sanskritName})',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (p.isRetrograde) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade100,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'Vakri (R)',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.brown),
                    ),
                  ),
                ],
              ],
            ),
            subtitle: Text(
              'House ${p.houseNumber} • ${rashi.sanskrit} ${p.formattedDegree}\n'
              'Nakshatra: ${nak.name} (P${p.nakshatraPada}) • D-9: ${navRashi.sanskrit}',
            ),
            isThreeLine: true,
            trailing: _DignityBadge(dignity: p.dignity),
          ),
        );
      },
    );
  }

  Widget _buildDashaTab(BuildContext context) {
    final now = DateTime.now();
    final dashas = widget.chartData.mahadashas;
    final dateFmt = DateFormat('dd MMM yyyy');

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: dashas.length,
      itemBuilder: (ctx, i) {
        final maha = dashas[i];
        final isActive = maha.isActiveAt(now);
        return Card(
          color: isActive
              ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.45)
              : null,
          margin: const EdgeInsets.only(bottom: 10),
          child: ExpansionTile(
            initiallyExpanded: isActive,
            leading: Icon(
              isActive ? Icons.radio_button_checked : Icons.timelapse,
              color: isActive ? Theme.of(context).colorScheme.primary : null,
            ),
            title: Text(
              '${maha.lord} Mahadasha (${maha.durationYears.toStringAsFixed(1)} yrs)',
              style: TextStyle(
                fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
              ),
            ),
            subtitle: Text(
              '${dateFmt.format(maha.startDate)} → ${dateFmt.format(maha.endDate)}'
              '${isActive ? '  •  ACTIVE' : ''}',
            ),
            children: maha.antardashas.map((antar) {
              final antarActive = antar.isActiveAt(now);
              return ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                title: Text(
                  '${maha.lord} – ${antar.lord}',
                  style: TextStyle(
                    fontWeight: antarActive ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                subtitle: Text(
                  '${dateFmt.format(antar.startDate)} → ${dateFmt.format(antar.endDate)}',
                ),
                trailing: antarActive
                    ? const Chip(
                        label: Text('Current', style: TextStyle(fontSize: 11)),
                        visualDensity: VisualDensity.compact,
                      )
                    : null,
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildYogasTab(BuildContext context) {
    final items = widget.chartData.yogasAndDoshas;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        final item = items[i];
        final Color badgeColor;
        final IconData icon;
        if (!item.isPresent) {
          badgeColor = Colors.grey;
          icon = item.category == 'Dosha' ? Icons.check_circle_outline : Icons.info_outline;
        } else if (item.isBenefic) {
          badgeColor = Colors.green;
          icon = Icons.auto_awesome;
        } else {
          badgeColor = Colors.deepOrange;
          icon = Icons.warning_amber_rounded;
        }

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: badgeColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                    Chip(
                      label: Text(
                        item.isPresent ? 'Present' : 'Absent',
                        style: const TextStyle(fontSize: 11),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  item.summary,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  item.details,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final String value;
  const _InfoChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSecondaryContainer,
        ),
      ),
    );
  }
}

class _PanchangRow extends StatelessWidget {
  final String label;
  final String value;
  const _PanchangRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.black54)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _DignityBadge extends StatelessWidget {
  final String dignity;
  const _DignityBadge({required this.dignity});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    switch (dignity) {
      case 'Exalted':
        bg = Colors.green.shade100;
        fg = Colors.green.shade900;
        break;
      case 'Own Sign':
        bg = Colors.teal.shade100;
        fg = Colors.teal.shade900;
        break;
      case 'Debilitated':
        bg = Colors.red.shade100;
        fg = Colors.red.shade900;
        break;
      case 'Friendly':
        bg = Colors.blue.shade100;
        fg = Colors.blue.shade900;
        break;
      case 'Enemy':
        bg = Colors.orange.shade100;
        fg = Colors.orange.shade900;
        break;
      default:
        bg = Colors.grey.shade200;
        fg = Colors.grey.shade800;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        dignity,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }
}
