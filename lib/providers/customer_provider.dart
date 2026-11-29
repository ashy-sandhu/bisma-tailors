import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../core/database/database_helper.dart';
import '../core/repositories/customer_repository.dart';
import '../models/customer_model.dart';
import '../models/measurement_model.dart';

class CustomerProvider with ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;
  final CustomerRepository _repo = CustomerRepository.instance;

  List<CustomerModel> _customers = [];
  List<CustomerModel> get customers => _customers;

  CustomerModel? _selectedCustomer;
  CustomerModel? get selectedCustomer => _selectedCustomer;

  MeasurementModel? _selectedCustomerMeasurement;
  MeasurementModel? get selectedCustomerMeasurement => _selectedCustomerMeasurement;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  Future<void> loadCustomers({String? query}) async {
    _isLoading = true;
    _searchQuery = query ?? '';
    notifyListeners();

    try {
      _customers = await _repo.getCustomers(query: query);
    } catch (e) {
      debugPrint('Error loading customers: $e');
      try {
        _customers = await _db.getAllCustomers(searchQuery: query);
      } catch (_) {
        _customers = [];
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<CustomerModel> createCustomer({
    required String name,
    required String phone,
    String? alternatePhone,
    String? address,
    MeasurementModel? measurements,
    bool allowDuplicate = false,
  }) async {
    final customer = CustomerModel(
      uuid: const Uuid().v4(),
      name: name.trim(),
      phone: phone.trim(),
      alternatePhone: alternatePhone?.trim(),
      address: address?.trim(),
    );

    final saved = await _repo.createCustomer(
      customer,
      measurements: measurements,
      allowDuplicate: allowDuplicate,
    );

    _customers.removeWhere((c) => (saved.id != null && c.id == saved.id) || (saved.uuid.isNotEmpty && c.uuid == saved.uuid));
    _customers.insert(0, saved);
    _selectedCustomer = saved;
    notifyListeners();
    return saved;
  }

  Future<void> selectCustomer(CustomerModel customer) async {
    _selectedCustomer = customer;
    if (customer.id != null) {
      _selectedCustomerMeasurement = await _db.getMeasurementByCustomerId(customer.id!);
      notifyListeners();

      // Zero-latency background check with server
      _repo.getCustomerWithLatestMeasurements(customer.id!, customer.phone).then((freshMeas) {
        if (freshMeas != null && _selectedCustomer?.id == customer.id) {
          _selectedCustomerMeasurement = freshMeas;
          notifyListeners();
        }
      });
    } else {
      _selectedCustomerMeasurement = null;
      notifyListeners();
    }
  }

  void clearSelection() {
    _selectedCustomer = null;
    _selectedCustomerMeasurement = null;
    notifyListeners();
  }

  Future<void> refreshSelectedCustomerMeasurements() async {
    if (_selectedCustomer?.id != null) {
      final freshMeas = await _repo.getCustomerWithLatestMeasurements(
        _selectedCustomer!.id!,
        _selectedCustomer!.phone,
      );
      if (freshMeas != null) {
        _selectedCustomerMeasurement = freshMeas;
        notifyListeners();
      }
    }
  }

  Future<void> saveCustomerMeasurement(MeasurementModel measurement, {String? phone}) async {
    final targetPhone = phone ?? _selectedCustomer?.phone ?? '';
    final saved = await _repo.saveCustomerMeasurements(measurement.customerId, targetPhone, measurement);
    _selectedCustomerMeasurement = saved;
    notifyListeners();
  }

  Future<CustomerModel> updateCustomer(CustomerModel customer) async {
    final updated = await _repo.updateCustomer(customer);
    final idx = _customers.indexWhere((c) => c.id == customer.id);
    if (idx != -1) {
      _customers[idx] = updated;
    }
    if (_selectedCustomer?.id == customer.id) {
      _selectedCustomer = updated;
    }
    notifyListeners();
    return updated;
  }

  Future<void> deleteCustomer(dynamic customerOrId) async {
    CustomerModel? cust;
    int? custId;

    if (customerOrId is CustomerModel) {
      cust = customerOrId;
      custId = cust.id;
    } else if (customerOrId is int) {
      custId = customerOrId;
      cust = await _db.getCustomerById(custId);
    }

    if (cust != null) {
      await _repo.deleteCustomer(cust);
    } else if (custId != null) {
      await _db.deleteCustomer(custId);
    }

    if (custId != null) {
      _customers.removeWhere((c) => c.id == custId);
      if (_selectedCustomer?.id == custId) {
        _selectedCustomer = null;
        _selectedCustomerMeasurement = null;
      }
      notifyListeners();
    }
  }
}
