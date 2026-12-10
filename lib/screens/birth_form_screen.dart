import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/indian_cities.dart';
import '../models/kundali_models.dart';

class BirthFormScreen extends StatefulWidget {
  final BirthProfile? initialProfile;

  const BirthFormScreen({super.key, this.initialProfile});

  @override
  State<BirthFormScreen> createState() => _BirthFormScreenState();
}

class _BirthFormScreenState extends State<BirthFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _placeController;
  late TextEditingController _latController;
  late TextEditingController _lonController;
  late TextEditingController _tzController;

  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  String _gender = 'Male';
  bool _manualCoords = false;

  @override
  void initState() {
    super.initState();
    final p = widget.initialProfile;
    _nameController = TextEditingController(text: p?.name ?? '');
    _placeController =
        TextEditingController(text: p?.placeName ?? 'New Delhi, Delhi');
    _latController =
        TextEditingController(text: (p?.latitude ?? 28.6139).toString());
    _lonController =
        TextEditingController(text: (p?.longitude ?? 77.2090).toString());
    _tzController = TextEditingController(
        text: (p?.timezoneOffsetHours ?? 5.5).toString());
    _selectedDate = p?.birthDateTime ?? DateTime(1998, 8, 15);
    _selectedTime = p != null
        ? TimeOfDay(
            hour: p.birthDateTime.hour,
            minute: p.birthDateTime.minute,
          )
        : const TimeOfDay(hour: 10, minute: 30);
    _gender = p?.gender ?? 'Male';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _placeController.dispose();
    _latController.dispose();
    _lonController.dispose();
    _tzController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _pickCity() async {
    final selected = await showModalBottomSheet<IndianCity>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => const _CityPickerSheet(),
    );
    if (selected != null) {
      setState(() {
        _placeController.text = selected.displayName;
        _latController.text = selected.latitude.toString();
        _lonController.text = selected.longitude.toString();
        _tzController.text = selected.timezoneOffsetHours.toString();
      });
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final dt = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
    final profile = BirthProfile(
      id: widget.initialProfile?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      birthDateTime: dt,
      placeName: _placeController.text.trim(),
      latitude: double.parse(_latController.text.trim()),
      longitude: double.parse(_lonController.text.trim()),
      timezoneOffsetHours: double.parse(_tzController.text.trim()),
      gender: _gender,
    );
    Navigator.of(context).pop(profile);
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd MMM yyyy');
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.initialProfile == null ? 'New Janam Kundali' : 'Edit Profile',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                prefixIcon: Icon(Icons.person_outline),
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.words,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Please enter a name' : null,
            ),
            const SizedBox(height: 16),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Male', label: Text('Male'), icon: Icon(Icons.male)),
                ButtonSegment(value: 'Female', label: Text('Female'), icon: Icon(Icons.female)),
                ButtonSegment(value: 'Other', label: Text('Other')),
              ],
              selected: {_gender},
              onSelectionChanged: (s) => setState(() => _gender = s.first),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(8),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Birth Date',
                        prefixIcon: Icon(Icons.calendar_today),
                        border: OutlineInputBorder(),
                      ),
                      child: Text(dateFmt.format(_selectedDate)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: _pickTime,
                    borderRadius: BorderRadius.circular(8),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Birth Time',
                        prefixIcon: Icon(Icons.access_time),
                        border: OutlineInputBorder(),
                      ),
                      child: Text(_selectedTime.format(context)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _pickCity,
              borderRadius: BorderRadius.circular(8),
              child: IgnorePointer(
                child: TextFormField(
                  controller: _placeController,
                  decoration: const InputDecoration(
                    labelText: 'Birth Place (Tap to select city)',
                    prefixIcon: Icon(Icons.location_city),
                    suffixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Please select a place'
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Custom Coordinates / Timezone'),
              subtitle: Text(
                'Lat: ${_latController.text}, Lon: ${_lonController.text}, UTC+${_tzController.text}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              value: _manualCoords,
              onChanged: (v) => setState(() => _manualCoords = v),
            ),
            if (_manualCoords) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _latController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true, signed: true),
                      decoration: const InputDecoration(
                        labelText: 'Latitude',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => double.tryParse(v ?? '') == null
                          ? 'Invalid'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _lonController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true, signed: true),
                      decoration: const InputDecoration(
                        labelText: 'Longitude',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => double.tryParse(v ?? '') == null
                          ? 'Invalid'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _tzController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true, signed: true),
                      decoration: const InputDecoration(
                        labelText: 'UTC Offset',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => double.tryParse(v ?? '') == null
                          ? 'Invalid'
                          : null,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.auto_awesome),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text('Generate Janam Kundali', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CityPickerSheet extends StatefulWidget {
  const _CityPickerSheet();

  @override
  State<_CityPickerSheet> createState() => _CityPickerSheetState();
}

class _CityPickerSheetState extends State<_CityPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = kIndianCities
        .where((c) =>
            c.name.toLowerCase().contains(_query.toLowerCase()) ||
            c.state.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      builder: (ctx, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Search Indian or global city...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: ListView.separated(
              controller: scrollController,
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final city = filtered[i];
                return ListTile(
                  leading: const Icon(Icons.place_outlined),
                  title: Text(city.name),
                  subtitle: Text(
                    '${city.state} • ${city.latitude.toStringAsFixed(2)}°N, ${city.longitude.toStringAsFixed(2)}°E',
                  ),
                  onTap: () => Navigator.of(context).pop(city),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
