import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/fabric_item.dart';
import '../models/order_item.dart';
import '../services/fabric_service.dart';
import '../theme/app_theme.dart';

class ItemDialog extends StatefulWidget {
  final OrderItem? existingItem;
  final String invoiceType; // 'customer' or 'order'

  const ItemDialog({
    super.key,
    this.existingItem,
    this.invoiceType = 'customer',
  });

  @override
  State<ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<ItemDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _descController;
  late TextEditingController _qtyController;
  late TextEditingController _priceController;

  int _quantity = 1;
  double _unitPrice = 420.0;

  List<FabricItem> _availableFabrics = [];
  FabricItem? _selectedFabric;
  String _sleeveType = 'Full Sleeve'; // 'Half Sleeve' or 'Full Sleeve'
  bool _isShortPant = false;
  bool _isLoadingFabrics = true;

  bool get _isOrderInvoice => widget.invoiceType.toLowerCase() == 'order';

  @override
  void initState() {
    super.initState();
    final item = widget.existingItem;
    if (item != null) {
      _descController = TextEditingController(text: item.description);
      _qtyController = TextEditingController(text: item.quantity.toString());
      _priceController = TextEditingController(text: item.unitPrice.toStringAsFixed(0));
      _quantity = item.quantity;
      _unitPrice = item.unitPrice;
      final lower = item.description.toLowerCase();
      if (lower.contains('pant') || lower.contains('short')) {
        _isShortPant = true;
      }
      if (lower.contains('half')) {
        _sleeveType = 'Half Sleeve';
      }
    } else {
      _descController = TextEditingController();
      _qtyController = TextEditingController(text: '1');
      _priceController = TextEditingController(text: _isOrderInvoice ? '380' : '420');
    }
    _loadFabrics();
  }

  Future<void> _loadFabrics() async {
    final list = await FabricService.getAllFabrics();
    if (!mounted) return;
    setState(() {
      _availableFabrics = list;
      _isLoadingFabrics = false;
      if (_availableFabrics.isNotEmpty) {
        // Try to match existing description, or pick first
        if (widget.existingItem != null) {
          final match = _availableFabrics.firstWhere(
            (f) => widget.existingItem!.description.toLowerCase().contains(f.name.toLowerCase()),
            orElse: () => _availableFabrics.first,
          );
          _selectedFabric = match;
          if (match.isPant) {
            _isShortPant = true;
          }
        } else {
          _selectedFabric = _availableFabrics.first;
          if (_selectedFabric!.isPant) {
            _isShortPant = true;
          }
          _applyPricingAndDesc();
        }
      }
    });
  }

  void _applyPricingAndDesc() {
    if (_selectedFabric == null) return;

    final isPant = _isShortPant || _selectedFabric!.isPant;
    final isHalf = !isPant && _sleeveType == 'Half Sleeve';

    // Auto-update description
    if (isPant) {
      final fabricName = _selectedFabric!.name.trim();
      final hasPantOrShort = fabricName.toLowerCase().contains('pant') || fabricName.toLowerCase().contains('short');
      _descController.text = hasPantOrShort ? fabricName : '$fabricName Short Pant';
    } else {
      _descController.text = '${_selectedFabric!.name} $_sleeveType Jersey';
    }

    if (_isOrderInvoice) {
      // Order invoice: price is strictly fixed from admin panel
      final fixedPrice = (isPant || isHalf)
          ? _selectedFabric!.halfSleeveOrderPrice
          : _selectedFabric!.fullSleeveOrderPrice;
      _unitPrice = fixedPrice;
      _priceController.text = fixedPrice.toStringAsFixed(0);
    } else {
      // Customer invoice: suggest price if field is empty or matching default
      final suggested = (isPant || isHalf)
          ? _selectedFabric!.defaultCustomerHalfPrice
          : _selectedFabric!.defaultCustomerFullPrice;
      if (_priceController.text.isEmpty || _priceController.text == '0') {
        _unitPrice = suggested > 0 ? suggested : (isPant ? 220 : (isHalf ? 450 : 500));
        _priceController.text = _unitPrice.toStringAsFixed(0);
      }
    }
    _recalc();
  }

