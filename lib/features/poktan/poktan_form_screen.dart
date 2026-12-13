import 'package:material_ui/material_ui.dart';

import 'poktan_models.dart';
import 'poktan_repository.dart';

class PoktanFormScreen extends StatefulWidget {
  const PoktanFormScreen({super.key, this.group, this.repository});

  final Poktan? group;
  final PoktanRepository? repository;

  @override
  State<PoktanFormScreen> createState() => _PoktanFormScreenState();
}

class _PoktanFormScreenState extends State<PoktanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final PoktanRepository _repository;
  late final TextEditingController _name;
  late final TextEditingController _hamlet;
  late final TextEditingController _village;
  late final TextEditingController _district;
  late final TextEditingController _regency;
  late final TextEditingController _contactName;
  late final TextEditingController _phone;
  late final TextEditingController _deliveryLocation;
  late final TextEditingController _description;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? PoktanRepository();
    final group = widget.group;
    _name = TextEditingController(text: group?.name ?? '');
    _hamlet = TextEditingController(text: group?.hamlet ?? '');
    _village = TextEditingController(text: group?.village ?? '');
    _district = TextEditingController(text: group?.district ?? '');
    _regency = TextEditingController(text: group?.regency ?? '');
    _contactName = TextEditingController(text: group?.contactName ?? '');
    _phone = TextEditingController(text: group?.phone ?? '');
    _deliveryLocation = TextEditingController(
      text: group?.deliveryLocation ?? '',
    );
    _description = TextEditingController(text: group?.description ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _hamlet.dispose();
    _village.dispose();
    _district.dispose();
    _regency.dispose();
    _contactName.dispose();
    _phone.dispose();
    _deliveryLocation.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final id = await _repository.saveGroup(
        Poktan(
          id: widget.group?.id,
          name: _name.text,
          hamlet: _hamlet.text,
          village: _village.text,
          district: _district.text,
          regency: _regency.text,
          contactName: _contactName.text,
          phone: _phone.text,
          deliveryLocation: _deliveryLocation.text,
          description: _description.text,
        ),
      );
      if (mounted) Navigator.of(context).pop(id);
    } on Exception {
      if (mounted) {
        setState(() => _saving = false);
        _showSaveError();
      }
    } on StateError {
      if (mounted) {
        setState(() => _saving = false);
        _showSaveError();
      }
    }
  }

  void _showSaveError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Kelompok belum tersimpan. Coba lagi.')),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: required ? '$label *' : label,
          alignLabelWithHint: maxLines > 1,
          border: const OutlineInputBorder(),
        ),
        validator: required
            ? (value) => value == null || value.trim().isEmpty
                  ? '$label harus diisi.'
                  : null
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.group != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Ubah kelompok' : 'Tambah kelompok'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: [
              Text(
                'Isi nama kelompok dan informasi yang Bapak ketahui.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 20),
              _field(_name, 'Nama kelompok tani', required: true),
              _field(_hamlet, 'Dusun'),
              _field(_village, 'Desa'),
              _field(_district, 'Kecamatan'),
              _field(_regency, 'Kabupaten'),
              _field(_contactName, 'Nama penanggung jawab'),
              _field(_phone, 'Nomor HP', keyboardType: TextInputType.phone),
              _field(_deliveryLocation, 'Lokasi pengiriman', maxLines: 3),
              _field(_description, 'Keterangan', maxLines: 3),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_saving ? 'Menyimpan…' : 'Simpan kelompok'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
