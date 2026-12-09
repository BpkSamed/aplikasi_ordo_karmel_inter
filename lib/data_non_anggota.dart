import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'l10n/app_localizations.dart';

class HalamanDataNonAnggota extends StatefulWidget {
  final Map<String, dynamic>? initialData;
  final int initialTabIndex;

  const HalamanDataNonAnggota({
    super.key,
    this.initialData,
    this.initialTabIndex = 0,
  });

  @override
  State<HalamanDataNonAnggota> createState() => _HalamanDataNonAnggotaState();
}

class _HalamanDataNonAnggotaState extends State<HalamanDataNonAnggota> with SingleTickerProviderStateMixin {
  final _supabase = Supabase.instance.client;
  late TabController _tabController;

  List<dynamic> _addresses = [];
  List<dynamic> _entities = [];
  List<dynamic> _conventusList = []; 

  int? _editAlamatId;
  int? _editEntitasId;
  int? _editBiaraId;

  // TAB 1: ALAMAT
  final _houseNameCtrl = TextEditingController();
  final _streetCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();
  final _postalCodeCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _faxCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  
  List<String> _selectedFunctions = [];
  final _addressFunctionsDisplayCtrl = TextEditingController();

  // TAB 2: ENTITAS
  final _entityNameCtrl = TextEditingController();
  final _historiaCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();
  String? _selectedCategory;
  final _entityCategoryDisplayCtrl = TextEditingController(); 
  String? _selectedMinistryType;
  int? _selectedAddressForEntity;
  final _entityAddressDisplayCtrl = TextEditingController();
  
  List<int> _selectedConventusIds = [];
  final _entityConventusDisplayCtrl = TextEditingController();

  final List<String> _ministryTypes = [
    'Parishes', 'Elementary School', 'Secondary School', 'Academy',
    'University / Institute', 'Retreat Centers', 'Spirituality Institute',
    'Social Ministries', 'Libraries', 'Hospitals / Clinics'
  ];

