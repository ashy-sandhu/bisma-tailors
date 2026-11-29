import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/app_colors.dart';
import '../../core/api/api_client.dart';
import '../../core/database/database_helper.dart';
import '../../core/repositories/customer_repository.dart';
import '../../models/customer_model.dart';
import '../../models/measurement_model.dart';
import '../../models/order_extra_model.dart';
import '../../providers/customer_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/settings_provider.dart';
import '../../core/printing/thermal_printer_service.dart';
import '../../models/order_model.dart';
import 'order_detail_screen.dart';

class NewOrderWizardScreen extends StatefulWidget {
  final CustomerModel? initialCustomer;
  final OrderModel? existingOrder;

  const NewOrderWizardScreen({
    super.key,
    this.initialCustomer,
    this.existingOrder,
  });

  @override
  State<NewOrderWizardScreen> createState() => _NewOrderWizardScreenState();
}

class _NewOrderWizardScreenState extends State<NewOrderWizardScreen> {
  int _currentStep = 0;

  // Step 1: Customer & Fabric
  CustomerModel? _selectedCustomer;
  final _customerSearchCtrl = TextEditingController();
  final _newCustNameCtrl = TextEditingController();
  final _newCustPhoneCtrl = TextEditingController();
  bool _isCreatingNewCustomer = false;
  String? _orderSource; // 'mall' or 'outside' (null by default, required before proceeding)
  int _suitQuantity = 1;
  final List<String> _fabricPhotoPaths = [];
  final ImagePicker _picker = ImagePicker();

  // Step 2: Measurements & Styles (14-Field Two-Column Architecture)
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
  double? _selectedCuffWidth;
  final _cuffWidthCtrl = TextEditingController();
  final _cuffLengthCtrl = TextEditingController();
  final _asanCtrl = TextEditingController();
  final _banPattiCtrl = TextEditingController();
  final _specialInstructionsCtrl = TextEditingController();

  String _suitType = 'Shalwar Kameez';
  String _collarStyle = 'Ban';
  String _cuffStyle = 'Cut Cuff';
  String _damanStyle = 'Gol (Round)';
  String _stitchType = 'Single Silai';
  final Set<String> _selectedPockets = {'1 Front', '1 Side'};

  // Step 3: Delivery Date & Financials
  bool _isUrgent = false;
  DateTime _deliveryDate = DateTime.now().add(const Duration(days: 1));
  Map<String, int> _selectedDateCapacity = {'total_suits': 0, 'urgent_suits': 0, 'normal_suits': 0, 'total_orders': 0};
  Map<DateTime, Map<String, int>> _quickDatesCapacity = {};

