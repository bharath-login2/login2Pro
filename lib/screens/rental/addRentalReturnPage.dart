import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:intl/intl.dart';
import 'package:login2/core/common.dart';
import 'package:login2/models/expense/customerListModel.dart';
import 'package:login2/models/rental/rentalCustomerLocations.dart';
import 'package:login2/models/rental/rentIdByCustomerReturnModel.dart';
import 'package:login2/models/rental/rentalCollectedByStaffList.dart';
import 'package:login2/models/rental/returnDetailsRentalModel.dart';
import 'package:login2/models/rental/staffRateListModel.dart';
import 'package:login2/service/service.dart';

class AddRentalReturnPage extends StatefulWidget {
  final String? customerId;
  final String? customerName;
  final String? locationId;
  final String? rentId;
  final String? customerStaffId;
  final String? customerStaffName;
  final String? returnId;
  final String? issueDate;
  final String? invoiceNumber;
  const AddRentalReturnPage({
    super.key,
    this.customerId,
    this.customerName,
    this.locationId,
    this.rentId,
    this.customerStaffId,
    this.customerStaffName,
    this.returnId,
    this.issueDate,
    this.invoiceNumber,
  });

  @override
  State<AddRentalReturnPage> createState() => _AddRentalReturnPageState();
}

class _AddRentalReturnPageState extends State<AddRentalReturnPage> {
  final HttpService _httpService = HttpService();
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _returnDateController = TextEditingController();
  final TextEditingController _invoiceDateController = TextEditingController();
  final TextEditingController _otherExpensesController =
      TextEditingController(text: "0");
  final TextEditingController _loadingChargesController =
      TextEditingController(text: "0");
  final TextEditingController _transportationChargesController =
      TextEditingController(text: "0");
  final TextEditingController _discountController =
      TextEditingController(text: "0");
  final TextEditingController _damagedChargesController =
      TextEditingController(text: "0.00");
  final TextEditingController _missingChargesController =
      TextEditingController(text: "0.00");
  final TextEditingController _rentReturnIdController =
      TextEditingController(text: "#RRN");
  final TextEditingController _invoiceNoController =
      TextEditingController(text: "#");
  String? _selectedCustomerId;
  String? _selectedCustomerName = "Customer";
  String? _selectedCustomerStaffName = "Customer Staff";
  String? _selectedLocationId;
  List<CustomerExp> _customers = [];
  List<LocationData> _locations = [];
  List<RentIssueItem> _rentalIssues = [];
  List<RentalReturnRow> _productRows = [RentalReturnRow()];
  List<RentalAddonReturnRow> _addonReturnRows = [];
  List<StaffRate> _staffRates = [];
  List<RentalReturnLabourRow> _labourRows = [];
  double _labourTotal = 0.0;
  String _workTypeName = '';
  List<Staff> _customerStaff = [];
  String? _selectedRentId;
  String? _selectedStaffId;
  String? _selectedPaymentStatus = 'Unpaid';
  String? _selectedPaymentMethod = 'Cash';
  String? _paymentCollectedByStaffId;
  String? _paymentStaffName = "Select Staff";
  ReturnDetailsData? _details;
  List<String> _paymentStatuses = ['Unpaid', 'Paid', 'Partial'];
  final List<String> _paymentMethods = ['Cash', 'Bank'];
  List<dynamic> _generalStaff = [];
  double _grandTotal = 0.0;
  double _invoiceAmount = 0.0;
  double _balanceAmount = 0.0;
  bool _isLoading = false;
  bool _isSubmitting = false;
  bool _autoFillDamageCharge = false;
  bool _autoFillMissingCharge = false;
  final Map<String, Map<String, String>> _savedEditItemCharges = {};
  final TextEditingController _totalPaidAmountController =
      TextEditingController(text: "0.00");
  final TextEditingController _remarksController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.customerId != null) {
      _selectedCustomerId = widget.customerId;
      _selectedCustomerName = widget.customerName ?? "Customer";
      _selectedCustomerStaffName = widget.customerStaffName ?? "Customer Staff";
      _selectedStaffId = widget.customerStaffId;
    }
    if (widget.locationId != null) {
      _selectedLocationId = widget.locationId;
    }
    if (widget.rentId != null) {
      _selectedRentId = widget.rentId;
    }

    _returnDateController.text =
        DateFormat('dd-MM-yyyy').format(DateTime.now());

    if (widget.issueDate != null && widget.issueDate!.isNotEmpty) {
      _invoiceDateController.text = _formatDate(widget.issueDate!);
    } else {
      _invoiceDateController.text =
          DateFormat('dd-MM-yyyy').format(DateTime.now());
    }

    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      await Future.wait([
        _loadCustomers(),
        _loadGeneralStaff(),
        _loadStaffRates(),
        _loadRentalChargeSettings(),
      ]);

      if (widget.returnId != null) {
        await _loadEditDetails();
      } else if (_selectedCustomerId != null) {
        await _loadLocations();
        await _loadCustomerStaff();
        if (_selectedLocationId != null) {
          await _loadRentIds();
          if (_selectedRentId != null) {
            await _fetchReturnDetails();
          }
        }
      }
    } catch (e) {
      log('Error loading data: $e');
    }
    setState(() => _isLoading = false);
  }

  int _parseIntSafe(dynamic val) {
    if (val == null) return 0;
    if (val is int) return val;
    if (val is num) return val.toInt();
    final s = val.toString().trim();
    return int.tryParse(s) ?? double.tryParse(s)?.toInt() ?? 0;
  }

  Future<void> _loadEditDetails() async {
    final response = await HttpService.getRentReturnList(widget.returnId!);
    if (response != null && response.status) {
      final data = response.data.rentReturn;
      setState(() {
        _selectedCustomerId = data.customerId;
        _selectedCustomerName = data.customerName;
        _selectedLocationId = data.locationId;
        _selectedRentId = data.rentId;
        _returnDateController.text = _formatDate(data.returnDate);
        _invoiceDateController.text = _formatDate(data.issuedDate);
        _otherExpensesController.text = data.otherExpenses;
        _invoiceNoController.text = data.invoiceNo;
        _rentReturnIdController.text = data.returnNo;
        _grandTotal = double.tryParse(data.grandTotal) ?? 0.0;

        _savedEditItemCharges.clear();
        for (final item in response.data.items) {
          if (item.itemId.isNotEmpty) {
            _savedEditItemCharges[item.itemId] = {
              'damaged': item.damaged,
              'missing': item.missing,
              'damage_charge': item.damageCharge,
              'missing_charge': item.missingCharge,
            };
          }
        }
        _productRows = response.data.items.map((item) {
          final int qtyRented = _parseIntSafe(item.qtyRented);
          final int returning = _parseIntSafe(item.returning);
          final int damaged = _parseIntSafe(item.damaged);
          final int missing = _parseIntSafe(item.missing);
          final int effectiveMax =
              qtyRented > 0 ? qtyRented : (returning + damaged + missing);

          final row = RentalReturnRow()
            ..selectedProductId = item.itemId
            ..productName = item.productName
            ..unitPrice = double.tryParse(item.ratePerDay) ?? 0.0
            ..purchasePrice = item.purchasePrice
            ..returningQty = returning
            ..damagedQty = damaged
            ..missingQty = missing
            ..issuedQty = effectiveMax
            ..maxQty = effectiveMax
            ..isReturning = returning > 0
            ..isDamaged = damaged > 0
            ..isMissing = missing > 0
            ..ratePerDayController.text = item.ratePerDay
            ..noOfDaysController.text = item.days
            ..totalController.text = item.total;

          if (!_autoFillDamageCharge && item.damageCharge.trim().isNotEmpty) {
            row.damageChargeController.text = item.damageCharge.trim();
          }
          if (!_autoFillMissingCharge && item.missingCharge.trim().isNotEmpty) {
            row.missingChargeController.text = item.missingCharge.trim();
          }
          _recalculateRowInternal(row);
          return row;
        }).toList();
      });

      await Future.wait([
        _loadLocations(),
        _loadCustomerStaff(),
        _loadRentIds(),
      ]);
      await _fetchReturnDetails();

      _syncChargesToSummary();
    }
  }

  Future<void> _loadCustomers() async {
    final data = await HttpService.getCustomers();
    if (data != null && data.status) {
      setState(() => _customers = data.data);
    }
  }

  Future<void> _loadStaffRates() async {
    try {
      final data = await HttpService.getStaffRates();
      if (data != null && data.status && mounted) {
        setState(() => _staffRates = data.data);
      }
    } catch (e) {
      log('Error loading staff rates: $e');
    }
  }

  Future<void> _loadRentalChargeSettings() async {
    try {
      final settings = await HttpService.getRentalChargeSettings();
      if (!mounted) return;
      setState(() {
        _autoFillDamageCharge = settings['auto_fill_damage_charge'] == true;
        _autoFillMissingCharge = settings['auto_fill_missing_charge'] == true;
      });
    } catch (e) {
      log('Error loading rental charge settings: $e');
    }
  }

  Future<void> _fetchRentIssueLabours(String rentId) async {
    if (rentId.trim().isEmpty) return;
    try {
      final response = await HttpService.rentIssueDetails(rentId.trim());
      if (!mounted) return;
      if (response != null && response.status) {
        final labours = response.data.labours;
        final List<RentalReturnLabourRow> populated = [];
        for (final labour in labours) {
          final row = RentalReturnLabourRow();
          row.id = labour.id.trim().isNotEmpty ? labour.id.trim() : null;
          row.selectedLabourId =
              labour.labourId.trim().isNotEmpty ? labour.labourId.trim() : null;
          if (labour.labourName.trim().isNotEmpty) {
            row.labourName = labour.labourName.trim();
          } else if (row.selectedLabourId != null) {
            final staffMatch = _staffRates.firstWhere(
              (s) => s.id == row.selectedLabourId,
              orElse: () =>
                  StaffRate(id: '', name: '', hourlyRate: '', dailyRate: ''),
            );
            row.labourName =
                staffMatch.name.isNotEmpty ? staffMatch.name : null;
          }
          final rt = labour.rateType.trim().toLowerCase();
          row.rateType = (rt == 'hourly' || rt == 'daily') ? rt : 'daily';
          row.rateController.text = labour.rate;
          row.durationController.text = labour.duration;
          row.amountController.text = labour.amount;
          row.paidAmountController.text = labour.paidAmount;
          row.chargedReturnId = labour.chargedReturnId;
          populated.add(row);
        }

        final oldRows = List<RentalReturnLabourRow>.from(_labourRows);
        setState(() {
          _labourRows = populated;
          _labourTotal = populated.fold<double>(
            0.0,
            (sum, r) => sum + (double.tryParse(r.amountController.text) ?? 0.0),
          );
          _workTypeName = response.data.rentIssue.workTypeName;
        });
        SchedulerBinding.instance.addPostFrameCallback((_) {
          for (final r in oldRows) {
            r.dispose();
          }
        });
      }
    } catch (e) {
      log('Error fetching rent issue labours: $e');
    }
  }

  void _recalculateLabourRow(RentalReturnLabourRow row) {
    final rate = double.tryParse(row.rateController.text) ?? 0.0;
    final duration = double.tryParse(row.durationController.text) ?? 0.0;
    row.amountController.text = (rate * duration).toStringAsFixed(2);
    _recalculateLabourTotal();
  }

  void _recalculateLabourTotal() {
    double total = 0.0;
    for (final row in _labourRows) {
      if (row.selectedLabourId == null && (row.labourName ?? '').isEmpty) {
        continue;
      }
      total += double.tryParse(row.amountController.text) ?? 0.0;
    }
    setState(() {
      _labourTotal = total;
    });
  }

  Future<void> _loadLocations() async {
    if (_selectedCustomerId == null) return;
    final data =
        await HttpService.getRentalCustomerLocations(_selectedCustomerId!);
    if (data != null && data.status) {
      setState(() => _locations = data.data);
    }
  }

  Future<void> _loadRentIds() async {
    if (_selectedCustomerId == null || _selectedLocationId == null) return;

    setState(() => _isLoading = true);
    try {
      final data = await HttpService.getRentIdsByCustomer(
          _selectedCustomerId!, _selectedLocationId!);
      if (data != null && data.status) {
        setState(() {
          _rentalIssues = data.data;
          if (_selectedRentId != null &&
              !_rentalIssues.any((issue) => issue.id == _selectedRentId)) {
            if (widget.returnId == null) {
              _selectedRentId = null;
              _productRows = [RentalReturnRow()];
              _addonReturnRows = [];
              _details = null;
            }
          }
        });
      }
    } catch (e) {
      log('Error loading rent IDs: $e');
    }
    setState(() => _isLoading = false);
  }

  Future<void> _loadCustomerStaff() async {
    if (_selectedCustomerId == null) return;
    try {
      final data =
          await HttpService.getCollectedStaffRentalList(_selectedCustomerId!);
      if (data != null && data.status) {
        setState(() {
          _customerStaff = data.data;
        });
      }
    } catch (e) {
      log('Error loading customer staff: $e');
    }
  }

  Future<void> _loadGeneralStaff() async {
    try {
      final data = await HttpService.getStaffs();
      if (data != null && data.status) {
        setState(() {
          _generalStaff = data.data;
        });
      }
    } catch (e) {
      log('Error loading general staff: $e');
    }
  }

  Future<void> _fetchReturnDetails() async {
    if (_selectedCustomerId == null ||
        _selectedLocationId == null ||
        _selectedRentId == null) return;
    setState(() => _isLoading = true);
    try {
      final data = await HttpService.getReturnDetails(
        _selectedCustomerId!,
        _selectedLocationId!,
        _selectedRentId!,
      );

      if (data != null && data.status) {
        setState(() {
          _details = data.data;
          _invoiceDateController.text = _formatDate(_details!.issuedDate);
          final String issuedDateStr = data.data.issuedDate;

          final bool isEditMode = widget.returnId != null;
          final bool hasExistingEditRows = isEditMode &&
              _productRows.any((r) =>
                  r.selectedProductId != null &&
                  r.selectedProductId!.trim().isNotEmpty);

          if (hasExistingEditRows) {
            // Preserve edit_rent_return product quantities/fields and enrich purchasePrice if needed
            for (final row in _productRows) {
              ReturnItem? matched;
              for (final item in data.data.items) {
                if (item.productId == row.selectedProductId ||
                    item.id == row.selectedProductId) {
                  matched = item;
                  break;
                }
              }
              if (matched != null) {
                if (row.purchasePrice <= 0 && matched.purchasePrice > 0) {
                  row.purchasePrice = matched.purchasePrice;
                }
                if (row.issuedQty <= 0 && matched.qty > 0) {
                  row.issuedQty = matched.qty;
                  row.maxQty = matched.qty;
                }
              }
              _recalculateRowInternal(row);
            }
          } else {
            _productRows = data.data.items.map((item) {
              final saved = isEditMode
                  ? (_savedEditItemCharges[item.id] ??
                      _savedEditItemCharges[item.productId])
                  : null;
              final int initialReturningQty = isEditMode ? item.returnedQty : 0;
              final int initialDamagedQty =
                  isEditMode ? _parseIntSafe(saved?['damaged']) : 0;
              final int initialMissingQty =
                  isEditMode ? _parseIntSafe(saved?['missing']) : 0;
              final int maxAvailableQty = isEditMode
                  ? (item.qty > 0
                      ? item.qty
                      : (item.qtyRemaining +
                          item.returnedQty +
                          initialDamagedQty +
                          initialMissingQty))
                  : item.qtyRemaining;
              final row = RentalReturnRow()
                ..selectedProductId = item.id
                ..productName = item.productName
                ..unitPrice = double.tryParse(item.unitPrice) ?? 0.0
                ..purchasePrice = item.purchasePrice
                ..issuedQty = item.qty
                ..maxQty = maxAvailableQty
                ..returningQty = initialReturningQty
                ..damagedQty = initialDamagedQty
                ..missingQty = initialMissingQty
                ..isReturning = initialReturningQty > 0
                ..isDamaged = initialDamagedQty > 0
                ..isMissing = initialMissingQty > 0
                ..noOfDaysController.text = _calculateDuration(issuedDateStr);

              row.ratePerDayController.text = row.unitPrice.toStringAsFixed(2);
              if (!_autoFillDamageCharge) {
                final savedDamageCharge =
                    (saved?['damage_charge'] ?? '').trim();
                row.damageChargeController.text =
                    savedDamageCharge.isNotEmpty ? savedDamageCharge : "0.00";
              }
              if (!_autoFillMissingCharge) {
                final savedMissingCharge =
                    (saved?['missing_charge'] ?? '').trim();
                row.missingChargeController.text =
                    savedMissingCharge.isNotEmpty ? savedMissingCharge : "0.00";
              }
              _recalculateRowInternal(row);
              return row;
            }).toList();
          }

          if (_productRows.isEmpty) {
            _productRows = [RentalReturnRow()];
          }

          _addonReturnRows = data.data.addonProducts.map((addon) {
            final aRow = RentalAddonReturnRow()
              ..id = addon.id
              ..productId = addon.productId
              ..productName = addon.productName
              ..totalQty = addon.qty
              ..alreadyReturned = addon.alreadyReturned.toDouble()
              ..returningQty = 0
              ..damagedQty = 0
              ..missingQty = 0;
            aRow.returningController.text = "0";
            aRow.damagedController.text = "0";
            aRow.missingController.text = "0";
            return aRow;
          }).toList();

          _otherExpensesController.text =
              _details!.otherExpenses.toStringAsFixed(0);
          _loadingChargesController.text =
              _details!.loadingCharges.toStringAsFixed(0);
          _transportationChargesController.text =
              _details!.transportationCharges.toStringAsFixed(0);

          _syncChargesToSummary();
        });
      }
      await _fetchRentIssueLabours(_selectedRentId!);
    } catch (e) {
      log('Error fetching return details: $e');
    }
    setState(() => _isLoading = false);
  }

  String _calculateDuration(String? issuedDateStr) {
    if (issuedDateStr == null || issuedDateStr.isEmpty) return "1";
    try {
      final DateFormat formatter = DateFormat('dd-MM-yyyy');
      final DateTime issuedDate = formatter.parse(issuedDateStr);
      final DateTime returnDate = formatter.parse(_returnDateController.text);
      final int days = returnDate.difference(issuedDate).inDays;
      return (days < 1 ? 1 : days).toString();
    } catch (e) {
      return "1";
    }
  }

  void _recalculateRowInternal(RentalReturnRow row) {
    final quantity =
        (row.returningQty + row.damagedQty + row.missingQty).toDouble();
    final ratePerDay = double.tryParse(row.ratePerDayController.text) ?? 0;
    final noOfDays = double.tryParse(row.noOfDaysController.text) ?? 0;
    final grossAmount = quantity * ratePerDay * noOfDays;
    row.grossAmountController.text = grossAmount.toStringAsFixed(2);

    final gstPercent = double.tryParse(row.gstPercentController.text) ?? 18.0;
    final gstAmount = grossAmount * (gstPercent / 100);
    row.gstAmountController.text = gstAmount.toStringAsFixed(2);

    row.totalController.text = grossAmount.toStringAsFixed(2);

    if (_autoFillDamageCharge) {
      final double autoDamage = (row.isDamaged && row.damagedQty > 0)
          ? row.purchasePrice * row.damagedQty
          : 0.0;
      row.damageChargeController.text = autoDamage.toStringAsFixed(2);
    }
    if (_autoFillMissingCharge) {
      final double autoMissing = (row.isMissing && row.missingQty > 0)
          ? row.purchasePrice * row.missingQty
          : 0.0;
      row.missingChargeController.text = autoMissing.toStringAsFixed(2);
    }
  }

  void _syncChargesToSummary() {
    double totalDamaged = 0.0;
    double totalMissing = 0.0;
    for (final row in _productRows) {
      totalDamaged += double.tryParse(row.damageChargeController.text) ?? 0.0;
      totalMissing += double.tryParse(row.missingChargeController.text) ?? 0.0;
    }
    _damagedChargesController.text = totalDamaged.toStringAsFixed(2);
    _missingChargesController.text = totalMissing.toStringAsFixed(2);
    _calculateSummary();
  }

  void _recalculateRow(int index) {
    _recalculateRowInternal(_productRows[index]);
    _calculateSummary();
  }

  void _calculateSummary() {
    double totalAmount = 0;
    for (final row in _productRows) {
      totalAmount += double.tryParse(row.totalController.text) ?? 0;
    }
    final otherExpenses = double.tryParse(_otherExpensesController.text) ?? 0;
    final discount = double.tryParse(_discountController.text) ?? 0;
    final loadingCharges = double.tryParse(_loadingChargesController.text) ?? 0;
    final transportationCharges =
        double.tryParse(_transportationChargesController.text) ?? 0;
    final damagedCharges = double.tryParse(_damagedChargesController.text) ?? 0;
    final missingCharges = double.tryParse(_missingChargesController.text) ?? 0;

    final invoiceAmount = totalAmount +
        otherExpenses +
        loadingCharges +
        transportationCharges +
        damagedCharges +
        missingCharges -
        discount;

    final paidAmount = double.tryParse(_totalPaidAmountController.text) ?? 0;
    final balanceAmount = invoiceAmount - paidAmount;

    setState(() {
      _grandTotal = totalAmount;
      _invoiceAmount = invoiceAmount < 0 ? 0.0 : invoiceAmount;
      _balanceAmount = balanceAmount < 0 ? 0.0 : balanceAmount;
    });
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields')),
      );
      return;
    }

    bool hasProductAction = _productRows.any((row) =>
        row.returningQty > 0 || row.damagedQty > 0 || row.missingQty > 0);
    bool hasAddonAction = _addonReturnRows.any((row) =>
        row.returningQty > 0 || row.damagedQty > 0 || row.missingQty > 0);

    if (!hasProductAction && !hasAddonAction) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'At least one Returning, Damaged, or Missing quantity is required.')),
      );
      return;
    }

    for (final row in _productRows) {
      if (row.selectedProductId == null) continue;
      final totalEntered = row.returningQty + row.damagedQty + row.missingQty;
      if (row.maxQty > 0 && totalEntered > row.maxQty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Total quantity ($totalEntered) for ${row.productName ?? "product"} cannot exceed allowed quantity (${row.maxQty}).',
            ),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    if (_selectedPaymentStatus == 'Paid' ||
        _selectedPaymentStatus == 'Partial') {
      if (_paymentCollectedByStaffId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Please select Payment Collected By staff')),
        );
        return;
      }
      if (_selectedPaymentMethod == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select Payment Method')),
        );
        return;
      }
      if (_selectedPaymentStatus == 'Partial') {
        double paidAmount =
            double.tryParse(_totalPaidAmountController.text) ?? 0;
        if (paidAmount <= 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text(
                    'Please enter a valid Paid Amount for Partial payment')),
          );
          return;
        }
      }
    }

    setState(() => _isSubmitting = true);
    try {
      Map<String, dynamic> formData = {
        'token': await Common.getSharedPref('token'),
        'customer_id': _selectedCustomerId,
        'rent_id': _selectedRentId,
        'staff_id': _selectedStaffId,
        'return_date': _returnDateController.text,
        'invoice_date': _invoiceDateController.text,
        'invoice_number': widget.invoiceNumber ?? "",
        'location': _selectedLocationId,
        'other_expenses': _otherExpensesController.text,
        'loading_charges': _loadingChargesController.text,
        'transportation_charges': _transportationChargesController.text,
        'discount': _discountController.text,
        'damaged_charges': _damagedChargesController.text,
        'missing_charges': _missingChargesController.text,
        'grand_total': _grandTotal.toStringAsFixed(2),
        'invoice_amount': _invoiceAmount.toStringAsFixed(2),
        'balance_amount': _balanceAmount.toStringAsFixed(2),
        'payment_status': _selectedPaymentStatus,
        'total_paid_amount': _totalPaidAmountController.text,
        'payment_method': _selectedPaymentMethod,
        'payment_collected_by': _paymentCollectedByStaffId,
        'remarks': _remarksController.text,
        'products': _productRows
            .where((row) => row.selectedProductId != null)
            .map((row) => {
                  'material_id': row.selectedProductId,
                  'quantity': row.issuedQty.toString(),
                  'returning_quantity': row.returningQty.toString(),
                  'damaged_quantity': row.damagedQty.toString(),
                  'missing_quantity': row.missingQty.toString(),
                  'rate_per_day': row.ratePerDayController.text,
                  'no_of_days': row.noOfDaysController.text,
                  'gross_amount': row.grossAmountController.text,
                  'gst_percent': row.gstPercentController.text,
                  'gst_amount': row.gstAmountController.text,
                  'total': row.totalController.text,
                  'returning': row.isReturning ? '1' : '0',
                  'damaged': row.isDamaged ? '1' : '0',
                  'missing': row.isMissing ? '1' : '0',
                  'damage_charge':
                      row.damageChargeController.text.trim().isNotEmpty
                          ? row.damageChargeController.text.trim()
                          : '0.00',
                  'missing_charge':
                      row.missingChargeController.text.trim().isNotEmpty
                          ? row.missingChargeController.text.trim()
                          : '0.00',
                })
            .toList(),
        'addon_products': _addonReturnRows
            .where((row) => row.productId != null)
            .map((row) => {
                  'id': row.id,
                  'product_id': row.productId,
                  'quantity': row.totalQty.toInt().toString(),
                  'returning_qty': row.returningQty.toString(),
                  'damaged_qty': row.damagedQty.toString(),
                  // 'missing_qty': row.missingQty.toString(),
                  // 'returning': row.returningQty > 0 ? '1' : '0',
                  // 'damaged': row.damagedQty > 0 ? '1' : '0',
                  // 'missing': row.missingQty > 0 ? '1' : '0',
                })
            .toList(),
        'labour_total': _labourTotal.toStringAsFixed(2),
        'labours': _labourRows
            .where((row) =>
                row.selectedLabourId != null &&
                row.selectedLabourId!.trim().isNotEmpty)
            .map((row) => {
                  if (row.id != null && row.id!.isNotEmpty) 'id': row.id,
                  'labour_id': row.selectedLabourId,
                  'labour_name': row.labourName ?? '',
                  'rate': row.rateController.text,
                  'labour_rate': row.rateController.text,
                  'rate_type': row.rateType,
                  'duration': row.durationController.text,
                  'labour_return_duration': row.durationController.text,
                  'amount': row.amountController.text,
                  'paid_amount': row.paidAmountController.text.trim().isNotEmpty
                      ? row.paidAmountController.text.trim()
                      : '0.00',
                })
            .toList(),
      };

      log("Submitting Rental Return FormData: $formData");

      if (widget.returnId != null) {
        formData['return_id'] = widget.returnId;
      }

      final response = widget.returnId != null
          ? await HttpService.updateRentalReturn(formData)
          : await HttpService.createRentalReturn(formData);

      if (response != null && response['status'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.returnId != null
                ? 'Rental Return updated successfully'
                : 'Rental Return created successfully'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text(response?['message'] ?? 'Failed to process rental return'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      log('Error submitting form: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  String _formatDate(String dateStr) {
    if (dateStr.isEmpty) return "";
    try {
      DateTime dateTime;
      if (dateStr.contains(" ")) {
        // Handle yyyy-MM-dd HH:mm:ss
        dateTime = DateFormat("yyyy-MM-dd HH:mm:ss").parse(dateStr);
      } else if (dateStr.contains("-")) {
        List<String> parts = dateStr.split("-");
        if (parts[0].length == 4) {
          // yyyy-MM-dd
          dateTime = DateFormat("yyyy-MM-dd").parse(dateStr);
        } else {
          // dd-MM-yyyy
          dateTime = DateFormat("dd-MM-yyyy").parse(dateStr);
        }
      } else {
        dateTime = DateTime.parse(dateStr);
      }
      return DateFormat("dd-MM-yyyy").format(dateTime);
    } catch (e) {
      log("Error formatting date ($dateStr): $e");
      return dateStr;
    }
  }

  Widget _buildProductRow(int index) {
    final row = _productRows[index];
    final int totalSelectedQty =
        row.returningQty + row.damagedQty + row.missingQty;
    final int allowedQty = row.maxQty > 0 ? row.maxQty : row.issuedQty;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product Header + Issued / Accounted Quantity Badges
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: const Color(0xFF2a86c9).withOpacity(0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  color: Color(0xFF2a86c9),
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  row.productName ?? 'Product ${index + 1}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF2a86c9).withOpacity(0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Issued: ${row.issuedQty}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2a86c9),
                  ),
                ),
              ),
              if (allowedQty > 0) ...[
                const SizedBox(width: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: totalSelectedQty > allowedQty
                        ? Colors.red.withOpacity(0.12)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$totalSelectedQty/$allowedQty',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: totalSelectedQty > allowedQty
                          ? Colors.red
                          : const Color(0xFF475569),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          // Status Toggle Pills (Returning / Damaged / Missing)
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _buildStatusToggleChip(
                label: 'Returning',
                selected: row.isReturning,
                activeColor: const Color(0xFF2a86c9),
                onTap: () {
                  setState(() {
                    row.isReturning = !row.isReturning;
                    if (!row.isReturning) {
                      row.returningQty = 0;
                      _recalculateRowInternal(row);
                      _syncChargesToSummary();
                    }
                  });
                },
              ),
              _buildStatusToggleChip(
                label: 'Damaged',
                selected: row.isDamaged,
                activeColor: const Color(0xFFD97706),
                onTap: () {
                  setState(() {
                    row.isDamaged = !row.isDamaged;
                    if (!row.isDamaged) {
                      row.damagedQty = 0;
                      if (_autoFillDamageCharge) {
                        row.damageChargeController.text = '0.00';
                      }
                      _recalculateRowInternal(row);
                      _syncChargesToSummary();
                    }
                  });
                },
              ),
              _buildStatusToggleChip(
                label: 'Missing',
                selected: row.isMissing,
                activeColor: const Color(0xFFDC2626),
                onTap: () {
                  setState(() {
                    row.isMissing = !row.isMissing;
                    if (!row.isMissing) {
                      row.missingQty = 0;
                      if (_autoFillMissingCharge) {
                        row.missingChargeController.text = '0.00';
                      }
                      _recalculateRowInternal(row);
                      _syncChargesToSummary();
                    }
                  });
                },
              ),
            ],
          ),
          if (row.isReturning || row.isDamaged || row.isMissing) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (row.isReturning)
                  _buildQuantitySelector(
                    'Returning Qty *',
                    row.returningQty,
                    (row.maxQty - row.damagedQty - row.missingQty)
                        .clamp(0, row.maxQty),
                    (val) => setState(() {
                      row.returningQty = val;
                      _recalculateRowInternal(row);
                      _syncChargesToSummary();
                    }),
                  ),
                if (row.isReturning && (row.isDamaged || row.isMissing))
                  const SizedBox(width: 6),
                if (row.isDamaged)
                  _buildQuantitySelector(
                    'Damaged Qty',
                    row.damagedQty,
                    (row.maxQty - row.returningQty - row.missingQty)
                        .clamp(0, row.maxQty),
                    (val) => setState(() {
                      row.damagedQty = val;
                      _recalculateRowInternal(row);
                      _syncChargesToSummary();
                    }),
                  ),
                if (row.isDamaged && row.isMissing) const SizedBox(width: 6),
                if (row.isMissing)
                  _buildQuantitySelector(
                    'Missing Qty',
                    row.missingQty,
                    (row.maxQty - row.returningQty - row.damagedQty)
                        .clamp(0, row.maxQty),
                    (val) => setState(() {
                      row.missingQty = val;
                      _recalculateRowInternal(row);
                      _syncChargesToSummary();
                    }),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              _buildCompactField('Rent Price', row.ratePerDayController, index,
                  readOnly: true),
              const SizedBox(width: 6),
              _buildCompactField('Days', row.noOfDaysController, index,
                  readOnly: true),
              const SizedBox(width: 6),
              _buildCompactField('Total', row.totalController, index,
                  readOnly: true),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildChargeCompactField(
                label: 'Damaged Charge',
                controller: row.damageChargeController,
                readOnly: _autoFillDamageCharge,
                showAutoTag: _autoFillDamageCharge,
                onChanged: (_) => _syncChargesToSummary(),
              ),
              const SizedBox(width: 8),
              _buildChargeCompactField(
                label: 'Missing Charge',
                controller: row.missingChargeController,
                readOnly: _autoFillMissingCharge,
                showAutoTag: _autoFillMissingCharge,
                onChanged: (_) => _syncChargesToSummary(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusToggleChip({
    required String label,
    required bool selected,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? activeColor.withOpacity(0.12)
              : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? activeColor : const Color(0xFFCBD5E1),
            width: selected ? 1.2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 15,
              color: selected ? activeColor : const Color(0xFF94A3B8),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? activeColor : const Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAutoTag() {
    return Container(
      margin: const EdgeInsets.only(left: 5),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: const Color(0xFF2a86c9).withOpacity(0.12),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: const Color(0xFF2a86c9).withOpacity(0.35),
          width: 0.8,
        ),
      ),
      child: const Text(
        'Auto',
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: Color(0xFF2a86c9),
        ),
      ),
    );
  }

  Widget _buildChargeCompactField({
    required String label,
    required TextEditingController controller,
    required bool readOnly,
    required bool showAutoTag,
    required ValueChanged<String> onChanged,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (showAutoTag) _buildAutoTag(),
            ],
          ),
          const SizedBox(height: 4),
          TextFormField(
            controller: controller,
            readOnly: readOnly,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(
              fontSize: 12,
              fontWeight: readOnly ? FontWeight.w600 : FontWeight.normal,
              color: readOnly ? Colors.black87 : Colors.black,
            ),
            decoration: InputDecoration(
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              filled: true,
              fillColor:
                  readOnly ? const Color(0xFFEBF1F5) : Colors.grey.shade50,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: Color(0xFF2a86c9)),
              ),
            ),
            onChanged: readOnly ? null : onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildQuantitySelector(
      String label, int value, int max, Function(int) onChanged) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label,
                  style: const TextStyle(
                      fontSize: 11,
                      color: Colors.grey,
                      fontWeight: FontWeight.bold)),
              if (max < 999)
                Text('/ $max',
                    style:
                        const TextStyle(fontSize: 10, color: Colors.blueGrey)),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: value > 0 ? () => onChanged(value - 1) : null,
                  icon: const Icon(Icons.remove_circle_outline,
                      size: 20, color: Colors.red),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                Text('$value',
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.bold)),
                IconButton(
                  onPressed: () {
                    if (value < max) {
                      onChanged(value + 1);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Cannot exceed available quantity'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.add_circle_outline,
                      size: 20, color: Colors.green),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactField(
      String label, TextEditingController controller, int index,
      {bool readOnly = false}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
          const SizedBox(height: 2),
          TextFormField(
            controller: controller,
            keyboardType: TextInputType.number,
            readOnly: readOnly,
            style: const TextStyle(fontSize: 12),
            decoration: InputDecoration(
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
            ),
            onChanged: readOnly ? null : (_) => _recalculateRow(index),
          ),
        ],
      ),
    );
  }

  Widget _buildAddonProductsSection() {
    if (_selectedRentId == null) {
      return const SizedBox.shrink();
    }

    if (_addonReturnRows.isEmpty) {
      return _buildSectionCard(
        title: 'Add-on Products',
        icon: Icons.extension,
        children: const [
          SizedBox(height: 10),
          Padding(
            padding: EdgeInsets.all(8.0),
            child: Text(
              'No add-on products available for this rental issue.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
          SizedBox(height: 6),
        ],
      );
    }

    return _buildSectionCard(
      title: 'Add-on Products',
      icon: Icons.extension,
      children: [
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final double minTableWidth =
                constraints.maxWidth > 580 ? constraints.maxWidth : 580.0;

            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: minTableWidth),
                child: Table(
                  columnWidths: const {
                    0: FixedColumnWidth(36), // Sl
                    1: FlexColumnWidth(2.2), // Product
                    2: FixedColumnWidth(65), // Quantity
                    3: FixedColumnWidth(75), // Already Returned
                    4: FixedColumnWidth(75), // Returning *
                    5: FixedColumnWidth(75), // Damaged
                    // 6: FixedColumnWidth(75), // Missing
                  },
                  border: TableBorder.all(color: Colors.grey.shade300),
                  children: [
                    TableRow(
                      decoration: BoxDecoration(color: Colors.grey.shade100),
                      children: [
                        _buildTableHeaderCell('Sl'),
                        _buildTableHeaderCell('Product'),
                        _buildTableHeaderCell('Quantity'),
                        _buildTableHeaderCell('Already Returned'),
                        _buildTableHeaderCell('Returning *', isMandatory: true),
                        _buildTableHeaderCell('Damaged'),
                        // _buildTableHeaderCell('Missing'),
                      ],
                    ),
                    ...List.generate(_addonReturnRows.length, (index) {
                      final row = _addonReturnRows[index];
                      final maxAvailable =
                          (row.totalQty - row.alreadyReturned).toInt();

                      return TableRow(
                        children: [
                          _buildTableCell('${index + 1}',
                              align: Alignment.center),
                          _buildTableCell(row.productName ?? ''),
                          _buildTableCell(row.totalQty.toStringAsFixed(2),
                              align: Alignment.center),
                          _buildTableCell('${row.alreadyReturned.toInt()}',
                              align: Alignment.center),
                          _buildTableInputCell(
                            row.returningController,
                            row.returningQty,
                            (maxAvailable - row.damagedQty - row.missingQty),
                            (val) {
                              setState(() {
                                row.returningQty = val;
                                _calculateSummary();
                              });
                            },
                          ),
                          _buildTableInputCell(
                            row.damagedController,
                            row.damagedQty,
                            (maxAvailable - row.returningQty - row.missingQty),
                            (val) {
                              setState(() {
                                row.damagedQty = val;
                                _calculateSummary();
                              });
                            },
                          ),
                          // _buildTableInputCell(
                          //   row.missingController,
                          //   row.missingQty,
                          //   (maxAvailable - row.returningQty - row.damagedQty),
                          //   (val) {
                          //     setState(() {
                          //       row.missingQty = val;
                          //       _calculateSummary();
                          //     });
                          //   },
                          // ),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildTableHeaderCell(String text, {bool isMandatory = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      child: Center(
        child: RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            text: text,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
            children: [
              if (isMandatory)
                const TextSpan(
                  text: ' *',
                  style:
                      TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTableCell(String text,
      {Alignment align = Alignment.centerLeft}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      alignment: align,
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, color: Colors.black87),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildTableInputCell(
    TextEditingController controller,
    int currentValue,
    int maxAvailable,
    Function(int) onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.all(4.0),
      child: Container(
        height: 34,
        alignment: Alignment.center,
        child: TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          decoration: InputDecoration(
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: const BorderSide(color: Color(0xFF2a86c9)),
            ),
          ),
          onChanged: (valStr) {
            int val = int.tryParse(valStr) ?? 0;
            if (val < 0) val = 0;
            int maxAllowed = maxAvailable < 0 ? 0 : maxAvailable;
            if (val > maxAllowed) {
              val = maxAllowed;
              controller.text = val.toString();
              controller.selection = TextSelection.fromPosition(
                TextPosition(offset: controller.text.length),
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content:
                      Text('Cannot exceed available quantity ($maxAllowed)'),
                  duration: const Duration(seconds: 1),
                ),
              );
            }
            onChanged(val);
          },
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    return _buildSectionCard(
      title: 'Summary',
      icon: Icons.summarize,
      children: [
        const SizedBox(height: 10),
        _buildSummaryGridRow('Grand Total', _grandTotal.toStringAsFixed(2),
            isReadOnly: true),
        const SizedBox(height: 8),
        _buildSummaryGridRow('Other Expenses', null,
            controller: _otherExpensesController),
        const SizedBox(height: 8),
        _buildSummaryGridRow(
            'Balance Amount', _balanceAmount.toStringAsFixed(2),
            isReadOnly: true),
        const SizedBox(height: 8),
        _buildSummaryGridRow('Discount', null, controller: _discountController),
        const SizedBox(height: 8),
        _buildSummaryGridRow('Loading charges', null,
            controller: _loadingChargesController),
        const SizedBox(height: 8),
        _buildSummaryGridRow('Transportation Charges', null,
            controller: _transportationChargesController),
        const SizedBox(height: 8),
        _buildSummaryGridRow(
          'Damaged Charges',
          _damagedChargesController.text,
          controller: _damagedChargesController,
          isReadOnly: _autoFillDamageCharge,
          showAutoTag: _autoFillDamageCharge,
        ),
        const SizedBox(height: 8),
        _buildSummaryGridRow(
          'Missing Charges',
          _missingChargesController.text,
          controller: _missingChargesController,
          isReadOnly: _autoFillMissingCharge,
          showAutoTag: _autoFillMissingCharge,
        ),
        const SizedBox(height: 8),
        _buildSummaryGridRow(
            'Invoice Amount', _invoiceAmount.toStringAsFixed(2),
            isReadOnly: true),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildSummaryGridRow(String label, String? displayValue,
      {TextEditingController? controller,
      bool isReadOnly = false,
      bool showAutoTag = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
              if (showAutoTag) _buildAutoTag(),
            ],
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 140,
          child: isReadOnly
              ? Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEBF1F5),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    displayValue ?? '0.00',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                )
              : TextFormField(
                  controller: controller,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    fillColor: Colors.white,
                    filled: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                  ),
                  onChanged: (_) => _calculateSummary(),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.returnId != null ? 'Edit Rent Return' : 'Add Rent Return',
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF2a86c9),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionCard(
                      title: 'Customer & Site',
                      isMandatory: true,
                      icon: Icons.person,
                      children: [
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: widget.returnId != null
                                    ? null
                                    : () => _showCustomerDialog(context),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 12),
                                  decoration: BoxDecoration(
                                    border:
                                        Border.all(color: Colors.grey.shade300),
                                    borderRadius: BorderRadius.circular(8),
                                    color: widget.returnId != null
                                        ? Colors.grey.shade100
                                        : Colors.grey.shade50,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _selectedCustomerName ?? "Customer",
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: _selectedCustomerId != null
                                                ? Colors.black
                                                : Colors.grey,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (widget.returnId == null)
                                        const Icon(Icons.arrow_drop_down,
                                            size: 20, color: Colors.grey),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                decoration: BoxDecoration(
                                  border:
                                      Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(8),
                                  color: widget.returnId != null
                                      ? Colors.grey.shade100
                                      : null,
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _locations.any(
                                            (l) => l.id == _selectedLocationId)
                                        ? _selectedLocationId
                                        : null,
                                    isExpanded: true,
                                    disabledHint: Text(
                                        _locations
                                            .firstWhere(
                                                (l) =>
                                                    l.id == _selectedLocationId,
                                                orElse: () => LocationData(
                                                    id: '',
                                                    locationName: 'Site',
                                                    customerId: ""))
                                            .locationName,
                                        style: const TextStyle(fontSize: 12)),
                                    hint: const Text('Site',
                                        style: TextStyle(fontSize: 12)),
                                    icon: const Icon(Icons.arrow_drop_down,
                                        size: 20),
                                    items: _locations.map((location) {
                                      return DropdownMenuItem<String>(
                                        value: location.id,
                                        child: Text(location.locationName,
                                            style:
                                                const TextStyle(fontSize: 12)),
                                      );
                                    }).toList(),
                                    onChanged: widget.returnId != null
                                        ? null
                                        : (value) {
                                            setState(() {
                                              _selectedLocationId = value;
                                              _selectedRentId = null;
                                              _rentalIssues = [];
                                            });
                                            if (value != null) {
                                              _loadRentIds();
                                            }
                                          },
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                decoration: BoxDecoration(
                                  border:
                                      Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(8),
                                  color: widget.returnId != null
                                      ? Colors.grey.shade100
                                      : null,
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _rentalIssues.any((issue) =>
                                            issue.id == _selectedRentId)
                                        ? _selectedRentId
                                        : null,
                                    isExpanded: true,
                                    disabledHint: Text(
                                        _selectedRentId ?? 'Rent ID',
                                        style: const TextStyle(fontSize: 12)),
                                    hint: const Text('Rent ID',
                                        style: TextStyle(fontSize: 12)),
                                    icon: const Icon(Icons.arrow_drop_down,
                                        size: 20),
                                    items: _rentalIssues.map((issue) {
                                      return DropdownMenuItem<String>(
                                        value: issue.id,
                                        child: Text(issue.rentNo,
                                            style:
                                                const TextStyle(fontSize: 12)),
                                      );
                                    }).toList(),
                                    onChanged: widget.returnId != null
                                        ? null
                                        : (value) {
                                            setState(
                                                () => _selectedRentId = value);
                                            if (value != null) {
                                              _fetchReturnDetails();
                                            }
                                          },
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                decoration: BoxDecoration(
                                  border:
                                      Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _customerStaff.any((staff) =>
                                            staff.id == _selectedStaffId)
                                        ? _selectedStaffId
                                        : null,
                                    isExpanded: true,
                                    hint: Text(
                                        _selectedCustomerStaffName ??
                                            "Customer Staff",
                                        style: const TextStyle(fontSize: 12)),
                                    icon: const Icon(Icons.arrow_drop_down,
                                        size: 20),
                                    items: _customerStaff.map((staff) {
                                      return DropdownMenuItem<String>(
                                        value: staff.id,
                                        child: Text(
                                            staff.customerStaff ?? 'Staff',
                                            style:
                                                const TextStyle(fontSize: 12)),
                                      );
                                    }).toList(),
                                    // onChanged: (value) {
                                    //   setState(() => _selectedStaffId = value);
                                    // },
                                    onChanged: null,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _buildFormRow(
                          "Work Type",
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 12),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(8),
                              color: Colors.grey.shade100,
                            ),
                            child: Text(
                              _workTypeName.isNotEmpty ? _workTypeName : '-',
                              style: TextStyle(
                                fontSize: 12,
                                color: _workTypeName.isNotEmpty
                                    ? Colors.black
                                    : Colors.grey,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildSectionCard(
                      title: 'Dates',
                      isMandatory: true,
                      icon: Icons.calendar_month,
                      children: [
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _invoiceDateController,
                                readOnly: true,
                                style: const TextStyle(fontSize: 12),
                                decoration: InputDecoration(
                                  labelText: 'Issue Date',
                                  isDense: true,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  prefixIcon: const Icon(Icons.calendar_today,
                                      size: 16),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildDateField(
                                'Return Date*',
                                _returnDateController,
                                true,
                                onTap: () async {
                                  DateTime firstDate = DateTime(2000);
                                  if (widget.issueDate != null) {
                                    try {
                                      // Try to parse dd-MM-yyyy format
                                      firstDate = DateFormat('dd-MM-yyyy')
                                          .parse(widget.issueDate!);
                                    } catch (e) {
                                      try {
                                        // Try to parse yyyy-MM-dd format
                                        firstDate = DateFormat('yyyy-MM-dd')
                                            .parse(widget.issueDate!);
                                      } catch (e2) {
                                        log("Error parsing issueDate: $e2");
                                      }
                                    }
                                  }

                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate:
                                        DateTime.now().isAfter(firstDate)
                                            ? DateTime.now()
                                            : firstDate,
                                    firstDate: firstDate,
                                    lastDate: DateTime(2100),
                                  );
                                  if (picked != null) {
                                    setState(() {
                                      _returnDateController.text =
                                          DateFormat('dd-MM-yyyy')
                                              .format(picked);
                                      // Recalculate days for all rows
                                      for (var row in _productRows) {
                                        row.noOfDaysController.text =
                                            _calculateDuration(
                                                _invoiceDateController.text);
                                        _recalculateRowInternal(row);
                                      }
                                      _calculateSummary();
                                    });
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildSectionCard(
                      title: 'Product Return',
                      isMandatory: true,
                      icon: Icons.shopping_cart,
                      children: [
                        const SizedBox(height: 8),
                        ...List.generate(_productRows.length, (index) {
                          return _buildProductRow(index);
                        }),
                        const SizedBox(height: 8),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildAddonProductsSection(),
                    const SizedBox(height: 12),
                    _buildLabourSection(),
                    const SizedBox(height: 12),
                    _buildSummaryCard(),
                    const SizedBox(height: 12),
                    widget.returnId != null
                        ? const SizedBox()
                        : _buildPaymentSection(),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _submitForm,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2a86c9),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                widget.returnId != null ? 'Update' : 'Submit',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildPaymentSection() {
    return _buildSectionCard(
      title: "Payment Details",
      isMandatory: true,
      icon: Icons.payment,
      children: [
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildFormRow(
                "Pay Status",
                isMandatory: true,
                _dropdown(
                    _paymentStatuses, _selectedPaymentStatus, "Select Status",
                    (newVal) {
                  setState(() {
                    _selectedPaymentStatus = newVal;
                    if (_selectedPaymentStatus == 'Unpaid') {
                      _totalPaidAmountController.text = "0.00";
                    } else if (_selectedPaymentStatus == 'Paid') {
                      _totalPaidAmountController.text =
                          (_grandTotal - (_details?.previousAmountPaid ?? 0))
                              .toStringAsFixed(2);
                    } else if (_selectedPaymentStatus == 'Partial') {
                      _totalPaidAmountController.text = "";
                    }
                  });
                }),
              ),
            ),
            const SizedBox(width: 12),
            if (_selectedPaymentStatus != "Unpaid")
              Expanded(
                child: _buildFormRow(
                  "Paid Amount",
                  isMandatory: true,
                  TextFormField(
                    controller: _totalPaidAmountController,
                    keyboardType: TextInputType.number,
                    readOnly: false,
                    style: const TextStyle(fontSize: 13),
                    decoration: _inputDecoration()
                        .copyWith(fillColor: Colors.grey.shade50),
                    onChanged: (val) {
                      _calculateSummary();
                    },
                  ),
                ),
              ),
          ],
        ),
        if (_selectedPaymentStatus == 'Paid' ||
            _selectedPaymentStatus == 'Partial') ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildFormRow(
                  "Pay Method",
                  isMandatory: true,
                  _dropdown(
                      _paymentMethods, _selectedPaymentMethod, "Select Method",
                      (val) {
                    setState(() => _selectedPaymentMethod = val);
                  }),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFormRow(
                  "Collected By",
                  isMandatory: true,
                  GestureDetector(
                    onTap: () => _showPaymentStaffDialog(context),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              _paymentStaffName ?? "Select",
                              style: TextStyle(
                                fontSize: 13,
                                color: _paymentCollectedByStaffId != null
                                    ? Colors.black
                                    : Colors.grey,
                              ),
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down, size: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        _buildFormRow(
          "Remarks",
          TextFormField(
            controller: _remarksController,
            maxLines: 2,
            style: const TextStyle(fontSize: 13),
            decoration:
                _inputDecoration().copyWith(hintText: "Enter remarks here..."),
          ),
        ),
      ],
    );
  }

  void _showCustomerDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        String searchQuery = "";
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final List<CustomerExp> filtered = _customers
                .where((c) =>
                    c.name.toLowerCase().contains(searchQuery.toLowerCase()))
                .toList();

            return AlertDialog(
              title: const Text("Customer"),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      onChanged: (val) =>
                          setDialogState(() => searchQuery = val),
                      decoration: const InputDecoration(
                        hintText: "Search Customer",
                        prefixIcon: Icon(Icons.search),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.builder(
                        itemCount: filtered.length,
                        shrinkWrap: true,
                        itemBuilder: (context, index) {
                          return ListTile(
                            title: Text(filtered[index].name,
                                style: const TextStyle(fontSize: 14)),
                            onTap: () {
                              setState(() {
                                _selectedCustomerId = filtered[index].id;
                                _selectedCustomerName = filtered[index].name;
                                _selectedLocationId = null;
                                _selectedRentId = null;
                                _locations = [];
                                _rentalIssues = [];
                                _customerStaff = [];
                              });
                              _loadLocations();
                              _loadCustomerStaff();
                              Navigator.pop(context);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showPaymentStaffDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        String searchQuery = "";
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final List<dynamic> sourceList = _generalStaff;

            final List<Map<String, String>> filtered = sourceList
                .where((s) {
                  final name = s.name.toString().toLowerCase();
                  return name.contains(searchQuery.toLowerCase());
                })
                .map((s) => {"id": s.id.toString(), "name": s.name.toString()})
                .toList();

            return AlertDialog(
              title: const Text("Customer Staff"),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      onChanged: (val) =>
                          setDialogState(() => searchQuery = val),
                      decoration: const InputDecoration(
                          hintText: "Search Staff",
                          prefixIcon: Icon(Icons.search)),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          return ListTile(
                            title: Text(filtered[index]["name"]!),
                            onTap: () {
                              setState(() {
                                _paymentCollectedByStaffId =
                                    filtered[index]["id"];
                                _paymentStaffName = filtered[index]["name"];
                              });
                              Navigator.pop(context);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _dropdown(List<String> items, String? value, String hint,
      Function(String?) onChanged) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: items.contains(value) ? value : null,
          hint: Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text(hint, style: const TextStyle(fontSize: 13)),
          ),
          items: items
              .map((e) => DropdownMenuItem(
                    value: e,
                    child: Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Text(e, style: const TextStyle(fontSize: 13))),
                  ))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildFormRow(String title, Widget child,
          {bool isMandatory = false}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            text: TextSpan(
              text: title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.black87,
                fontSize: 12,
              ),
              children: [
                if (isMandatory)
                  const TextSpan(
                    text: ' *',
                    style: TextStyle(color: Colors.red),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          child,
        ],
      );

  InputDecoration _inputDecoration() {
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF2a86c9), width: 1),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
    bool isMandatory = false,
  }) {
    return Card(
      elevation: 0.5,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Colors.grey.shade100),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: const Color(0xFF2a86c9), size: 16),
                const SizedBox(width: 6),
                RichText(
                  text: TextSpan(
                    text: title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    children: [
                      if (isMandatory)
                        const TextSpan(
                          text: ' *',
                          style: TextStyle(color: Colors.red),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildDateField(
      String label, TextEditingController controller, bool isRequired,
      {VoidCallback? onTap}) {
    return TextFormField(
      controller: controller,
      style: const TextStyle(fontSize: 12),
      readOnly: true,
      onTap: onTap,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        prefixIcon: const Icon(Icons.calendar_month, size: 16),
      ),
      validator: isRequired
          ? (value) {
              if (value == null || value.isEmpty) {
                return 'Please select $label';
              }
              return null;
            }
          : null,
    );
  }

  @override
  void dispose() {
    _returnDateController.dispose();
    _invoiceDateController.dispose();
    _otherExpensesController.dispose();
    _loadingChargesController.dispose();
    _transportationChargesController.dispose();
    _discountController.dispose();
    _damagedChargesController.dispose();
    _missingChargesController.dispose();
    _rentReturnIdController.dispose();
    _invoiceNoController.dispose();
    for (var pRow in _productRows) {
      pRow.dispose();
    }
    for (var aRow in _addonReturnRows) {
      aRow.returningController.dispose();
      aRow.damagedController.dispose();
      aRow.missingController.dispose();
    }
    for (var lRow in _labourRows) {
      lRow.dispose();
    }
    super.dispose();
  }

  Widget _buildLabourSection() {
    return _buildSectionCard(
      title: 'Labours',
      icon: Icons.engineering_outlined,
      children: [
        const SizedBox(height: 10),
        if (_labourRows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              "No labours added.",
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
          )
        else
          ...List.generate(
            _labourRows.length,
            (index) => _buildLabourRow(index),
          ),
        ElevatedButton(
          onPressed: () {
            setState(() {
              _labourRows.add(RentalReturnLabourRow());
            });
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF334155),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
          child: const Text(
            "Add Labour",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _buildLabourRow(int index) {
    final row = _labourRows[index];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  "${index + 1}",
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () => _showLabourSelectionDialog(index),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            row.selectedLabourId != null
                                ? (row.labourName ?? "Select Labour")
                                : "Select Labour",
                            style: TextStyle(
                              fontSize: 13,
                              color: row.selectedLabourId != null
                                  ? Colors.black87
                                  : Colors.grey.shade500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (row.selectedLabourId != null)
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                row.selectedLabourId = null;
                                row.labourName = null;
                                row.rateController.clear();
                                row.amountController.text = "0.00";
                              });
                              _recalculateLabourTotal();
                            },
                            child: const Padding(
                              padding: EdgeInsets.only(right: 6),
                              child: Icon(
                                Icons.close,
                                size: 14,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                        const Icon(
                          Icons.arrow_drop_down,
                          size: 20,
                          color: Colors.grey,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 36,
                width: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFEE5253),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.white,
                    size: 18,
                  ),
                  onPressed: () {
                    setState(() => _labourRows.removeAt(index));
                    _recalculateLabourTotal();
                    SchedulerBinding.instance
                        .addPostFrameCallback((_) => row.dispose());
                  },
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _buildFormRow(
                  row.rateType == 'hourly' ? "Rate/Hour" : "Rate/Day",
                  TextFormField(
                    controller: row.rateController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: _inputDecoration(),
                    onChanged: (_) => _recalculateLabourRow(row),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: _buildFormRow(
                  row.rateType == 'hourly' ? "Hours" : "Days",
                  TextFormField(
                    controller: row.durationController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: _inputDecoration(),
                    onChanged: (_) => _recalculateLabourRow(row),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: _buildFormRow(
                  "Amount",
                  TextFormField(
                    controller: row.amountController,
                    readOnly: true,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                    decoration: _inputDecoration()
                        .copyWith(fillColor: Colors.blue.shade50),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildFormRow(
                  "Rate Type",
                  DropdownButtonFormField<String>(
                    value: (row.rateType == 'hourly' || row.rateType == 'daily')
                        ? row.rateType
                        : 'daily',
                    isExpanded: true,
                    decoration: _inputDecoration(),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                    items: const [
                      DropdownMenuItem(value: 'hourly', child: Text('Hourly')),
                      DropdownMenuItem(value: 'daily', child: Text('Daily')),
                    ],
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() {
                        row.rateType = val;
                        if (row.selectedLabourId != null) {
                          final staffMatch = _staffRates.firstWhere(
                            (l) => l.id == row.selectedLabourId,
                            orElse: () => StaffRate(
                              id: '',
                              name: '',
                              hourlyRate: '',
                              dailyRate: '',
                            ),
                          );
                          final fetchedRate = (val == 'hourly'
                                  ? staffMatch.hourlyRate
                                  : staffMatch.dailyRate)
                              .trim();
                          if (fetchedRate.isNotEmpty) {
                            row.rateController.text = fetchedRate;
                          }
                        }
                      });
                      _recalculateLabourRow(row);
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildFormRow(
                  "Paid Amount",
                  TextFormField(
                    controller: row.paidAmountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: _inputDecoration(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showLabourSelectionDialog(int index) {
    showDialog(
      context: context,
      builder: (context) {
        String searchQuery = "";
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final usedIds = <String>{};
            for (int i = 0; i < _labourRows.length; i++) {
              final id = _labourRows[i].selectedLabourId;
              if (i != index && id != null) usedIds.add(id);
            }
            final List<StaffRate> filtered = _staffRates
                .where((l) =>
                    !usedIds.contains(l.id) &&
                    l.name.toLowerCase().contains(searchQuery.toLowerCase()))
                .toList();
            return AlertDialog(
              title: const Text(
                "Select Labour",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      decoration: InputDecoration(
                        hintText: "Search labour...",
                        prefixIcon: const Icon(Icons.search, size: 20),
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onChanged: (val) =>
                          setDialogState(() => searchQuery = val),
                    ),
                    const SizedBox(height: 10),
                    Flexible(
                      child: filtered.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text("No labours found"),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              itemCount: filtered.length,
                              itemBuilder: (context, i) {
                                final labour = filtered[i];
                                final row = _labourRows[index];
                                final rate = (row.rateType == 'hourly'
                                        ? labour.hourlyRate
                                        : labour.dailyRate)
                                    .trim();
                                return ListTile(
                                  dense: true,
                                  title: Text(
                                    labour.name,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  subtitle: Text(
                                    rate.isNotEmpty
                                        ? "₹$rate / ${row.rateType == 'hourly' ? 'hr' : 'day'}"
                                        : "No ${row.rateType} rate set",
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: rate.isNotEmpty
                                          ? Colors.grey.shade600
                                          : Colors.orange.shade700,
                                    ),
                                  ),
                                  onTap: () {
                                    setState(() {
                                      row.selectedLabourId = labour.id;
                                      row.labourName = labour.name;
                                      if (rate.isNotEmpty) {
                                        row.rateController.text = rate;
                                      }
                                    });
                                    _recalculateLabourRow(row);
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
                  child: const Text("Close"),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class RentalReturnRow {
  final TextEditingController ratePerDayController = TextEditingController();
  final TextEditingController noOfDaysController = TextEditingController();
  final TextEditingController grossAmountController = TextEditingController();
  final TextEditingController gstPercentController =
      TextEditingController(text: "18");
  final TextEditingController gstAmountController = TextEditingController();
  final TextEditingController totalController = TextEditingController();
  final TextEditingController damageChargeController =
      TextEditingController(text: "0.00");
  final TextEditingController missingChargeController =
      TextEditingController(text: "0.00");

  String? selectedProductId;
  String? productName;
  double unitPrice = 0.0;
  double purchasePrice = 0.0;
  int returningQty = 0;
  int damagedQty = 0;
  int missingQty = 0;
  int issuedQty = 0;
  int maxQty = 0;
  bool isReturning = false;
  bool isDamaged = false;
  bool isMissing = false;
  RentalReturnRow();

  void dispose() {
    ratePerDayController.dispose();
    noOfDaysController.dispose();
    grossAmountController.dispose();
    gstPercentController.dispose();
    gstAmountController.dispose();
    totalController.dispose();
    damageChargeController.dispose();
    missingChargeController.dispose();
  }
}

class RentalAddonReturnRow {
  String? id;
  String? productId;
  String? productName;
  double totalQty = 0.0;
  double alreadyReturned = 0.0;

  int returningQty = 0;
  int damagedQty = 0;
  int missingQty = 0;

  final TextEditingController returningController =
      TextEditingController(text: "0");
  final TextEditingController damagedController =
      TextEditingController(text: "0");
  final TextEditingController missingController =
      TextEditingController(text: "0");

  RentalAddonReturnRow();
}

class RentalReturnLabourRow {
  String? id;
  String? selectedLabourId;
  String? labourName;
  String rateType = 'daily';
  String? chargedReturnId;
  final TextEditingController rateController = TextEditingController();
  final TextEditingController durationController =
      TextEditingController(text: "1");
  final TextEditingController amountController =
      TextEditingController(text: "0.00");
  final TextEditingController paidAmountController =
      TextEditingController(text: "0.00");

  RentalReturnLabourRow();

  void dispose() {
    rateController.dispose();
    durationController.dispose();
    amountController.dispose();
    paidAmountController.dispose();
  }
}