  // TAB 3: BIARA (CONVENTUS)
  // Nama Biara sudah dihilangkan sesuai permintaan klien
  int? _selectedParentEntity;
  final _conventusParentDisplayCtrl = TextEditingController();
  int? _selectedAddressForConventus;
  final _conventusAddressDisplayCtrl = TextEditingController();

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this, initialIndex: widget.initialTabIndex);
    _initializeData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _houseNameCtrl.dispose();
    _streetCtrl.dispose();
    _cityCtrl.dispose();
    _countryCtrl.dispose();
    _postalCodeCtrl.dispose();
    _phoneCtrl.dispose();
    _faxCtrl.dispose();
    _emailCtrl.dispose();
    _addressFunctionsDisplayCtrl.dispose();
    _entityNameCtrl.dispose();
    _historiaCtrl.dispose();
    _websiteCtrl.dispose();
    _entityCategoryDisplayCtrl.dispose();
    _entityAddressDisplayCtrl.dispose();
    _entityConventusDisplayCtrl.dispose();
    _conventusParentDisplayCtrl.dispose();
    _conventusAddressDisplayCtrl.dispose();
    super.dispose();
  }

  Future<void> _initializeData() async {
    await _fetchMasterData();

    if (widget.initialData != null) {
      if (widget.initialTabIndex == 0) {
        _editAlamatId = widget.initialData!['id'];
        _houseNameCtrl.text = widget.initialData!['house_name'] ?? '';
        _streetCtrl.text = widget.initialData!['street'] ?? '';
        _cityCtrl.text = widget.initialData!['city'] ?? '';
        _countryCtrl.text = widget.initialData!['country'] ?? '';
        _postalCodeCtrl.text = widget.initialData!['postal_code'] ?? '';
        _phoneCtrl.text = widget.initialData!['telephone'] ?? '';
        _faxCtrl.text = widget.initialData!['faxcimile'] ?? '';
        _emailCtrl.text = widget.initialData!['email'] ?? '';
        
        if (widget.initialData!['functions'] != null) {
          _selectedFunctions = List<String>.from(widget.initialData!['functions']);
          _addressFunctionsDisplayCtrl.text = _selectedFunctions.join(', ');
        }
      } 
      else if (widget.initialTabIndex == 1) {
        _editEntitasId = widget.initialData!['id'];
        _entityNameCtrl.text = widget.initialData!['name'] ?? '';
        _historiaCtrl.text = widget.initialData!['historia'] ?? '';
        _websiteCtrl.text = widget.initialData!['website_url'] ?? '';

        if (widget.initialData!['entity_category'] != null) {
          _selectedCategory = widget.initialData!['entity_category'];
          _entityCategoryDisplayCtrl.text = _selectedCategory!;
        }

        final minType = widget.initialData!['ministry_type'];
        if (_ministryTypes.contains(minType)) _selectedMinistryType = minType;

        final addrId = widget.initialData!['address_id'];
        if (_addresses.any((a) => a['id'] == addrId)) {
          _selectedAddressForEntity = addrId;
          final a = _addresses.firstWhere((a) => a['id'] == addrId);
          _entityAddressDisplayCtrl.text = "${a['house_name'] ?? ''} - ${a['city']}, ${a['country']}";
        }

        if (widget.initialData!['conventus_ids'] != null) {
          _selectedConventusIds = List<int>.from(widget.initialData!['conventus_ids']);
          _entityConventusDisplayCtrl.text = "${_selectedConventusIds.length} terpilih";
        }
      } 
      else if (widget.initialTabIndex == 2) {
        _editBiaraId = widget.initialData!['id'];

        final parentId = widget.initialData!['parent_entity_id'];
        if (_entities.any((e) => e['id'] == parentId)) {
          _selectedParentEntity = parentId;
          final e = _entities.firstWhere((e) => e['id'] == parentId);
          _conventusParentDisplayCtrl.text = "${e['name']} (${e['entity_category']})";
        }

        final addrId = widget.initialData!['address_id'];
        if (_addresses.any((a) => a['id'] == addrId)) {
          _selectedAddressForConventus = addrId;
          final a = _addresses.firstWhere((a) => a['id'] == addrId);
          _conventusAddressDisplayCtrl.text = "${a['house_name'] ?? ''} - ${a['city']}, ${a['country']}";
        }
      }
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _fetchMasterData() async {
    try {
      _addresses = await _supabase.from('addresses').select('id, house_name, city, country').order('id', ascending: false);
      _entities = await _supabase.from('entities').select('id, name, entity_category').order('name', ascending: true);
      // MENGAMBIL DATA RELASI ADDRESS UNTUK RUMAH
      _conventusList = await _supabase.from('conventus').select('id, name, addresses(house_name, city, country)').order('id', ascending: false);
    } catch (e) {
      debugPrint("Error fetch master: $e");
    }
  }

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
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            final hasilFilter = daftarData.where((item) {
              final nilaiTeks = buildDisplayText(item).toLowerCase();
              return nilaiTeks.contains(kataKunci.toLowerCase());
            }).toList();

            return AlertDialog(
              title: Text(judul, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              content: SizedBox(
                width: double.maxFinite,
                height: 350,
                child: Column(
                  children: [
                    TextField(
                      decoration: InputDecoration(
                        hintText: t.searchHint ?? "Cari...",
                        prefixIcon: const Icon(Icons.search, color: Colors.brown),
                        border: const OutlineInputBorder(),
                        contentPadding: EdgeInsets.zero,
                      ),
                      onChanged: (value) => setStateDialog(() => kataKunci = value),
                    ),
                    const SizedBox(height: 10),
                    const Divider(),
                    Expanded(
                      child: hasilFilter.isEmpty
                          ? Center(child: Text(t.dataNotFound ?? "Data tidak ditemukan", style: const TextStyle(color: Colors.grey)))
                          : ListView.builder(
                              itemCount: hasilFilter.length,
                              itemBuilder: (context, index) {
                                final data = hasilFilter[index];
                                return ListTile(
                                  leading: const Icon(Icons.radio_button_unchecked, color: Colors.grey),
                                  title: Text(buildDisplayText(data)),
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
                TextButton(onPressed: () => Navigator.pop(context), child: Text(t.closeButton ?? "Tutup")),
              ],
            );
          },
        );
      },
    );
  }

  // ================= SUBMIT =================
  Future<void> _submitAlamat(AppLocalizations t) async {
    if (_cityCtrl.text.isEmpty || _countryCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.cityCountryRequired ?? "Kota dan Negara wajib!")));
      return;
    }
    setState(() => _isLoading = true);
    final data = {
      'house_name': _houseNameCtrl.text,
      'street': _streetCtrl.text,
      'city': _cityCtrl.text,
      'country': _countryCtrl.text,
      'postal_code': _postalCodeCtrl.text,
      'telephone': _phoneCtrl.text,
      'faxcimile': _faxCtrl.text,
      'email': _emailCtrl.text,
      'functions': _selectedFunctions,
    };
    try {
      if (_editAlamatId != null) {
        await _supabase.from('addresses').update(data).eq('id', _editAlamatId!);
      } else {
        await _supabase.from('addresses').insert(data);
      }
      if (mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitEntitas(AppLocalizations t) async {
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.categoryEntityNameRequired ?? "Kategori wajib!")));
      return;
    }
    if (_entityNameCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.entityNameRequiredLabel ?? "Nama Entitas wajib!")));
      return;
    }
    setState(() => _isLoading = true);
    final data = {
      'entity_category': _selectedCategory,
      'ministry_type': _selectedCategory == 'Ministries' ? _selectedMinistryType : null,
      'name': _entityNameCtrl.text,
      'historia': _historiaCtrl.text,
      'website_url': _websiteCtrl.text,
      'address_id': _selectedAddressForEntity,
      'conventus_ids': _selectedConventusIds,
    };
    try {
      if (_editEntitasId != null) {
        await _supabase.from('entities').update(data).eq('id', _editEntitasId!);
      } else {
        await _supabase.from('entities').insert(data);
      }
      if (mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitBiara(AppLocalizations t) async {
    // Validasi Nama Biara dihapus
    if (_selectedParentEntity == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.parentEntityRequiredLabel ?? "Induk wajib diisi!")));
      return;
    }
    setState(() => _isLoading = true);
    final data = {
      'parent_entity_id': _selectedParentEntity,
      'name': '-', // Otomatis bypass NOT NULL karena field dihilangkan dari form
      'address_id': _selectedAddressForConventus,
    };
    try {
      if (_editBiaraId != null) {
        await _supabase.from('conventus').update(data).eq('id', _editBiaraId!);
      } else {
        await _supabase.from('conventus').insert(data);
      }
      if (mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initialData != null ? (t.editMasterData ?? "Edit") : (t.manageMasterData ?? "Kelola")),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          indicatorColor: Colors.white,
          tabs: [
            Tab(icon: const Icon(Icons.location_on), text: t.tabAddress ?? "Alamat"),
            Tab(icon: const Icon(Icons.domain), text: t.tabEntity ?? "Entitas"),
            Tab(icon: const Icon(Icons.home), text: t.tabMonastery ?? "Biara"), // Monasteries
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.brown))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildTabAlamat(t),
                _buildTabEntitas(t),
                _buildTabBiara(t),
              ],
            ),
    );
  }

  Widget _buildTabAlamat(AppLocalizations t) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: _houseNameCtrl, decoration: InputDecoration(labelText: t.houseNameOptional ?? "Nama Gedung", border: const OutlineInputBorder())),
          const SizedBox(height: 16),
          TextField(
            controller: _addressFunctionsDisplayCtrl,
            readOnly: true,
            decoration: InputDecoration(
              labelText: t.houseFunctions ?? "Fungsi Rumah",
              border: const OutlineInputBorder(),
              suffixIcon: const Icon(Icons.arrow_drop_down, color: Colors.brown),
            ),
            onTap: () async {
              final result = await showDialog<List<String>>(
                context: context,
                builder: (context) => DynamicFunctionDialog(t: t, supabase: _supabase, initialSelections: _selectedFunctions),
              );
              if (result != null) {
                setState(() {
                  _selectedFunctions = result;
                  _addressFunctionsDisplayCtrl.text = result.join(', ');
                });
              }
            },
          ),
          const SizedBox(height: 16),
          TextField(controller: _streetCtrl, decoration: InputDecoration(labelText: t.streetDetailLocation ?? "Jalan", border: const OutlineInputBorder())),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: TextField(controller: _cityCtrl, decoration: InputDecoration(labelText: t.cityRequiredLabel ?? "Kota", border: const OutlineInputBorder()))),
              const SizedBox(width: 16),
              Expanded(child: TextField(controller: _countryCtrl, decoration: InputDecoration(labelText: t.countryRequiredLabel ?? "Negara", border: const OutlineInputBorder()))),
            ],
          ),
          const SizedBox(height: 16),
          TextField(controller: _postalCodeCtrl, decoration: InputDecoration(labelText: t.postalCode ?? "Kode Pos", border: const OutlineInputBorder())),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: TextField(controller: _phoneCtrl, decoration: InputDecoration(labelText: t.telephone ?? "Telepon", border: const OutlineInputBorder()))),
              const SizedBox(width: 16),
              Expanded(child: TextField(controller: _faxCtrl, decoration: InputDecoration(labelText: t.faxNumber ?? "Fax", border: const OutlineInputBorder()))),
            ],
          ),
          const SizedBox(height: 16),
          TextField(controller: _emailCtrl, decoration: InputDecoration(labelText: t.officialEmail ?? "Email", border: const OutlineInputBorder())),
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.brown, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: () => _submitAlamat(t),
            child: Text(t.saveAddressBtn ?? "SIMPAN", style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildTabEntitas(AppLocalizations t) {
    bool showConventus = _selectedCategory == 'Provincia' || _selectedCategory == 'Commissariatus Generalis' || _selectedCategory == 'Delegatio Generalis';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _entityCategoryDisplayCtrl,
            readOnly: true,
            decoration: InputDecoration(
              labelText: t.entityCategoryRequiredLabel ?? "Kategori",
              border: const OutlineInputBorder(),
              suffixIcon: const Icon(Icons.arrow_drop_down, color: Colors.brown),
            ),
            onTap: () async {
              final result = await showDialog<String>(
                context: context,
                builder: (context) => SelectCategoryDialog(t: t, supabase: _supabase),
              );
              if (result != null) {
                setState(() {
                  _selectedCategory = result;
                  _entityCategoryDisplayCtrl.text = result;
                  _selectedConventusIds.clear();
                  _entityConventusDisplayCtrl.clear();
                });
              }
            },
          ),
          const SizedBox(height: 16),
          if (_selectedCategory == 'Ministries')
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: DropdownButtonFormField<String>(
                value: _selectedMinistryType,
                decoration: InputDecoration(labelText: t.ministryTypeRequiredLabel ?? "Tipe Karya", border: const OutlineInputBorder()),
                items: _ministryTypes.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                onChanged: (val) => setState(() => _selectedMinistryType = val),
              ),
            ),
          
          TextField(controller: _entityNameCtrl, decoration: InputDecoration(labelText: t.entityNameRequiredLabel ?? "Nama Entitas", border: const OutlineInputBorder())),
          const SizedBox(height: 16),

          TextField(controller: _historiaCtrl, maxLines: 3, decoration: InputDecoration(labelText: t.historyDescription ?? "Sejarah", border: const OutlineInputBorder())),
          const SizedBox(height: 16),
          TextField(controller: _websiteCtrl, decoration: InputDecoration(labelText: t.websiteLink ?? "Tautan", border: const OutlineInputBorder())),
          const SizedBox(height: 16),
          
          TextField(
            controller: _entityAddressDisplayCtrl,
            readOnly: true,
            decoration: InputDecoration(
              labelText: t.selectHeadquartersAddress ?? "Pilih Alamat Pusat",
              border: const OutlineInputBorder(),
              suffixIcon: const Icon(Icons.arrow_drop_down, color: Colors.brown),
            ),
            onTap: () {
              _tampilkanDialogPencarian(
                context: context,
                judul: t.selectHeadquartersAddress ?? "Alamat Pusat",
                daftarData: _addresses,
                buildDisplayText: (a) => "${a['house_name'] ?? ''} - ${a['city']}, ${a['country']}",
                onPilih: (pilihan) {
                  setState(() {
                    _selectedAddressForEntity = pilihan['id'];
                    _entityAddressDisplayCtrl.text = "${pilihan['house_name'] ?? ''} - ${pilihan['city']}, ${pilihan['country']}";
                  });
                },
                t: t,
              );
            },
          ),
          const SizedBox(height: 16),

          if (showConventus)
            TextField(
              controller: _entityConventusDisplayCtrl,
              readOnly: true,
              decoration: InputDecoration(
                labelText: t.houses ?? "Rumah-rumah (Conventus)",
                border: const OutlineInputBorder(),
                suffixIcon: const Icon(Icons.arrow_drop_down, color: Colors.brown),
              ),
              onTap: () async {
                final result = await showDialog<List<int>>(
                  context: context,
                  builder: (context) => MultiSelectConventusDialog(
                    t: t, 
                    conventusList: _conventusList, 
                    initialSelections: _selectedConventusIds
                  ),
                );
                if (result != null) {
                  setState(() {
                    _selectedConventusIds = result;
                    _entityConventusDisplayCtrl.text = "${result.length} ${t.housesSelected ?? 'terpilih'}";
                  });
                }
              },
            ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.brown, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: () => _submitEntitas(t),
            child: Text(t.saveEntityBtn ?? "SIMPAN", style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // --- UI BIARA (MONASTERIES TAB) ---
  Widget _buildTabBiara(AppLocalizations t) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _conventusParentDisplayCtrl,
            readOnly: true,
            decoration: InputDecoration(
              labelText: t.parentEntityRequiredLabel ?? "Induk Provinsi (Wajib)",
              border: const OutlineInputBorder(),
              suffixIcon: const Icon(Icons.arrow_drop_down, color: Colors.brown),
            ),
            onTap: () {
              _tampilkanDialogPencarian(
                context: context,
                judul: t.parentInduk ?? "Induk Entitas",
                daftarData: _entities,
                buildDisplayText: (e) => "${e['name']} (${e['entity_category']})",
                onPilih: (pilihan) {
                  setState(() {
                    _selectedParentEntity = pilihan['id'];
                    _conventusParentDisplayCtrl.text = "${pilihan['name']} (${pilihan['entity_category']})";
                  });
                },
                t: t,
              );
            },
          ),
          const SizedBox(height: 16),
          // NAMA BIARA DIHILANGKAN DI SINI
          
          TextField(
            controller: _conventusAddressDisplayCtrl,
            readOnly: true,
            decoration: InputDecoration(labelText: t.selectConventusAddress ?? "Pilih Alamat Biara", border: const OutlineInputBorder(), suffixIcon: const Icon(Icons.arrow_drop_down, color: Colors.brown)),
            onTap: () {
              _tampilkanDialogPencarian(
                context: context,
                judul: t.tabMonastery ?? "Alamat Biara",
                daftarData: _addresses,
                buildDisplayText: (a) => "${a['house_name'] ?? ''} - ${a['city']}, ${a['country']}",
                onPilih: (pilihan) {
                  setState(() {
                    _selectedAddressForConventus = pilihan['id'];
                    _conventusAddressDisplayCtrl.text = "${pilihan['house_name'] ?? ''} - ${pilihan['city']}, ${pilihan['country']}";
                  });
                },
                t: t,
              );
            },
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.brown, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: () => _submitBiara(t),
            child: Text(t.saveConventusBtn ?? "SIMPAN", style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

// ====================================================================
// WIDGET 1: POP-UP KATEGORI ENTITAS
// ====================================================================
class SelectCategoryDialog extends StatefulWidget {
  final AppLocalizations t;
  final SupabaseClient supabase;

  const SelectCategoryDialog({super.key, required this.t, required this.supabase});

  @override
  State<SelectCategoryDialog> createState() => _SelectCategoryDialogState();
}

class _SelectCategoryDialogState extends State<SelectCategoryDialog> {
  List<dynamic> _categories = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    final res = await widget.supabase.from('master_entity_categories').select().order('name', ascending: true);
    if(mounted) {
      setState(() {
        _categories = res;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.t.manageCategories ?? "Pilih Kategori Entitas"),
      content: SizedBox(
        width: double.maxFinite,
        height: 300,
        child: _isLoading 
            ? const Center(child: CircularProgressIndicator()) 
            : ListView.builder(
                itemCount: _categories.length,
                itemBuilder: (context, index) {
                  final cat = _categories[index];
                  return ListTile(
                    leading: const Icon(Icons.radio_button_unchecked, color: Colors.grey),
                    title: Text(cat['name']),
                    onTap: () => Navigator.pop(context, cat['name']), 
                  );
                },
              ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(widget.t.closeButton ?? "Tutup"))
      ],
    );
  }
}

// ====================================================================
// WIDGET 2: POP-UP FUNGSI RUMAH DI ALAMAT
// ====================================================================
class DynamicFunctionDialog extends StatefulWidget {
  final AppLocalizations t;
  final SupabaseClient supabase;
  final List<String> initialSelections;

  const DynamicFunctionDialog({super.key, required this.t, required this.supabase, required this.initialSelections});

  @override
  State<DynamicFunctionDialog> createState() => _DynamicFunctionDialogState();
}

class _DynamicFunctionDialogState extends State<DynamicFunctionDialog> {
  List<dynamic> _functions = [];
  late List<String> _selectedCodes;
  bool _isLoading = true;
  
  final _codeCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  int? _editingId;

  @override
  void initState() {
    super.initState();
    _selectedCodes = List.from(widget.initialSelections);
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    final res = await widget.supabase.from('master_conventus_functions').select().order('code', ascending: true);
    if(mounted) {
      setState(() {
        _functions = res;
        _isLoading = false;
      });
    }
  }

  Future<void> _saveFunction() async {
    if (_codeCtrl.text.trim().isEmpty || _descCtrl.text.trim().isEmpty) return;
    try {
      final data = {'code': _codeCtrl.text.trim(), 'description': _descCtrl.text.trim()};
      if (_editingId != null) {
        await widget.supabase.from('master_conventus_functions').update(data).eq('id', _editingId!);
      } else {
        await widget.supabase.from('master_conventus_functions').insert(data);
      }
      _codeCtrl.clear();
      _descCtrl.clear();
      _editingId = null;
      await _fetchData();
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> _deleteFunction(int id) async {
    try {
      await widget.supabase.from('master_conventus_functions').delete().eq('id', id);
      await _fetchData();
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.t.houseFunctions ?? "Kelola Fungsi Rumah"),
      content: SizedBox(
        width: double.maxFinite,
        height: 400,
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  flex: 1,
                  child: TextField(controller: _codeCtrl, decoration: InputDecoration(hintText: widget.t.shortAbbreviation ?? "Singkat", border: const OutlineInputBorder())),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: TextField(controller: _descCtrl, decoration: InputDecoration(hintText: widget.t.longDescription ?? "Panjang", border: const OutlineInputBorder())),
                ),
                IconButton(
                  icon: Icon(_editingId == null ? Icons.add : Icons.check, color: Colors.brown),
                  onPressed: _saveFunction,
                )
              ],
            ),
            const Divider(),
            Expanded(
              child: _isLoading 
                ? const Center(child: CircularProgressIndicator()) 
                : ListView.builder(
                    itemCount: _functions.length,
                    itemBuilder: (context, index) {
                      final func = _functions[index];
                      final code = func['code'];
                      final isChecked = _selectedCodes.contains(code);

                      return CheckboxListTile(
                        controlAffinity: ListTileControlAffinity.leading,
                        value: isChecked,
                        onChanged: (bool? value) {
                          setState(() {
                            if (value == true) _selectedCodes.add(code);
                            else _selectedCodes.remove(code);
                          });
                        },
                        title: Text("$code : ${func['description']}"),
                        secondary: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(icon: const Icon(Icons.edit, size: 20, color: Colors.blue), onPressed: () {
                              setState(() {
                                _editingId = func['id'];
                                _codeCtrl.text = code;
                                _descCtrl.text = func['description'];
                              });
                            }),
                            IconButton(icon: const Icon(Icons.delete, size: 20, color: Colors.red), onPressed: () => _deleteFunction(func['id'])),
                          ],
                        ),
                      );
                    },
                  ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(widget.t.cancelButton ?? "Batal")),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.brown, foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(context, _selectedCodes), 
          child: Text(widget.t.saveSelection ?? "Simpan")
        )
      ],
    );
  }
}