  final _ratePerSuitCtrl = TextEditingController(text: '1000');
  final _advancePaidCtrl = TextEditingController(text: '0');
  final List<OrderExtraModel> _extras = [];
  bool _autoPrint = true;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingOrder != null) {
      final o = widget.existingOrder!;
      _selectedCustomer = CustomerModel(
        id: o.customerId,
        uuid: '',
        name: o.customerName,
        phone: o.customerPhone,
      );
      _orderSource = o.orderSource;
      _suitQuantity = o.suitQuantity;
      _fabricPhotoPaths.addAll(o.photos.map((p) => p.photoPath));
      _suitType = o.suitType;
      _collarStyle = o.collarStyle;
      _cuffStyle = o.cuffStyle;
      _damanStyle = o.damanStyle;
      _stitchType = o.stitchType;
      _selectedPockets.clear();
      _selectedPockets.addAll(o.pocketStyle.split(', ').map((s) => s.trim()).where((s) => s.isNotEmpty));
      _specialInstructionsCtrl.text = o.specialInstructions ?? '';
      _ratePerSuitCtrl.text = o.ratePerSuit.toStringAsFixed(0);
      _advancePaidCtrl.text = o.advancePaid.toStringAsFixed(0);
      _deliveryDate = o.deliveryDate;
      _isUrgent = o.isUrgent;
      _extras.clear();
      _extras.addAll(o.extras);

      if (o.measurementSnapshot != null) {
        final m = o.measurementSnapshot!;
        _lambaaiCtrl.text = m.lambaai != null ? m.lambaai.toString() : '';
        _baazuCtrl.text = m.baazu != null ? m.baazu.toString() : '';
        _teraCtrl.text = m.tera != null ? m.tera.toString() : '';
        _collarSizeCtrl.text = m.collarSize != null ? m.collarSize.toString() : '';
        _chaatiCtrl.text = m.chaati != null ? m.chaati.toString() : '';
        _kamarCtrl.text = m.kamar != null ? m.kamar.toString() : '';
        _ghaerCtrl.text = m.ghaer != null ? m.ghaer.toString() : '';
        _shalwarLengthCtrl.text = m.shalwarLength != null ? m.shalwarLength.toString() : '';
        _shalwarWidthCtrl.text = m.shalwarWidth != null ? m.shalwarWidth.toString() : '';
        _paonchaCtrl.text = m.paoncha != null ? m.paoncha.toString() : '';
        _cuffWidthCtrl.text = m.cuffWidth != null ? m.cuffWidth.toString() : '';
        _cuffLengthCtrl.text = m.cuffLength != null ? m.cuffLength.toString() : '';
        _asanCtrl.text = m.asan != null ? m.asan.toString() : '';
        _banPattiCtrl.text = m.banPatti ?? '';
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CustomerProvider>().loadCustomers();
      if (widget.initialCustomer != null) {
        _selectCustomer(widget.initialCustomer!);
      }
      _updateDeliveryDateRecommendation(autoSelectNext: widget.existingOrder == null);
    });
  }

  Future<void> _updateDeliveryDateRecommendation({bool autoSelectNext = true}) async {
    if (autoSelectNext) {
      final nextAvailable = await DatabaseHelper.instance.findNextAvailableDeliveryDate(
        isUrgent: _isUrgent,
        quantity: _suitQuantity,
      );
      _deliveryDate = nextAvailable;
    }

    final cap = await DatabaseHelper.instance.getDailySuitCapacity(_deliveryDate);

    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final Map<DateTime, Map<String, int>> quickCaps = {};
    for (int i = 0; i < 4; i++) {
      final d = DateTime(tomorrow.year, tomorrow.month, tomorrow.day + i);
      quickCaps[d] = await DatabaseHelper.instance.getDailySuitCapacity(d);
    }

    if (mounted) {
      setState(() {
        _selectedDateCapacity = cap;
        _quickDatesCapacity = quickCaps;
      });
    }
  }

  Future<void> _handleDateSelection(DateTime chosenDate) async {
    final cap = await DatabaseHelper.instance.getDailySuitCapacity(chosenDate);
    final normalSuits = cap['normal_suits'] ?? 0;
    final urgentSuits = cap['urgent_suits'] ?? 0;
    final totalSuits = cap['total_suits'] ?? 0;

    // Case 1: Day is completely full (6 suits or urgent slot taken and total == 6)
    if ((totalSuits + _suitQuantity) > 6) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.block, color: Colors.red),
                SizedBox(width: 8),
                Text('Daily Limit Reached', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ],
            ),
            content: Text(
              'This date (${DateFormat('d MMM yyyy').format(chosenDate)}) is completely full ($totalSuits/6 suits booked).\n\nDaily maximum cap is 6 suits. Please select another date.',
              style: const TextStyle(fontSize: 12),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
      return;
    }

    // Case 2: Normal quota full (5 suits reached) but Urgent slot is available
    if (!_isUrgent && (normalSuits + _suitQuantity) > 5) {
      if (mounted) {
        final canTakeUrgent = (urgentSuits + _suitQuantity) <= 1 && (totalSuits + _suitQuantity) <= 6;
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange),
                SizedBox(width: 8),
                Text('Normal Quota Full', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ],
            ),
            content: Text(
              'This date (${DateFormat('d MMM yyyy').format(chosenDate)}) already has $normalSuits normal suits booked (quota 5).\n\n${canTakeUrgent ? "Would you like to book this suit in the Emergency Urgent Slot (🔥 6واں ارجنٹ سلاٹ) for this date?" : "Emergency urgent slot is also booked for this date. Please pick another date."}',
              style: const TextStyle(fontSize: 12),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              if (canTakeUrgent)
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade800),
                  onPressed: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _isUrgent = true;
                      _deliveryDate = chosenDate;
                    });
                    _updateDeliveryDateRecommendation(autoSelectNext: false);
                  },
                  child: const Text('Book as Urgent (فوری سوٹ)', style: TextStyle(color: Colors.white)),
                ),
            ],
          ),
        );
      }
      return;
    }

    // Case 3: Order is Urgent, but urgent slot already booked
    if (_isUrgent && (urgentSuits + _suitQuantity) > 1) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.error_outline, color: Colors.red),
                SizedBox(width: 8),
                Text('Urgent Slot Occupied', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ],
            ),
            content: Text(
              'The single emergency urgent slot for ${DateFormat('d MMM yyyy').format(chosenDate)} is already occupied ($urgentSuits/1 booked).\n\nPlease pick another date for this urgent order.',
              style: const TextStyle(fontSize: 12),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
      return;
    }

    // Date is valid and has capacity
    setState(() {
      _deliveryDate = chosenDate;
    });
    await _updateDeliveryDateRecommendation(autoSelectNext: false);
  }

  @override
  void dispose() {
    _customerSearchCtrl.dispose();
    _newCustNameCtrl.dispose();
    _newCustPhoneCtrl.dispose();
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
    _specialInstructionsCtrl.dispose();
    _ratePerSuitCtrl.dispose();
    _advancePaidCtrl.dispose();
    super.dispose();
  }

  void _populateMeasurementFields(MeasurementModel meas) {
    if (meas.lambaai != null) _lambaaiCtrl.text = meas.lambaai.toString();
    if (meas.baazu != null) _baazuCtrl.text = meas.baazu.toString();
    if (meas.tera != null) _teraCtrl.text = meas.tera.toString();
    if (meas.collarSize != null) _collarSizeCtrl.text = meas.collarSize.toString();
    if (meas.chaati != null) _chaatiCtrl.text = meas.chaati.toString();
    if (meas.kamar != null) _kamarCtrl.text = meas.kamar.toString();
    if (meas.ghaer != null) _ghaerCtrl.text = meas.ghaer.toString();
    if (meas.shalwarLength != null) _shalwarLengthCtrl.text = meas.shalwarLength.toString();
    if (meas.shalwarWidth != null) _shalwarWidthCtrl.text = meas.shalwarWidth.toString();
    if (meas.paoncha != null) _paonchaCtrl.text = meas.paoncha.toString();
    _selectedCuffWidth = meas.cuffWidth;
    if (meas.cuffWidth != null) _cuffWidthCtrl.text = meas.cuffWidth.toString();
    if (meas.cuffLength != null) _cuffLengthCtrl.text = meas.cuffLength.toString();
    if (meas.asan != null) _asanCtrl.text = meas.asan.toString();
    if (meas.banPatti != null) {
      _banPattiCtrl.text = meas.banPatti!;
    } else if (meas.extraMeasurement != null) {
      _banPattiCtrl.text = meas.extraMeasurement!;
    }
  }

  void _selectCustomer(CustomerModel customer) async {
    setState(() {
      _selectedCustomer = customer;
      _isCreatingNewCustomer = false;
    });

    final customerProvider = context.read<CustomerProvider>();
    await customerProvider.selectCustomer(customer);
    final meas = customerProvider.selectedCustomerMeasurement;
    if (meas != null) {
      setState(() {
        _populateMeasurementFields(meas);
      });
    }

    // Zero-latency background check with server for newest measurements
    if (customer.id != null && customer.phone.isNotEmpty) {
      CustomerRepository.instance.getCustomerWithLatestMeasurements(customer.id!, customer.phone).then((freshMeas) {
        if (freshMeas != null && mounted && _selectedCustomer?.id == customer.id) {
          setState(() {
            _populateMeasurementFields(freshMeas);
          });
        }
      });
    }
  }

  Future<void> _pickFabricPhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 80);
      if (picked != null) {
        setState(() {
          _fabricPhotoPaths.add(picked.path);
        });
      }
    } catch (_) {}
  }

  void _showPhotoOptionsDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: AppColors.primary),
              title: const Text('Take Photo with Camera', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              onTap: () {
                Navigator.pop(ctx);
                _pickFabricPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
              title: const Text('Choose from Gallery', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              onTap: () {
                Navigator.pop(ctx);
                _pickFabricPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  double get _baseSubtotal {
    final rate = double.tryParse(_ratePerSuitCtrl.text) ?? 0.0;
    return _suitQuantity * rate;
  }

  double get _extrasTotal {
    return _extras.fold(0.0, (sum, item) => sum + item.price);
  }

  double get _grandTotal => _baseSubtotal + _extrasTotal;

  double get _remainingBalance {
    final advance = double.tryParse(_advancePaidCtrl.text) ?? 0.0;
    final bal = _grandTotal - advance;
    return bal < 0 ? 0 : bal;
  }

  void _addExtraChargeDialog() {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Special Extra Charge', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              style: const TextStyle(fontSize: 13),
              decoration: const InputDecoration(
                labelText: 'Item Name',
                hintText: 'e.g., Fancy Buttons, Embroidery',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: priceCtrl,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 13),
              decoration: const InputDecoration(
                labelText: 'Extra Price (Rs.)',
                hintText: 'e.g., 300',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              final price = double.tryParse(priceCtrl.text) ?? 0.0;
              if (name.isNotEmpty && price > 0) {
                setState(() {
                  _extras.add(OrderExtraModel(itemName: name, price: price));
                });
                Navigator.pop(ctx);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveOrder({bool andPrint = false}) async {
    final customerProvider = context.read<CustomerProvider>();
    final orderProvider = context.read<OrderProvider>();
    final settings = context.read<SettingsProvider>();

    if (_orderSource == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select Order Source (Bisma Mall or Outside Customer) in Step 1.'),
          backgroundColor: AppColors.statusOverdue,
        ),
      );
      setState(() => _currentStep = 0);
      return;
    }

    CustomerModel customer;
    if (_isCreatingNewCustomer) {
      final name = _newCustNameCtrl.text.trim();
      final phone = _newCustPhoneCtrl.text.trim();
      if (name.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter customer name in Step 1.'),
            backgroundColor: AppColors.statusOverdue,
          ),
        );
        setState(() => _currentStep = 0);
        return;
      }
      setState(() => _isSaving = true);
      try {
        customer = await customerProvider.createCustomer(
          name: name,
          phone: phone.isEmpty ? '0300-0000000' : phone,
        );
      } catch (e) {
        setState(() => _isSaving = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to create customer: $e'),
              backgroundColor: AppColors.statusOverdue,
            ),
          );
        }
        return;
      }
    } else {
      if (_selectedCustomer == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select or create a customer in Step 1.'),
            backgroundColor: AppColors.statusOverdue,
          ),
        );
        setState(() => _currentStep = 0);
        return;
      }
      customer = _selectedCustomer!;
    }

    setState(() => _isSaving = true);

    try {
      final measurement = MeasurementModel(
        uuid: const Uuid().v4(),
        customerId: customer.id ?? 0,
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
        cuffWidth: _selectedCuffWidth ?? double.tryParse(_cuffWidthCtrl.text),
        cuffLength: double.tryParse(_cuffLengthCtrl.text),
        asan: double.tryParse(_asanCtrl.text),
        banPatti: _banPattiCtrl.text.trim().isNotEmpty ? _banPattiCtrl.text.trim() : null,
        extraMeasurement: _banPattiCtrl.text.trim().isNotEmpty ? _banPattiCtrl.text.trim() : null,
        customNotes: _specialInstructionsCtrl.text.trim(),
      );

      final ratePerSuit = double.tryParse(_ratePerSuitCtrl.text) ?? 1000.0;
      final advancePaid = double.tryParse(_advancePaidCtrl.text) ?? 0.0;
      final pocketStr = _selectedPockets.isEmpty ? 'None' : _selectedPockets.join(', ');

      if (widget.existingOrder != null) {
        final extraAmount = _extras.fold<double>(0.0, (sum, e) => sum + e.price);
        final baseAmount = ratePerSuit * _suitQuantity;
        final totalAmount = baseAmount + extraAmount;
        final balanceAmount = (totalAmount - advancePaid).clamp(0.0, double.infinity);

        final updatedOrder = widget.existingOrder!.copyWith(
          customerName: customer.name,
          customerPhone: customer.phone,
          suitQuantity: _suitQuantity,
          ratePerSuit: ratePerSuit,
          suitType: _suitType,
          collarStyle: _collarStyle,
          cuffStyle: _cuffStyle,
          pocketStyle: pocketStr,
          damanStyle: _damanStyle,
          stitchType: _stitchType,
          isUrgent: _isUrgent,
          orderSource: _orderSource ?? 'mall',
          specialInstructions: _specialInstructionsCtrl.text.trim(),
          baseAmount: baseAmount,
          extraAmount: extraAmount,
          totalAmount: totalAmount,
          advancePaid: advancePaid,
          balanceAmount: balanceAmount,
          deliveryDate: _deliveryDate,
          extras: _extras,
        );

        await orderProvider.updateOrder(
          order: updatedOrder,
          measurement: measurement,
          extras: _extras,
          fabricPhotos: _fabricPhotoPaths,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Order #${widget.existingOrder!.slipNumber} updated successfully!'),
              backgroundColor: AppColors.secondary,
            ),
          );
          Navigator.of(context).pop(true);
        }
        return;
      }

      final savedOrder = await orderProvider.createNewOrder(
        customerId: customer.id!,
        customerName: customer.name,
        customerPhone: customer.phone,
        suitQuantity: _suitQuantity,
        ratePerSuit: ratePerSuit,
        suitType: _suitType,
        collarStyle: _collarStyle,
        cuffStyle: _cuffStyle,
        pocketStyle: pocketStr,
        damanStyle: _damanStyle,
        stitchType: _stitchType,
        isUrgent: _isUrgent,
        orderSource: _orderSource ?? 'mall',
        specialInstructions: _specialInstructionsCtrl.text.trim(),
        extras: _extras,
        advancePaid: advancePaid,
        deliveryDate: _deliveryDate,
        measurement: measurement,
        fabricPhotos: _fabricPhotoPaths,
      );

      if (andPrint) {
        ThermalPrinterService.instance
            .printCustomerReceipt(
              order: savedOrder,
              printerIp: settings.printerIp,
              printerPort: settings.printerPort,
              shopPhone: settings.shopPhone,
            )
            .then((printed) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      printed
                          ? 'Slip #${savedOrder.slipNumber} printed successfully!'
                          : 'Order #${savedOrder.slipNumber} saved! (Printer ${settings.printerIp} offline)',
                    ),
                    backgroundColor: printed ? AppColors.secondary : AppColors.goldDark,
                  ),
                );
              }
            })
            .catchError((_) {});
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Order #${savedOrder.slipNumber} saved successfully!'),
              backgroundColor: AppColors.secondary,
            ),
          );
        }
      }

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => OrderDetailScreen(orderId: savedOrder.id!),
          ),
        );
      }
    } catch (e, stack) {
      debugPrint('Error saving order: $e\n$stack');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving order: $e'),
            backgroundColor: AppColors.statusOverdue,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  bool _validateStep(int step) {
    if (step == 0) {
      if (_orderSource == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.white),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'براہ کرم کسٹمر کی قسم منتخب کریں (اندرون مال یا باہر کا گاہک)\nPlease select Customer Category (Bisma Mall or Outside Customer).',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.statusOverdue,
            duration: Duration(seconds: 3),
          ),
        );
        return false;
      }
      if (!_isCreatingNewCustomer && _selectedCustomer == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select an existing customer or tap "+ New Customer" to continue.'),
            backgroundColor: AppColors.statusOverdue,
          ),
        );
        return false;
      }
      if (_isCreatingNewCustomer && _newCustNameCtrl.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter customer name to continue.'),
            backgroundColor: AppColors.statusOverdue,
          ),
        );
        return false;
      }
    }
    return true;
  }

  void _handleNextStep() {
    if (_currentStep < 2) {
      if (!_validateStep(_currentStep)) return;
      setState(() => _currentStep++);
    } else {
      _saveOrder(andPrint: _autoPrint);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingOrder != null ? 'Edit Slip: ${widget.existingOrder!.slipNumber}' : 'New Suit Intake'),
      ),
      body: _isSaving
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  SizedBox(height: 16),
                  Text('Saving Suit Entry & Generating Ticket...', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                ],
              ),
            )
          : Column(
              children: [
                // Step Progress Indicator (Never Truncates)
                Container(
                  color: AppColors.surface,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      _buildStepTab(0, '1. Customer (گاہک)'),
                      _buildStepDivider(),
                      _buildStepTab(1, '2. Measure (پیمائش)'),
                      _buildStepDivider(),
                      _buildStepTab(2, '3. Billing (بل اور تاریخ)'),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.divider),

                // Active Step Content
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                    child: _buildCurrentStepContent(),
                  ),
                ),
              ],
            ),
      bottomNavigationBar: _isSaving
          ? null
          : Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    children: [
                      if (_currentStep > 0) ...[
                        Expanded(
                          child: SizedBox(
                            height: 40,
                            child: OutlinedButton(
                              onPressed: () => setState(() => _currentStep--),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 40),
                                padding: EdgeInsets.zero,
                              ),
                              child: const Text('Back', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 40,
                          child: ElevatedButton(
                            onPressed: _handleNextStep,
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding: EdgeInsets.zero,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (_currentStep == 2 && _autoPrint) ...[
                                  const Icon(Icons.print_outlined, size: 16),
                                  const SizedBox(width: 6),
                                ],
                                Text(
                                  _currentStep < 2
                                      ? 'Next Step'
                                      : (widget.existingOrder != null
                                          ? 'Save Order Changes'
                                          : (_autoPrint ? 'Save & Print Slip' : 'Save Order Slip')),
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildStepTab(int stepIndex, String title) {
    final isActive = _currentStep == stepIndex;
    final isDone = _currentStep > stepIndex;

    return Expanded(
      child: InkWell(
        onTap: () {
          if (stepIndex > _currentStep) {
            for (int s = _currentStep; s < stepIndex; s++) {
              if (!_validateStep(s)) return;
            }
          }
          setState(() => _currentStep = stepIndex);
        },
        child: Column(
          children: [
            CircleAvatar(
              radius: 11,
              backgroundColor: isActive
                  ? AppColors.primary
                  : isDone
                      ? AppColors.secondary
                      : AppColors.border,
              child: isDone
                  ? const Icon(Icons.check, size: 13, color: AppColors.textWhite)
                  : Text(
                      '${stepIndex + 1}',
                      style: const TextStyle(fontSize: 10, color: AppColors.textWhite, fontWeight: FontWeight.bold),
                    ),
            ),
            const SizedBox(height: 3),
            Text(
              title,
              maxLines: 1,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? AppColors.primary : (isDone ? AppColors.secondary : AppColors.textSecondary),
              ),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepDivider() {
    return Container(
      width: 20,
      height: 1,
      color: AppColors.border,
      margin: const EdgeInsets.only(bottom: 12),
    );
  }

  Widget _buildCurrentStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildStep1CustomerAndFabric();
      case 1:
        return _buildStep2MeasurementsAndStyles();
      case 2:
        return _buildStep3DeliveryAndFinancials();
      default:
        return const SizedBox();
    }
  }

  // ==================== STEP 1: CUSTOMER & FABRIC ====================
  Widget _buildStep1CustomerAndFabric() {
    final customerProvider = context.watch<CustomerProvider>();
    final customers = customerProvider.customers;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Order Source Header / Prompt
        Padding(
          padding: const EdgeInsets.only(bottom: 5, left: 2, right: 2),
          child: Row(
            children: [
              const Text(
                'Customer Category / کسٹمر کی قسم',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
              const Text(' *', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13)),
              const Spacer(),
              if (_orderSource == null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade100,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.amber.shade600, width: 0.8),
                  ),
                  child: Text(
                    'لازمی منتخب کریں (Required)',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.amber.shade900),
                  ),
                ),
            ],
          ),
        ),

        // Order Source Segmented Switch (Mall vs Outside)
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _orderSource == null ? Colors.amber.shade700 : AppColors.border,
              width: _orderSource == null ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _orderSource = 'mall'),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      color: _orderSource == 'mall' ? AppColors.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: _orderSource == 'mall'
                          ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.25), blurRadius: 4, offset: const Offset(0, 2))]
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _orderSource == 'mall' ? Icons.check_circle : Icons.storefront,
                          size: 16,
                          color: _orderSource == 'mall' ? Colors.white : AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '🏢 Bisma Mall (اندرون مال)',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: _orderSource == 'mall' ? FontWeight.bold : FontWeight.w600,
                            color: _orderSource == 'mall' ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _orderSource = 'outside'),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      color: _orderSource == 'outside' ? const Color(0xFFD97706) : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: _orderSource == 'outside'
                          ? [BoxShadow(color: const Color(0xFFD97706).withValues(alpha: 0.25), blurRadius: 4, offset: const Offset(0, 2))]
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _orderSource == 'outside' ? Icons.check_circle : Icons.public,
                          size: 16,
                          color: _orderSource == 'outside' ? Colors.white : const Color(0xFFD97706),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '🌐 Outside (باہر کا گاہک)',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: _orderSource == 'outside' ? FontWeight.bold : FontWeight.w600,
                            color: _orderSource == 'outside' ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Header Row: Customer Intake + Inline Quantity Stepper
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '1. Customer Information',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            // Inline Quantity Stepper (Saves entire screen row)
            Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Suits: ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
                  InkWell(
                    onTap: _suitQuantity > 1
                        ? () {
                            setState(() => _suitQuantity--);
                            _updateDeliveryDateRecommendation(autoSelectNext: true);
                          }
                        : null,
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: _suitQuantity > 1 ? AppColors.primary.withValues(alpha: 0.08) : Colors.transparent,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      alignment: Alignment.center,
                      child: Icon(Icons.remove, size: 16, color: _suitQuantity > 1 ? AppColors.primary : AppColors.textMuted),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      '$_suitQuantity',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      setState(() => _suitQuantity++);
                      _updateDeliveryDateRecommendation(autoSelectNext: true);
                    },
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(Icons.add, size: 16, color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        if (!_isCreatingNewCustomer) ...[
          if (_selectedCustomer != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: AppColors.primary, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedCustomer!.name,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.primary),
                        ),
                        Text(
                          _selectedCustomer!.phone,
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => setState(() => _selectedCustomer = null),
                    borderRadius: BorderRadius.circular(4),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Text(
                        'Change',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.goldDark),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 38,
                    child: TextField(
                      controller: _customerSearchCtrl,
                      onChanged: (q) => customerProvider.loadCustomers(query: q),
                      style: const TextStyle(fontSize: 12),
                      decoration: const InputDecoration(
                        hintText: 'Search customer by name or phone...',
                        prefixIcon: Icon(Icons.search, size: 18),
                        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  height: 38,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _isCreatingNewCustomer = true;
                        _selectedCustomer = null;
                      });
                    },
                    icon: const Icon(Icons.person_add, size: 14),
                    label: const Text('New', style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      minimumSize: const Size(0, 38),
                    ),
                  ),
                ),
              ],
            ),
            if (customers.isNotEmpty) ...[
              const SizedBox(height: 4),
              Container(
                constraints: const BoxConstraints(maxHeight: 120),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: customers.length > 5 ? 5 : customers.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final cust = customers[i];
                    return ListTile(
                      dense: true,
                      visualDensity: VisualDensity.compact,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                      title: Text(cust.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                      subtitle: Text(cust.phone, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                      onTap: () => _selectCustomer(cust),
                    );
                  },
                ),
              ),
            ],
          ],
        ] else ...[
          // Inline New Customer Fields
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: TextField(
                    controller: _newCustNameCtrl,
                    style: const TextStyle(fontSize: 12),
                    decoration: const InputDecoration(
                      labelText: 'Full Name *',
                      contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: TextField(
                    controller: _newCustPhoneCtrl,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(fontSize: 12),
                    decoration: const InputDecoration(
                      labelText: 'Phone (WhatsApp) *',
                      contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 18),
                onPressed: () => setState(() => _isCreatingNewCustomer = false),
                tooltip: 'Back to Search',
              ),
            ],
          ),
        ],

        const SizedBox(height: 14),

        // Section: Fabric Camera Reference
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '2. Fabric Photos (Reference)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            Text(
              '${_fabricPhotoPaths.length} photo(s)',
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 6),
        // Compact Horizontal Photo Strip
        SizedBox(
          height: 64,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              // Add Photo Button
              InkWell(
                onTap: _showPhotoOptionsDialog,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_a_photo_outlined, size: 20, color: AppColors.primary),
                      SizedBox(height: 2),
                      Text('Add Photo', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: AppColors.primary)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ..._fabricPhotoPaths.asMap().entries.map((entry) {
                final idx = entry.key;
                final path = entry.value;
                return Container(
                  width: 64,
                  height: 64,
                  margin: const EdgeInsets.only(right: 8),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: path.startsWith('http')
                            ? Image.network(
                                path.contains('localhost') || path.contains('127.0.0.1')
                                    ? path.replaceAll(RegExp(r'https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?'), ApiClient.instance.baseUrl.replaceAll('/api/v1', ''))
                                    : path,
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  width: 64,
                                  height: 64,
                                  color: Colors.grey.shade200,
                                  child: const Icon(Icons.broken_image, size: 20, color: Colors.grey),
                                ),
                              )
                            : Image.file(
                                File(path),
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                              ),
                      ),
                      Positioned(
                        top: 2,
                        right: 2,
                        child: GestureDetector(
                          onTap: () => setState(() => _fabricPhotoPaths.removeAt(idx)),
                          child: Container(
                            decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                            padding: const EdgeInsets.all(2),
                            child: const Icon(Icons.close, size: 12, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  // ==================== STEP 2: MEASUREMENTS & STYLES ====================
  Widget _buildStep2MeasurementsAndStyles() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Measurements Ledger (Inches)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            Text(
              'Standard unit: "',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 6),

        // High-Density Tailor Measurement Ledger Sheet (14-Field Two-Column Architecture)
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              // Row 1: 1. Length | 8. Shalwar Length
              _buildLedgerRow('1. Length (لمبائی)', _lambaaiCtrl, '8. Shalwar L (لمبائی)', _shalwarLengthCtrl),
              const Divider(height: 1, color: AppColors.divider),
              // Row 2: 2. Bazu | 9. Shalwar Width
              _buildLedgerRow('2. Bazu (بازو)', _baazuCtrl, '9. Shalwar W (گھیر)', _shalwarWidthCtrl),
              const Divider(height: 1, color: AppColors.divider),
              // Row 3: 3. Tera | 10. Paoncha
              _buildLedgerRow('3. Tera (تیرا)', _teraCtrl, '10. Paoncha (پانچہ)', _paonchaCtrl),
              const Divider(height: 1, color: AppColors.divider),
              // Row 4: 4. Gala | 11. Cuff Width
              _buildCuffWidthLedgerRow('4. Gala / Collar (گلا)', _collarSizeCtrl),
              const Divider(height: 1, color: AppColors.divider),
              // Row 5: 5. Chati | 12. Cuff Length
              _buildLedgerRow('5. Chati (چھاتی)', _chaatiCtrl, '12. Cuff L (لمبائی)', _cuffLengthCtrl),
              const Divider(height: 1, color: AppColors.divider),
              // Row 6: 6. Kamar | 13. Asan
              _buildLedgerRow('6. Kamar (کمر)', _kamarCtrl, '13. Asan (آسن)', _asanCtrl),
              const Divider(height: 1, color: AppColors.divider),
              // Row 7: 7. Ghera | 14. Ban Patti / Extra
              _buildLedgerRow('7. Ghera (گھیرا)', _ghaerCtrl, '14. Ban Patti / Extra', _banPattiCtrl, isRightText: true),
            ],
          ),
        ),

        const SizedBox(height: 12),
        const Text(
          'Suit Styling & Cutting Notes',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
        ),
        const SizedBox(height: 6),

        // Symmetrical 2-Column Styling Dropdowns (36px compact height)
        Row(
          children: [
            Expanded(
              child: _buildCompactDropdown('Suit Type', _suitType, ['Shalwar Kameez', 'Kurta', 'Pant Shirt', 'Waistcoat'], (v) => setState(() => _suitType = v)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildCompactDropdown('Collar / Gala', _collarStyle, ['Ban', 'Half Ban', 'Shirt Collar', 'V-Neck'], (v) => setState(() => _collarStyle = v)),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _buildCompactDropdown('Cuffs', _cuffStyle, ['Cut Cuff', 'Round Cuff', 'Double Cuff', 'Plain Sleeve'], (v) => setState(() => _cuffStyle = v)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildCompactDropdown('Ghera', _damanStyle, ['Gol (Round)', 'Chokor (Square)'], (v) => setState(() => _damanStyle = v)),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _buildCompactDropdown('Stitch Type', _stitchType, ['Single Silai', 'Double Silai', 'Tirpai', 'Gum Silai'], (v) => setState(() => _stitchType = v)),

        const SizedBox(height: 8),
        // Multi-Select Pockets
        const Text(
          'Pockets (Multi-Select):',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: ['1 Front', '1 Side', '2 Side', 'Shalwar', 'Other'].map((pocket) {
            final isSelected = _selectedPockets.contains(pocket);
            return FilterChip(
              label: Text(
                pocket,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                ),
              ),
              selected: isSelected,
              showCheckmark: false,
              selectedColor: AppColors.primary,
              backgroundColor: AppColors.surface,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
                side: BorderSide(color: isSelected ? AppColors.primary : AppColors.border),
              ),
              onSelected: (val) {
                setState(() {
                  if (val) {
                    _selectedPockets.add(pocket);
                  } else {
                    _selectedPockets.remove(pocket);
                  }
                });
              },
            );
          }).toList(),
        ),

        const SizedBox(height: 6),
        SizedBox(
          height: 38,
          child: TextField(
            controller: _specialInstructionsCtrl,
            maxLines: 1,
            style: const TextStyle(fontSize: 12),
            decoration: const InputDecoration(
              hintText: 'Special cutting/stitching notes (e.g. gum silai, loose fit)',
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLedgerRow(String leftLabel, TextEditingController leftCtrl, String rightLabel, TextEditingController rightCtrl, {bool isRightText = false}) {
    return SizedBox(
      height: 36,
      child: Row(
        children: [
          Expanded(child: _buildLedgerCell(leftLabel, leftCtrl)),
          Container(width: 1, height: 36, color: AppColors.divider),
          Expanded(child: _buildLedgerCell(rightLabel, rightCtrl, isText: isRightText)),
        ],
      ),
    );
  }

  Widget _buildCuffWidthLedgerRow(String leftLabel, TextEditingController leftCtrl) {
    return SizedBox(
      height: 36,
      child: Row(
        children: [
          Expanded(child: _buildLedgerCell(leftLabel, leftCtrl)),
          Container(width: 1, height: 36, color: AppColors.divider),
          Expanded(child: _buildCuffWidthCell()),
        ],
      ),
    );
  }

  Widget _buildCuffWidthCell() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Expanded(
            child: Text(
              '11. Cuff W (کف)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: Color(0xFF334155)),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildCuffChip(null, 'None'),
              const SizedBox(width: 2),
              _buildCuffChip(2.5, '2.5'),
              const SizedBox(width: 2),
              _buildCuffChip(3.0, '3.0'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCuffChip(double? value, String label) {
    final isSelected = _selectedCuffWidth == value;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedCuffWidth = value;
          _cuffWidthCtrl.text = value != null ? value.toString() : '';
        });
      },
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : const Color(0xFFF9F8F5),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: isSelected ? AppColors.primary : const Color(0xFFDCD7CE),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildLedgerCell(String label, TextEditingController ctrl, {bool isText = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: Color(0xFF334155)),
            ),
          ),
          Container(
            width: isText ? 62 : 54,
            height: 28,
            decoration: BoxDecoration(
              color: const Color(0xFFF9F8F5),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: const Color(0xFFDCD7CE)),
            ),
            alignment: Alignment.center,
            child: TextField(
              controller: ctrl,
              textAlign: TextAlign.center,
              keyboardType: isText ? TextInputType.text : const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
              decoration: InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: isText ? 'Extra' : null,
                hintStyle: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                contentPadding: EdgeInsets.zero,
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactDropdown(String label, String value, List<String> options, Function(String) onChanged) {
    return SizedBox(
      height: 36,
      child: DropdownButtonFormField<String>(
        initialValue: value,
        isDense: true,
        style: const TextStyle(fontSize: 11, color: AppColors.textPrimary, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontSize: 10),
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        ),
        items: options.map((opt) => DropdownMenuItem(value: opt, child: Text(opt, overflow: TextOverflow.ellipsis))).toList(),
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    );
  }

  // ==================== STEP 3: DELIVERY & FINANCIALS ====================
  Widget _buildStep3DeliveryAndFinancials() {
    final dateFormat = DateFormat('EEE, d MMM yyyy');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Urgent Order Toggle Card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _isUrgent ? const Color(0xFFFFF3E0) : AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _isUrgent ? Colors.orange.shade700 : AppColors.border,
              width: _isUrgent ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Icon(
                _isUrgent ? Icons.bolt : Icons.flash_on_outlined,
                color: _isUrgent ? Colors.orange.shade800 : AppColors.textSecondary,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🔥 Urgent Order (فوری سوٹ)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _isUrgent ? Colors.orange.shade900 : AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      _isUrgent
                          ? 'ارجنٹ سلاٹ فعال ہے (مخصوص 6 واں سلاٹ)'
                          : 'روزانہ 5 نارمل سوٹ + 1 ارجنٹ سوٹ سلاٹ (زیادہ سے زیادہ 6)',
                      style: TextStyle(
                        fontSize: 10,
                        color: _isUrgent ? Colors.orange.shade800 : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: _isUrgent,
                activeTrackColor: Colors.orange.shade800,
                onChanged: (val) {
                  setState(() => _isUrgent = val);
                  _updateDeliveryDateRecommendation(autoSelectNext: true);
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        // 2. Capacity Status & Recommended Date Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Promised Delivery Date (تاریخ واپسی)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: (_selectedDateCapacity['total_suits'] ?? 0) >= 6
                    ? AppColors.statusOverdue.withValues(alpha: 0.12)
                    : ((_selectedDateCapacity['normal_suits'] ?? 0) >= 5
                        ? Colors.orange.shade100
                        : AppColors.secondary.withValues(alpha: 0.12)),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '${_selectedDateCapacity['normal_suits'] ?? 0}/5 Normal${(_selectedDateCapacity['urgent_suits'] ?? 0) > 0 ? ' • 1/1 Urgent' : ''}',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: (_selectedDateCapacity['total_suits'] ?? 0) >= 6
                      ? AppColors.statusOverdue
                      : ((_selectedDateCapacity['normal_suits'] ?? 0) >= 5
                          ? Colors.orange.shade900
                          : AppColors.secondary),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),

        // 3. Quick Consecutive Date Pills (Tomorrow, Day 2, Day 3, Day 4) with Live Capacity
        Row(
          children: List.generate(4, (index) {
            final targetDate = DateTime(
              DateTime.now().year,
              DateTime.now().month,
              DateTime.now().day + 1 + index,
            );
            final cap = _quickDatesCapacity[targetDate] ?? {'total_suits': 0, 'normal_suits': 0, 'urgent_suits': 0};
            final normal = cap['normal_suits'] ?? 0;
            final urgent = cap['urgent_suits'] ?? 0;
            final total = cap['total_suits'] ?? 0;

            String label;
            if (index == 0) {
              label = 'کل (Tom)';
            } else if (index == 1) {
              label = 'پرسوں';
            } else {
              label = DateFormat('d MMM').format(targetDate);
            }

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: index < 3 ? 6.0 : 0.0),
                child: _buildCapacityDatePill(
                  label: label,
                  targetDate: targetDate,
                  normalSuits: normal,
                  urgentSuits: urgent,
                  totalSuits: total,
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 6),

        // 4. Compact Date Picker Card (Never Wraps or Slices)
        InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _deliveryDate,
              firstDate: DateTime.now().add(const Duration(days: 1)),
              lastDate: DateTime.now().add(const Duration(days: 90)),
            );
            if (picked != null) {
              await _handleDateSelection(picked);
            }
          },
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_month_outlined, color: AppColors.primary, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      dateFormat.format(_deliveryDate),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.primary),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text('Other Date', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 11)),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),
        const Text(
          'Invoice & Payment Summary',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
        ),
        const SizedBox(height: 6),

        // Consolidated Invoice Card (Maximum Usability, Zero Bloat)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Rate × Qty = Subtotal
              Row(
                children: [
                  const Text('Rate per Suit: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                  Container(
                    width: 70,
                    height: 30,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9F8F5),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: const Color(0xFFDCD7CE)),
                    ),
                    child: TextField(
                      controller: _ratePerSuitCtrl,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.only(bottom: 12),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text('× $_suitQuantity suits = ', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  const Spacer(),
                  Text(
                    'Rs. ${_baseSubtotal.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                ],
              ),
              const Divider(height: 14, color: AppColors.divider),

              // Special Add-ons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Special Add-ons (Buttons, etc.):', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                  InkWell(
                    onTap: _addExtraChargeDialog,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: Text('+ Add Extra', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary)),
                    ),
                  ),
                ],
              ),
              if (_extras.isNotEmpty) ...[
                const SizedBox(height: 4),
                ..._extras.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final extra = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      children: [
                        Text('• ${extra.itemName}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                        const Spacer(),
                        Text('Rs. ${extra.price.toStringAsFixed(0)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () => setState(() => _extras.removeAt(idx)),
                          child: const Icon(Icons.close, size: 14, color: Colors.red),
                        ),
                      ],
                    ),
                  );
                }),
              ],

              const Divider(height: 14, color: AppColors.divider),

              // Grand Total
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Grand Total:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  Text(
                    'Rs. ${_grandTotal.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Advance Payment with Quick Helper Chips
              Row(
                children: [
                  const Text('Advance: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                  Container(
                    width: 75,
                    height: 30,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9F8F5),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: const Color(0xFFDCD7CE)),
                    ),
                    child: TextField(
                      controller: _advancePaidCtrl,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.only(bottom: 12),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _buildQuickAdvanceChip('0', 0),
                  const SizedBox(width: 4),
                  _buildQuickAdvanceChip('50%', _grandTotal * 0.5),
                  const SizedBox(width: 4),
                  _buildQuickAdvanceChip('Full', _grandTotal),
                ],
              ),
              const SizedBox(height: 10),

              // Remaining Balance Due
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _remainingBalance > 0
                      ? AppColors.statusOverdue.withValues(alpha: 0.08)
                      : AppColors.secondary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Remaining Balance Due:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _remainingBalance > 0 ? AppColors.statusOverdue : AppColors.secondary,
                      ),
                    ),
                    Text(
                      'Rs. ${_remainingBalance.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _remainingBalance > 0 ? AppColors.statusOverdue : AppColors.secondary,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // Auto-print thermal slip option checkbox
              InkWell(
                onTap: () => setState(() => _autoPrint = !_autoPrint),
                child: Row(
                  children: [
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: Checkbox(
                        value: _autoPrint,
                        activeColor: AppColors.primary,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        onChanged: (v) => setState(() => _autoPrint = v ?? true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Print thermal receipt upon saving',
                        style: TextStyle(fontSize: 12, color: AppColors.textPrimary, fontWeight: FontWeight.w500),
                      ),
                    ),
                    const Icon(Icons.print_outlined, size: 16, color: AppColors.primary),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickAdvanceChip(String label, double amount) {
    return InkWell(
      onTap: () {
        setState(() {
          _advancePaidCtrl.text = amount.toStringAsFixed(0);
        });
      },
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary),
        ),
      ),
    );
  }

  Widget _buildCapacityDatePill({
    required String label,
    required DateTime targetDate,
    required int normalSuits,
    required int urgentSuits,
    required int totalSuits,
  }) {
    final isSelected = _deliveryDate.year == targetDate.year &&
        _deliveryDate.month == targetDate.month &&
        _deliveryDate.day == targetDate.day;

    final isFull = totalSuits >= 6 || (!_isUrgent && normalSuits >= 5);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _handleDateSelection(targetDate),
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.gold : (isFull ? const Color(0xFFFBF4F4) : AppColors.surface),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? AppColors.goldDark
                  : (isFull ? Colors.red.shade200 : const Color(0xFFD4CDC0)),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? AppColors.primaryDark : AppColors.primary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 1),
              Text(
                totalSuits >= 6
                    ? 'Full'
                    : (normalSuits >= 5 ? '5/5 • Urg' : '$normalSuits/5'),
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: totalSuits >= 6
                      ? Colors.red.shade700
                      : (normalSuits >= 5 ? Colors.orange.shade800 : AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
