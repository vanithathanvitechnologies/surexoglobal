import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/cart_item.dart';
import '../../models/order.dart';
import '../../providers/user_provider.dart';
import '../../widgets/custom_button.dart';
import '../main_navigation_screen.dart';

class TrackOrderScreen extends StatefulWidget {
  final OrderModel? order;

  const TrackOrderScreen({super.key, this.order});

  @override
  State<TrackOrderScreen> createState() => _TrackOrderScreenState();
}

class _TrackOrderScreenState extends State<TrackOrderScreen> {
  OrderModel? _trackedOrder;

  @override
  void initState() {
    super.initState();
    _trackedOrder = widget.order;
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final activeOrder = _trackedOrder ?? userProvider.currentTrackedOrder;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Track Order'),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (context) => const MainNavigationScreen(),
                ),
                (route) => false,
              );
            }
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Track another order',
            onPressed: () => _showTrackSearchDialog(context),
          ),
          if (activeOrder != null)
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Refresh status',
              onPressed: () async {
                final updated = await userProvider.trackOrderById(
                  activeOrder.orderNumber,
                );
                if (!mounted) return;
                if (updated != null) {
                  setState(() => _trackedOrder = updated);
                }
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      updated != null
                          ? 'Order status updated: ${updated.statusDisplay}'
                          : (userProvider.lastErrorMessage ??
                                'Status is up to date.'),
                    ),
                    backgroundColor: updated != null
                        ? AppColors.primary
                        : AppColors.error,
                  ),
                );
              },
            ),
        ],
      ),
      body: activeOrder == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.local_shipping_outlined,
                      size: 64,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'No order selected',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Search by your Order ID (e.g. #1005) to view live delivery progress.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () => _showTrackSearchDialog(context),
                      icon: const Icon(Icons.search_rounded),
                      label: const Text('Track by Order ID'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : _buildOrderBody(context, activeOrder),
    );
  }

  Widget _buildOrderBody(BuildContext context, OrderModel activeOrder) {
    final timeline = activeOrder.trackingTimeline;
    final displayDate = activeOrder.dateDisplay.isNotEmpty
        ? activeOrder.dateDisplay
        : activeOrder.date.toLocal().toString().split(' ').first;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 12),
          SizedBox(
            width: 180,
            height: 180,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 166,
                  height: 166,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      center: Alignment(-0.3, -0.4),
                      radius: 0.9,
                      colors: [
                        Color(0xFFF8FFFB),
                        Color(0xFFDDF5E7),
                        Color(0xFFB7E8CC),
                      ],
                      stops: [0, 0.62, 1],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF319B62).withOpacity(0.18),
                        blurRadius: 28,
                        spreadRadius: 1,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: 20,
                  right: 30,
                  child: Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF8FD9AB),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF319B62).withOpacity(0.18),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  bottom: 28,
                  left: 20,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFFB0E8C4),
                    ),
                  ),
                ),
                Container(
                  width: 138,
                  height: 138,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.82),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.95),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF24794B).withOpacity(0.1),
                        blurRadius: 16,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(7),
                    child: Image.asset(
                      'assets/images/order_icon/order_placed.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          Text(
            activeOrder.statusDisplay,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primarySurface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Order ID: ${activeOrder.orderNumber}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDark,
              ),
            ),
          ),

          const SizedBox(height: 32),

          // Vertical Timeline
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Column(
              children: List.generate(timeline.length, (index) {
                final step = timeline[index];
                final isLast = index == timeline.length - 1;

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: step.isCompleted
                                ? AppColors.primary
                                : (step.isCurrent
                                      ? AppColors.primarySurface
                                      : Colors.white),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: step.isCompleted || step.isCurrent
                                  ? AppColors.primary
                                  : AppColors.border,
                              width: 2,
                            ),
                          ),
                          child: step.isCompleted
                              ? const Icon(
                                  Icons.check,
                                  size: 15,
                                  color: Colors.white,
                                )
                              : (step.isCurrent
                                    ? Center(
                                        child: Container(
                                          width: 8,
                                          height: 8,
                                          decoration: const BoxDecoration(
                                            color: AppColors.primary,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      )
                                    : null),
                        ),
                        if (!isLast)
                          Container(
                            width: 2,
                            height: 38,
                            color: step.isCompleted
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              step.title,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: step.isCompleted || step.isCurrent
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: step.isCompleted || step.isCurrent
                                    ? AppColors.textPrimary
                                    : AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              step.timestamp,
                              style: TextStyle(
                                fontSize: 12,
                                color: step.isCompleted
                                    ? AppColors.textSecondary
                                    : AppColors.textMuted,
                              ),
                            ),
                            if (!isLast) const SizedBox(height: 18),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),

          const SizedBox(height: 24),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.borderLight),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.035),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Order Details',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                _orderDetailRow('Status', activeOrder.statusDisplay),
                _orderDetailRow('Order date', displayDate),
                if (activeOrder.customerName?.isNotEmpty ?? false)
                  _orderDetailRow('Customer', activeOrder.customerName!),
                if (activeOrder.customerEmail?.isNotEmpty ?? false)
                  _orderDetailRow('Email', activeOrder.customerEmail!),
                if (activeOrder.customerPhone?.isNotEmpty ?? false)
                  _orderDetailRow('Phone', activeOrder.customerPhone!),
                _orderDetailRow(
                  'Delivery address',
                  activeOrder.deliveryAddress,
                ),
                _orderDetailRow('Delivery option', activeOrder.deliveryMethod),
                _orderDetailRow('Payment option', activeOrder.paymentMethod),
                if (activeOrder.paymentStatus?.isNotEmpty ?? false)
                  _orderDetailRow('Payment status', activeOrder.paymentStatus!),
                if (activeOrder.couponCode?.isNotEmpty ?? false)
                  _orderDetailRow('Coupon', activeOrder.couponCode!),
                if (activeOrder.adminNotes?.isNotEmpty ?? false)
                  _orderDetailRow('Tracking note', activeOrder.adminNotes!),
                const Divider(height: 24),
                const Text(
                  'Products',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                if (activeOrder.items.isEmpty)
                  const Text(
                    'No product details are available for this order.',
                    style: TextStyle(color: AppColors.textSecondary),
                  )
                else
                  ...activeOrder.items.map(_buildOrderItemDetails),
                const Divider(height: 24),
                _orderDetailRow(
                  'Subtotal',
                  CurrencyFormatter.format(activeOrder.subtotal),
                ),
                _orderDetailRow(
                  'Discount',
                  CurrencyFormatter.format(activeOrder.discountAmount),
                ),
                _orderDetailRow(
                  'Shipping',
                  CurrencyFormatter.format(activeOrder.shippingCost),
                ),
                _orderDetailRow(
                  'Tax',
                  CurrencyFormatter.format(activeOrder.taxAmount),
                ),
                const SizedBox(height: 6),
                _orderDetailRow(
                  'Total amount',
                  CurrencyFormatter.format(activeOrder.totalAmount),
                  emphasize: true,
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          CustomButton(
            text: 'Continue Shopping',
            isOutlined: true,
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (context) => const MainNavigationScreen(),
                ),
                (route) => false,
              );
            },
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _orderDetailRow(
    String label,
    String value, {
    bool emphasize = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: emphasize ? FontWeight.w800 : FontWeight.w500,
                color: emphasize ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderItemDetails(CartItem item) {
    final product = item.product;
    final imageUrl = product.images.isEmpty ? null : product.images.first;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: imageUrl == null
                    ? Container(
                        width: 64,
                        height: 64,
                        color: AppColors.primarySurface,
                        child: const Icon(
                          Icons.inventory_2_outlined,
                          color: AppColors.primary,
                        ),
                      )
                    : Image.network(
                        imageUrl,
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          width: 64,
                          height: 64,
                          color: AppColors.primarySurface,
                          child: const Icon(
                            Icons.inventory_2_outlined,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        product.category,
                        if (product.subcategory.isNotEmpty) product.subcategory,
                      ].join(' • '),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${item.quantity} × ${CurrencyFormatter.format(product.price)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Item total: ${CurrencyFormatter.format(item.totalPrice)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (item.selectedColor?.isNotEmpty ?? false)
            _productDetailRow('Color', item.selectedColor!),
          if (item.selectedMaterial?.isNotEmpty ?? false)
            _productDetailRow('Material', item.selectedMaterial!),
          if (item.selectedConfiguration?.isNotEmpty ?? false)
            _productDetailRow('Option', item.selectedConfiguration!),
          if (product.unit.isNotEmpty) _productDetailRow('Unit', product.unit),
          if (product.description.isNotEmpty)
            _productDetailRow('Description', product.description),
          if (product.specifications.isNotEmpty) ...[
            const SizedBox(height: 4),
            ...product.specifications.entries.map(
              (specification) =>
                  _productDetailRow(specification.key, specification.value),
            ),
          ],
        ],
      ),
    );
  }

  Widget _productDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Text(
        '$label: $value',
        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
      ),
    );
  }

  void _showTrackSearchDialog(BuildContext context) {
    final orderIdCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Track by Order Number'),
          content: TextField(
            controller: orderIdCtrl,
            decoration: const InputDecoration(
              labelText: 'Order Number',
              hintText: 'e.g. #1005 or 1005',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final query = orderIdCtrl.text.trim();
                if (query.isEmpty) return;
                Navigator.pop(dialogCtx);
                final found = await context.read<UserProvider>().trackOrderById(
                  query,
                );
                if (!mounted) return;
                if (found != null) {
                  setState(() => _trackedOrder = found);
                }
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      found != null
                          ? 'Loaded Order ${found.orderNumber}'
                          : 'Order $query not found.',
                    ),
                    backgroundColor: found != null
                        ? AppColors.primary
                        : AppColors.error,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Track'),
            ),
          ],
        );
      },
    );
  }
}