// ====================================================================
// WIDGET 3: POP-UP PILIH RUMAH (MUNCUL DENGAN ALAMAT)
// ====================================================================
class MultiSelectConventusDialog extends StatefulWidget {
  final AppLocalizations t;
  final List<dynamic> conventusList;
  final List<int> initialSelections;

  const MultiSelectConventusDialog({super.key, required this.t, required this.conventusList, required this.initialSelections});

  @override
  State<MultiSelectConventusDialog> createState() => _MultiSelectConventusDialogState();
}

class _MultiSelectConventusDialogState extends State<MultiSelectConventusDialog> {
  late List<int> _selectedIds;
  String _kataKunci = "";

  @override
  void initState() {
    super.initState();
    _selectedIds = List.from(widget.initialSelections);
  }

  @override
  Widget build(BuildContext context) {
    final hasilFilter = widget.conventusList.where((item) {
      final nama = (item['name'] ?? "").toString().toLowerCase();
      
      // Ambil data alamat dari relasi
      final addr = item['addresses'];
      final String kota = addr != null && addr['city'] != null ? addr['city'].toString().toLowerCase() : "";
      
      return nama.contains(_kataKunci.toLowerCase()) || kota.contains(_kataKunci.toLowerCase());
    }).toList();

    return AlertDialog(
      title: Text(widget.t.selectHouses ?? "Pilih Rumah"),
      content: SizedBox(
        width: double.maxFinite,
        height: 400,
        child: Column(
          children: [
            TextField(
              decoration: InputDecoration(
                hintText: widget.t.searchHouseHint ?? "Cari nama biara/rumah...",
                prefixIcon: const Icon(Icons.search, color: Colors.brown),
                border: const OutlineInputBorder(),
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (value) => setState(() => _kataKunci = value),
            ),
            const SizedBox(height: 10),
            const Divider(),
            Expanded(
              child: hasilFilter.isEmpty
                  ? Center(child: Text(widget.t.dataNotFound ?? "Data tidak ditemukan", style: const TextStyle(color: Colors.grey)))
                  : ListView.builder(
                      itemCount: hasilFilter.length,
                      itemBuilder: (context, index) {
                        final conventus = hasilFilter[index];
                        final id = conventus['id'] as int;
                        final isChecked = _selectedIds.contains(id);
                        
                        // Menampilkan data alamat sebagai referensi tambahan
                        final addr = conventus['addresses'];
                        final hasAddress = addr != null;
                        final displayCity = hasAddress ? "${addr['city'] ?? ''}, ${addr['country'] ?? ''}" : "";
                        
                        // Jika nama biara "-", gunakan kota sebagai nama utama
                        final isNoName = conventus['name'] == '-';
                        final mainTitle = isNoName 
                                ? (displayCity.isNotEmpty ? displayCity : (widget.t.noName ?? "Tanpa Nama")) 
                                : conventus['name'];

                        return CheckboxListTile(
                          controlAffinity: ListTileControlAffinity.leading,
                          value: isChecked,
                          onChanged: (bool? value) {
                            setState(() {
                              if (value == true) _selectedIds.add(id);
                              else _selectedIds.remove(id);
                            });
                          },
                          title: Text(mainTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: hasAddress && !isNoName
                              ? Text("${addr['house_name'] ?? ''} - $displayCity", style: const TextStyle(fontSize: 12)) 
                              : null,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(widget.t.cancelButton ?? "Batal")),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.brown, foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(context, _selectedIds), 
          child: Text(widget.t.saveSelection ?? "Simpan")
        )
      ],
    );
  }
}