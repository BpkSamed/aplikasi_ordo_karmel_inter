import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'l10n/app_localizations.dart';

class HalamanTambahEpiscopi extends StatefulWidget {
  final Map<String, dynamic>? initialData;

  const HalamanTambahEpiscopi({super.key, this.initialData});

  @override
  State<HalamanTambahEpiscopi> createState() => _HalamanTambahEpiscopiState();
}

class _HalamanTambahEpiscopiState extends State<HalamanTambahEpiscopi> {
  final _supabase = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _dioceseController = TextEditingController();
  final _exEntityController = TextEditingController();
  final _statusController = TextEditingController();
  final _addressDisplayCtrl = TextEditingController(); // Controller untuk textfield alamat

  DateTime? _ordinationDate;
  DateTime? _transferDate;
  int? _selectedAddressId;

  List<dynamic> _addressesList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      // Mengambil data alamat dari tabel master data addresses
      final addressResponse = await _supabase.from('addresses').select('*').order('city', ascending: true);
      _addressesList = addressResponse as List<dynamic>;

      if (widget.initialData != null) {
        _nameController.text = widget.initialData!['name'] ?? '';
        _dioceseController.text = widget.initialData!['diocese'] ?? '';
        _exEntityController.text = widget.initialData!['ex_carmelite_entity'] ?? '';
        _statusController.text = widget.initialData!['status'] ?? '';
        
        _selectedAddressId = widget.initialData!['address_id'];
        if (_selectedAddressId != null && _addressesList.any((a) => a['id'] == _selectedAddressId)) {
          final addr = _addressesList.firstWhere((a) => a['id'] == _selectedAddressId);
          _addressDisplayCtrl.text = "${addr['house_name'] ?? ''} - ${addr['city']}, ${addr['country']}";
        }

        if (widget.initialData!['ordination_date'] != null) {
          _ordinationDate = DateTime.tryParse(widget.initialData!['ordination_date']);
        }
        if (widget.initialData!['transfer_date'] != null) {
          _transferDate = DateTime.tryParse(widget.initialData!['transfer_date']);
        }
      }
    } catch (e) {
      debugPrint("Gagal memuat data: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dioceseController.dispose();
    _exEntityController.dispose();
    _statusController.dispose();
    _addressDisplayCtrl.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal(BuildContext context, bool isOrdination) async {
    final initialDate = isOrdination
        ? (_ordinationDate ?? DateTime.now())
        : (_transferDate ?? DateTime.now());

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.brown,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate != null) {
      setState(() {
        if (isOrdination) {
          _ordinationDate = pickedDate;
        } else {
          _transferDate = pickedDate;
        }
      });
    }
  }

  // ================= POPUP PENCARIAN ALAMAT =================
  Future<void> _tampilkanDialogPencarian({
    required BuildContext context,
    required String judul,
    required List<dynamic> daftarData,
    required String Function(dynamic) buildDisplayText,
    required void Function(Map<String, dynamic>) onPilih,
    required AppLocalizations t,
  }) async {
    String kataKunci = "";

    await showDialog(
      context: context,
      builder: (context) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final double baseWidth = constraints.maxWidth;

            return StatefulBuilder(
              builder: (context, setStateDialog) {
                final hasilFilter = daftarData.where((item) {
                  final nilaiTeks = buildDisplayText(item).toLowerCase();
                  return nilaiTeks.contains(kataKunci.toLowerCase());
                }).toList();

                return AlertDialog(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(baseWidth * 0.04)),
                  title: Text(
                    t.selectItemTitle(judul), 
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: baseWidth * 0.045)
                  ),
                  content: SizedBox(
                    width: double.maxFinite,
                    height: baseWidth * 0.8,
                    child: Column(
                      children: [
                        TextField(
                          decoration: InputDecoration(
                            hintText: t.searchItemHint(judul),
                            hintStyle: TextStyle(fontSize: baseWidth * 0.035),
                            prefixIcon: Icon(Icons.search, color: Colors.brown, size: baseWidth * 0.05),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(baseWidth * 0.025)),
                            contentPadding: EdgeInsets.zero,
                          ),
                          onChanged: (value) {
                            setStateDialog(() {
                              kataKunci = value;
                            });
                          },
                        ),
                        SizedBox(height: baseWidth * 0.03),
                        const Divider(),
                        Expanded(
                          child: hasilFilter.isEmpty
                              ? Center(
                                  child: Text(
                                    t.dataNotFound ?? "Data tidak ditemukan", 
                                    style: TextStyle(color: Colors.grey, fontSize: baseWidth * 0.035)
                                  )
                                )
                              : ListView.builder(
                                  itemCount: hasilFilter.length,
                                  itemBuilder: (context, index) {
                                    final data = hasilFilter[index];
                                    return ListTile(
                                      leading: Icon(Icons.radio_button_unchecked, color: Colors.grey, size: baseWidth * 0.05),
                                      title: Text(buildDisplayText(data), style: TextStyle(fontSize: baseWidth * 0.035)),
                                      onTap: () {
                                        onPilih(data as Map<String, dynamic>);
                                        Navigator.pop(context);
                                      },
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        t.closeButton ?? "Tutup", 
                        style: TextStyle(color: Colors.grey, fontSize: baseWidth * 0.035)
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _simpanData(AppLocalizations t) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final data = {
      'name': _nameController.text.trim(),
      'diocese': _dioceseController.text.trim(),
      'ex_carmelite_entity': _exEntityController.text.trim(),
      'status': _statusController.text.trim(),
      'address_id': _selectedAddressId,
      'ordination_date': _ordinationDate?.toIso8601String().split('T')[0],
      'transfer_date': _transferDate?.toIso8601String().split('T')[0],
    };

    try {
      if (widget.initialData == null) {
        await _supabase.from('episcopi').insert(data);
      } else {
        await _supabase
            .from('episcopi')
            .update(data)
            .eq('id', widget.initialData!['id']);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.saveSuccessMsg ?? "Data Uskup berhasil disimpan.")),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("${t.errorMsg ?? 'Terjadi kesalahan'}: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditMode = widget.initialData != null;
    final t = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditMode ? (t.editEpiscopusPageTitle ?? "Edit Data Uskup") : (t.addEpiscopusBtn ?? "Tambah Uskup Baru")),
        backgroundColor: Colors.brown,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.brown))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: t.fullNameLabel ?? "Nama Lengkap",
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.person),
                      ),
                      validator: (value) =>
                          value!.isEmpty ? (t.validationEmptyName ?? "Nama tidak boleh kosong") : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _dioceseController,
                      decoration: InputDecoration(
                        labelText: t.dioceseLabel ?? "Diocese (Keuskupan)",
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.church),
                      ),
                      validator: (value) =>
                          value!.isEmpty ? (t.validationEmptyDiocese ?? "Diocese tidak boleh kosong") : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _exEntityController,
                      decoration: InputDecoration(
                        labelText: t.exCarmeliteEntityLabel ?? "Provinsi Ordo Asal (Ex Carmelite Entity)",
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.location_city),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _statusController,
                      decoration: InputDecoration(
                        labelText: t.statusLabel ?? "Gelar / Jabatan (Status)",
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.badge),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // ================= MENGGUNAKAN POPUP DIALOG SEPERTI DI DATA NON ANGGOTA =================
                    TextField(
                      controller: _addressDisplayCtrl,
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: t.addressLabel ?? "Alamat (Master Addresses)",
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.home),
                        suffixIcon: const Icon(Icons.arrow_drop_down, color: Colors.brown),
                      ),
                      onTap: () {
                        _tampilkanDialogPencarian(
                          context: context,
                          judul: t.tabAddress ?? "Alamat",
                          daftarData: _addressesList,
                          buildDisplayText: (a) => "${a['house_name'] ?? ''} - ${a['city']}, ${a['country']}",
                          onPilih: (pilihan) {
                            setState(() {
                              _selectedAddressId = pilihan['id'];
                              _addressDisplayCtrl.text = "${pilihan['house_name'] ?? ''} - ${pilihan['city']}, ${pilihan['country']}";
                            });
                          },
                          t: t,
                        );
                      },
                    ),
                    const SizedBox(height: 16),

                    // Pilihan Tanggal Tahbisan
                    ListTile(
                      shape: RoundedRectangleBorder(
                        side: const BorderSide(color: Colors.grey),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      leading: const Icon(Icons.calendar_month),
                      title: Text(
                        _ordinationDate == null
                            ? (t.selectOrdinationDateHint ?? "Pilih Tanggal Tahbisan")
                            : "${t.ordinationDateLabel ?? 'Tanggal Tahbisan'}: ${DateFormat('dd MMM yyyy').format(_ordinationDate!)}",
                      ),
                      trailing: _ordinationDate != null
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () => setState(() => _ordinationDate = null),
                            )
                          : null,
                      onTap: () => _pilihTanggal(context, true),
                    ),
                    const SizedBox(height: 16),

                    // Pilihan Tanggal Pindah
                    ListTile(
                      shape: RoundedRectangleBorder(
                        side: const BorderSide(color: Colors.grey),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      leading: const Icon(Icons.event),
                      title: Text(
                        _transferDate == null
                            ? (t.selectTransferDateHint ?? "Pilih Tanggal Pindah")
                            : "${t.transferDateLabel ?? 'Tanggal Pindah'}: ${DateFormat('dd MMM yyyy').format(_transferDate!)}",
                      ),
                      trailing: _transferDate != null
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () => setState(() => _transferDate = null),
                            )
                          : null,
                      onTap: () => _pilihTanggal(context, false),
                    ),
                    const SizedBox(height: 32),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.brown,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => _simpanData(t),
                        child: Text(t.saveDataBtn ?? "Simpan Data", style: const TextStyle(fontSize: 16)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}