  @override
  void dispose() {
    _descController.dispose();
    _qtyController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _recalc() {
    setState(() {
      _quantity = int.tryParse(_qtyController.text) ?? 1;
      _unitPrice = double.tryParse(_priceController.text) ?? 0.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = _quantity * _unitPrice;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: _isOrderInvoice ? Colors.purple.shade50 : AppTheme.accentLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            _isOrderInvoice ? Icons.inventory_2 : Icons.sports_soccer,
                            color: _isOrderInvoice ? Colors.purple : AppTheme.accent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.existingItem == null
                                  ? (_isOrderInvoice ? 'Add Order Item (Supplier)' : 'Add Customer Item')
                                  : 'Edit Item',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              _isOrderInvoice
                                  ? 'Purchase order pricing fixed from Admin Panel'
                                  : 'Customer selling invoice with custom pricing',
                              style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                            ),
                          ],
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const Divider(height: 20),

                // Item Type Selector: Jersey vs Short Pant
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _isShortPant = false;
                              _applyPricingAndDesc();
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: !_isShortPant ? AppTheme.primary : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.sports_soccer, size: 16, color: !_isShortPant ? Colors.white : AppTheme.textSecondary),
                                const SizedBox(width: 6),
                                Text(
                                  'Jersey',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5,
                                    color: !_isShortPant ? Colors.white : AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _isShortPant = true;
                              _applyPricingAndDesc();
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: _isShortPant ? AppTheme.accent : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.content_cut, size: 16, color: _isShortPant ? Colors.white : AppTheme.textSecondary),
                                const SizedBox(width: 6),
                                Text(
                                  'Short Pant',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5,
                                    color: _isShortPant ? Colors.white : AppTheme.textSecondary,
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
                const SizedBox(height: 16),

                // 1. Fabric Selection from Admin Catalog
                Text(
                  _isShortPant ? '1. Select Short Pant Fabric (Admin Catalog) *' : '1. Select Jersey Fabric (Admin Catalog) *',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                if (_isLoadingFabrics)
                  const LinearProgressIndicator()
                else if (_availableFabrics.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFCA5A5)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626), size: 20),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'No fabrics available. Please add fabrics in Admin Panel first.',
                            style: TextStyle(color: Color(0xFFDC2626), fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  DropdownButtonFormField<FabricItem>(
                    initialValue: _selectedFabric,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.checkroom),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: _availableFabrics.map((f) {
                      return DropdownMenuItem<FabricItem>(
                        value: f,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              f.name,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            if (f.isPant)
                              Container(
                                margin: const EdgeInsets.only(left: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: Colors.blue.shade200),
                                ),
                                child: const Text(
                                  'SHORT PANT',
                                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppTheme.accent),
                                ),
                              ),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (newFabric) {
                      setState(() {
                        _selectedFabric = newFabric;
                        if (newFabric != null && newFabric.isPant) {
                          _isShortPant = true;
                        }
                        _applyPricingAndDesc();
                      });
                    },
                  ),

                const SizedBox(height: 14),

                // 2. Sleeve Type Dropdown (Half vs Full) - Hidden for Short Pant
                if (!_isShortPant && _selectedFabric?.isPant != true) ...[
                  const Text(
                    '2. Sleeve Type (Different Pricing) *',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _sleeveType = 'Half Sleeve';
                              _applyPricingAndDesc();
                            });
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                            decoration: BoxDecoration(
                              color: _sleeveType == 'Half Sleeve'
                                  ? (_isOrderInvoice ? Colors.purple.shade50 : AppTheme.accentLight)
                                  : Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _sleeveType == 'Half Sleeve'
                                    ? (_isOrderInvoice ? Colors.purple : AppTheme.accent)
                                    : Colors.grey.shade300,
                                width: _sleeveType == 'Half Sleeve' ? 1.5 : 1.0,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _sleeveType == 'Half Sleeve' ? Icons.radio_button_checked : Icons.radio_button_off,
                                  size: 16,
                                  color: _sleeveType == 'Half Sleeve'
                                      ? (_isOrderInvoice ? Colors.purple : AppTheme.accent)
                                      : Colors.grey,
                                ),
                                const SizedBox(width: 6),
                                const Text('Half Sleeve', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _sleeveType = 'Full Sleeve';
                              _applyPricingAndDesc();
                            });
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                            decoration: BoxDecoration(
                              color: _sleeveType == 'Full Sleeve'
                                  ? (_isOrderInvoice ? Colors.purple.shade50 : AppTheme.accentLight)
                                  : Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _sleeveType == 'Full Sleeve'
                                    ? (_isOrderInvoice ? Colors.purple : AppTheme.accent)
                                    : Colors.grey.shade300,
                                width: _sleeveType == 'Full Sleeve' ? 1.5 : 1.0,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _sleeveType == 'Full Sleeve' ? Icons.radio_button_checked : Icons.radio_button_off,
                                  size: 16,
                                  color: _sleeveType == 'Full Sleeve'
                                      ? (_isOrderInvoice ? Colors.purple : AppTheme.accent)
                                      : Colors.grey,
                                ),
                                const SizedBox(width: 6),
                                const Text('Full Sleeve', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                // 3. Item Title (Strictly Locked from Admin Catalog)
                Row(
                  children: [
                    Text(
                      _isShortPant || _selectedFabric?.isPant == true ? '2. Short Pant Title' : '3. Jersey Item Title',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 6),
                    const Text('(Admin Catalog Locked)', style: TextStyle(fontSize: 10, color: AppTheme.textSecondary, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.lock_outline, size: 16, color: AppTheme.textSecondary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _descController.text.isNotEmpty
                              ? _descController.text
                              : (_selectedFabric != null
                                  ? (_isShortPant || _selectedFabric!.isPant
                                      ? '${_selectedFabric!.name} Short Pant'
                                      : '${_selectedFabric!.name} $_sleeveType Jersey')
                                  : 'Select a fabric from catalog above'),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // 4. Quantity & Unit Price Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Quantity
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Quantity *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _qtyController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            textAlign: TextAlign.center,
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.tag, size: 18),
                            ),
                            onChanged: (_) => _recalc(),
                            validator: (v) {
                              final n = int.tryParse(v ?? '');
                              if (n == null || n <= 0) return 'Invalid';
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Unit Price
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text('Unit Price (BDT) *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              if (_isOrderInvoice) ...[
                                const SizedBox(width: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: Colors.purple.shade100,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text('🔒 Fixed', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.purple)),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _priceController,
                            readOnly: _isOrderInvoice, // Locked for Order Invoices
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))],
                            decoration: InputDecoration(
                              prefixText: 'BDT ',
                              filled: _isOrderInvoice,
                              fillColor: _isOrderInvoice ? Colors.grey.shade100 : null,
                              helperText: _isOrderInvoice
                                  ? 'Fixed from Admin Panel'
                                  : 'User input selling price',
                              helperStyle: TextStyle(
                                fontSize: 10,
                                color: _isOrderInvoice ? Colors.purple : AppTheme.accent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            onChanged: (_) => _recalc(),
                            validator: (v) {
                              final n = double.tryParse(v ?? '');
                              if (n == null || n < 0) return 'Invalid';
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Total Calculation Box
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: _isOrderInvoice ? Colors.purple.shade50 : AppTheme.primary.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _isOrderInvoice ? Colors.purple.shade200 : AppTheme.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total: $_quantity pcs × BDT ${_unitPrice.toStringAsFixed(0)}',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                      Text(
                        'BDT ${total.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: _isOrderInvoice ? Colors.purple : AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Action Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: _isOrderInvoice
                          ? ElevatedButton.styleFrom(backgroundColor: Colors.purple)
                          : null,
                      onPressed: _selectedFabric == null
                          ? null
                          : () {
                              if (_formKey.currentState?.validate() != true) return;
                              final isCurrentPant = _isShortPant || (_selectedFabric?.isPant == true);
                              final desc = _descController.text.trim().isNotEmpty
                                  ? _descController.text.trim()
                                  : (isCurrentPant
                                      ? '${_selectedFabric!.name} Short Pant'
                                      : '${_selectedFabric!.name} $_sleeveType Jersey');
                              final item = OrderItem(
                                id: widget.existingItem?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                                description: desc,
                                quantity: _quantity,
                                unitPrice: _unitPrice,
                              );
                              Navigator.of(context).pop(item);
                            },
                      child: Text(widget.existingItem == null ? 'Add Item' : 'Update Item'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
