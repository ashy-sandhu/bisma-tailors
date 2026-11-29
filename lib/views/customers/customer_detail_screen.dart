import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/app_colors.dart';
import '../../models/customer_model.dart';
import '../../models/measurement_model.dart';
import '../../providers/customer_provider.dart';
import '../orders/new_order_wizard_screen.dart';

class CustomerDetailScreen extends StatefulWidget {
  final CustomerModel customer;

  const CustomerDetailScreen({super.key, required this.customer});

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  late CustomerModel _currentCustomer;
  MeasurementModel? _measurement;
  bool _isLoading = true;

  final _lambaaiCtrl = TextEditingController();
  final _baazuCtrl = TextEditingController();
  final _teraCtrl = TextEditingController();
  final _collarSizeCtrl = TextEditingController();
  final _chaatiCtrl = TextEditingController();
  final _kamarCtrl = TextEditingController();
  final _ghaerCtrl = TextEditingController();
  final _shalwarLengthCtrl = TextEditingController();
  final _shalwarWidthCtrl = TextEditingController();
  final _paonchaCtrl = TextEditingController();
  final _cuffWidthCtrl = TextEditingController();
  final _cuffLengthCtrl = TextEditingController();
  final _asanCtrl = TextEditingController();
  final _banPattiCtrl = TextEditingController();
  final _customNotesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _currentCustomer = widget.customer;
    _loadMeasurements();
  }

  @override
  void dispose() {
    _lambaaiCtrl.dispose();
    _baazuCtrl.dispose();
    _teraCtrl.dispose();
    _collarSizeCtrl.dispose();
    _chaatiCtrl.dispose();
    _kamarCtrl.dispose();
    _ghaerCtrl.dispose();
    _shalwarLengthCtrl.dispose();
    _shalwarWidthCtrl.dispose();
    _paonchaCtrl.dispose();
    _cuffWidthCtrl.dispose();
    _cuffLengthCtrl.dispose();
    _asanCtrl.dispose();
    _banPattiCtrl.dispose();
    _customNotesCtrl.dispose();
    super.dispose();
  }

  void _populateMeasurementFields(MeasurementModel m) {
    _measurement = m;
    if (m.lambaai != null) _lambaaiCtrl.text = m.lambaai.toString();
    if (m.baazu != null) _baazuCtrl.text = m.baazu.toString();
    if (m.tera != null) _teraCtrl.text = m.tera.toString();
    if (m.collarSize != null) _collarSizeCtrl.text = m.collarSize.toString();
    if (m.chaati != null) _chaatiCtrl.text = m.chaati.toString();
    if (m.kamar != null) _kamarCtrl.text = m.kamar.toString();
    if (m.ghaer != null) _ghaerCtrl.text = m.ghaer.toString();
    if (m.shalwarLength != null) _shalwarLengthCtrl.text = m.shalwarLength.toString();
    if (m.shalwarWidth != null) _shalwarWidthCtrl.text = m.shalwarWidth.toString();
    if (m.paoncha != null) _paonchaCtrl.text = m.paoncha.toString();
    if (m.cuffWidth != null) _cuffWidthCtrl.text = m.cuffWidth.toString();
    if (m.cuffLength != null) _cuffLengthCtrl.text = m.cuffLength.toString();
    if (m.asan != null) _asanCtrl.text = m.asan.toString();
    if (m.banPatti != null) {
      _banPattiCtrl.text = m.banPatti!;
    } else if (m.extraMeasurement != null) {
      _banPattiCtrl.text = m.extraMeasurement!;
    }
    if (m.customNotes != null) _customNotesCtrl.text = m.customNotes!;
  }

  Future<void> _loadMeasurements() async {
    final customerProvider = context.read<CustomerProvider>();
    await customerProvider.selectCustomer(widget.customer);
    final m = customerProvider.selectedCustomerMeasurement;

    if (m != null) {
      _populateMeasurementFields(m);
    }

    if (mounted) setState(() => _isLoading = false);

    // Zero-latency background check with server
    if (widget.customer.id != null) {
      customerProvider.refreshSelectedCustomerMeasurements().then((_) {
        if (!mounted) return;
        final fresh = customerProvider.selectedCustomerMeasurement;
        if (fresh != null) {
          setState(() {
            _populateMeasurementFields(fresh);
          });
        }
      });
    }
  }

  void _showEditCustomerDialog() {
    final nameCtrl = TextEditingController(text: _currentCustomer.name);
    final phoneCtrl = TextEditingController(text: _currentCustomer.phone);
    final altPhoneCtrl = TextEditingController(text: _currentCustomer.alternatePhone ?? '');
    final addressCtrl = TextEditingController(text: _currentCustomer.address ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Customer Profile', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name *')),
              const SizedBox(height: 10),
              TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone Number (WhatsApp) *')),
              const SizedBox(height: 10),
              TextField(controller: altPhoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Alternate Phone (Optional)')),
              const SizedBox(height: 10),
              TextField(controller: addressCtrl, decoration: const InputDecoration(labelText: 'Address / Area Notes')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final newName = nameCtrl.text.trim();
              final newPhone = phoneCtrl.text.trim();
              if (newName.isNotEmpty && newPhone.isNotEmpty) {
                final provider = context.read<CustomerProvider>();
                final sm = ScaffoldMessenger.of(context);
                final updated = _currentCustomer.copyWith(
                  name: newName,
                  phone: newPhone,
                  alternatePhone: altPhoneCtrl.text.trim(),
                  address: addressCtrl.text.trim(),
                );
                Navigator.pop(ctx);
                await provider.updateCustomer(updated);
                if (!mounted) return;
                setState(() => _currentCustomer = updated);
                sm.showSnackBar(
                  const SnackBar(content: Text('Customer profile updated successfully!')),
                );
              }
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteCustomer() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Customer?', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.statusOverdue)),
        content: Text('Are you sure you want to delete ${_currentCustomer.name}? This will permanently remove their master measurements record.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.statusOverdue),
            onPressed: () async {
              final provider = context.read<CustomerProvider>();
              final nav = Navigator.of(context);
              final sm = ScaffoldMessenger.of(context);
              Navigator.pop(ctx);
              await provider.deleteCustomer(_currentCustomer);
              if (!mounted) return;
              sm.showSnackBar(
                SnackBar(content: Text('Customer ${_currentCustomer.name} deleted.')),
              );
              nav.pop();
            },
            child: const Text('Delete Customer', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _saveMasterMeasurements() async {
    final updated = MeasurementModel(
      uuid: _measurement?.uuid ?? const Uuid().v4(),
      customerId: _currentCustomer.id!,
      lambaai: double.tryParse(_lambaaiCtrl.text),
      baazu: double.tryParse(_baazuCtrl.text),
      tera: double.tryParse(_teraCtrl.text),
      collarSize: double.tryParse(_collarSizeCtrl.text),
      chaati: double.tryParse(_chaatiCtrl.text),
      kamar: double.tryParse(_kamarCtrl.text),
      ghaer: double.tryParse(_ghaerCtrl.text),
      shalwarLength: double.tryParse(_shalwarLengthCtrl.text),
      shalwarWidth: double.tryParse(_shalwarWidthCtrl.text),
      paoncha: double.tryParse(_paonchaCtrl.text),
      cuffWidth: double.tryParse(_cuffWidthCtrl.text),
      cuffLength: double.tryParse(_cuffLengthCtrl.text),
      asan: double.tryParse(_asanCtrl.text),
      banPatti: _banPattiCtrl.text.trim().isNotEmpty ? _banPattiCtrl.text.trim() : null,
      extraMeasurement: _banPattiCtrl.text.trim().isNotEmpty ? _banPattiCtrl.text.trim() : null,
      customNotes: _customNotesCtrl.text.trim(),
    );

    await context.read<CustomerProvider>().saveCustomerMeasurement(
      updated,
      phone: _currentCustomer.phone,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Master measurements saved and synced to cloud!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final customer = _currentCustomer;

    return Scaffold(
      appBar: AppBar(
        title: Text(customer.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Customer',
            onPressed: _showEditCustomerDialog,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.statusOverdue),
            tooltip: 'Delete Customer',
            onPressed: _confirmDeleteCustomer,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Customer Header Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                                child: Text(
                                  customer.name.isNotEmpty ? customer.name[0].toUpperCase() : '?',
                                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primary),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      customer.name,
                                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      customer.phone,
                                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                                    ),
                                    if (customer.alternatePhone != null && customer.alternatePhone!.isNotEmpty)
                                      Text(
                                        'Alt: ${customer.alternatePhone}',
                                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                      ),
                                    if (customer.address != null && customer.address!.isNotEmpty)
                                      Text(
                                        customer.address!,
                                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                      ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.phone, color: AppColors.secondary),
                                onPressed: () => launchUrl(Uri.parse('tel:${customer.phone}')),
                              ),
                              IconButton(
                                icon: const Icon(Icons.chat, color: Color(0xFF25D366)),
                                onPressed: () => launchUrl(Uri.parse('https://wa.me/92${customer.phone.replaceAll(RegExp(r"[^0-9]"), "")}')),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Master Measurements Section
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Master Measurements (Inches)',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _saveMasterMeasurements,
                        icon: const Icon(Icons.save_outlined, size: 16),
                        label: const Text('Save'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Row 1: 1. Length | 8. Shalwar Length
                  Row(
                    children: [
                      Expanded(child: _buildMeasField('1. Length (لمبائی)', _lambaaiCtrl)),
                      const SizedBox(width: 10),
                      Expanded(child: _buildMeasField('8. Shalwar L (لمبائی)', _shalwarLengthCtrl)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Row 2: 2. Bazu | 9. Shalwar Width
                  Row(
                    children: [
                      Expanded(child: _buildMeasField('2. Bazu (بازو)', _baazuCtrl)),
                      const SizedBox(width: 10),
                      Expanded(child: _buildMeasField('9. Shalwar W (گھیر)', _shalwarWidthCtrl)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Row 3: 3. Tera | 10. Paoncha
                  Row(
                    children: [
                      Expanded(child: _buildMeasField('3. Tera (تیرا)', _teraCtrl)),
                      const SizedBox(width: 10),
                      Expanded(child: _buildMeasField('10. Paoncha (پانچہ)', _paonchaCtrl)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Row 4: 4. Gala | 11. Cuff Width
                  Row(
                    children: [
                      Expanded(child: _buildMeasField('4. Gala / Collar (گلا)', _collarSizeCtrl)),
                      const SizedBox(width: 10),
                      Expanded(child: _buildMeasField('11. Cuff W (کف چوڑائی)', _cuffWidthCtrl)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Row 5: 5. Chati | 12. Cuff Length
                  Row(
                    children: [
                      Expanded(child: _buildMeasField('5. Chati (چھاتی)', _chaatiCtrl)),
                      const SizedBox(width: 10),
                      Expanded(child: _buildMeasField('12. Cuff L (لمبائی)', _cuffLengthCtrl)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Row 6: 6. Kamar | 13. Asan
                  Row(
                    children: [
                      Expanded(child: _buildMeasField('6. Kamar (کمر)', _kamarCtrl)),
                      const SizedBox(width: 10),
                      Expanded(child: _buildMeasField('13. Asan (آسن)', _asanCtrl)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Row 7: 7. Ghera | 14. Ban Patti / Extra
                  Row(
                    children: [
                      Expanded(child: _buildMeasField('7. Ghera (گھیرا)', _ghaerCtrl)),
                      const SizedBox(width: 10),
                      Expanded(child: _buildMeasField('14. Ban Patti / Extra', _banPattiCtrl)),
                    ],
                  ),

                  const SizedBox(height: 12),
                  TextField(
                    controller: _customNotesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Customer Measurement Notes',
                      hintText: 'e.g., Prefers loose cuff, narrow collar',
                    ),
                  ),

                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _saveMasterMeasurements,
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Update Master Measurements'),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
            child: SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => NewOrderWizardScreen(initialCustomer: customer),
                    ),
                  );
                },
                icon: const Icon(Icons.cut, size: 18),
                label: const Text('Book New Suit with these Measurements'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMeasField(String label, TextEditingController ctrl) {
    return SizedBox(
      height: 46,
      child: TextField(
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontSize: 11),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        ),
      ),
    );
  }
}

