import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../providers/cart_provider.dart';
import '../../providers/user_provider.dart';
import '../../widgets/custom_button.dart';
import '../track_order/track_order_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  bool _isPlacingOrder = false;

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final userProvider = context.watch<UserProvider>();
    final standardDeliveryLabel = cartProvider.subtotal >= 500 ? 'FREE' : '₹49';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Secure Checkout'),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Stepper indicator
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStep('Cart', true),
                  _buildStepDivider(),
                  _buildStep('Address', true),
                  _buildStepDivider(),
                  _buildStep('Payment', true, isCurrent: true),
                  _buildStepDivider(),
                  _buildStep('Confirm', false),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Delivery Address Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Delivery Address',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: () {
                          _showEditAddressModal(context, userProvider);
                        },
                        child: const Text(
                          'Edit / Change >',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    [
                      if (userProvider.deliveryRecipient.isNotEmpty)
                        userProvider.deliveryRecipient
                      else
                        'Add Recipient Name',
                      if (userProvider.phone.isNotEmpty) userProvider.phone,
                    ].join(' • '),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    userProvider.deliveryAddress,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Delivery Method Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Delivery Method',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildRadioTile(
                    title: 'Standard Delivery (3-5 Business Days)',
                    price: standardDeliveryLabel,
                    value: 'standard',
                    groupValue: cartProvider.selectedDeliveryMethod,
                    onChanged: (val) {
                      cartProvider.setDeliveryMethod(val!);
                    },
                  ),
                  const Divider(height: 16),
                  _buildRadioTile(
                    title: 'Express Delivery (1-2 Days)',
                    price: '₹99',
                    value: 'express',
                    groupValue: cartProvider.selectedDeliveryMethod,
                    onChanged: (val) {
                      cartProvider.setDeliveryMethod(val!);
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Payment Method Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Payment Method',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildPaymentRadioTile(
                    title: 'UPI',
                    subtitle: 'Google Pay, PhonePe, Paytm, BHIM',
                    tag: 'Recommended',
                    value: 'upi',
                    groupValue: cartProvider.selectedPaymentMethod,
                    icon: Icons.account_balance_wallet_outlined,
                    onChanged: (val) => cartProvider.setPaymentMethod(val!),
                  ),
                  const Divider(height: 14),
                  _buildPaymentRadioTile(
                    title: 'Credit / Debit Cards',
                    subtitle: 'Visa, RuPay, MasterCard, Maestro',
                    value: 'card',
                    groupValue: cartProvider.selectedPaymentMethod,
                    icon: Icons.credit_card_outlined,
                    onChanged: (val) => cartProvider.setPaymentMethod(val!),
                  ),
                  const Divider(height: 14),
                  _buildPaymentRadioTile(
                    title: 'Net Banking',
                    subtitle: 'All Major Indian Banks',
                    value: 'netbanking',
                    groupValue: cartProvider.selectedPaymentMethod,
                    icon: Icons.account_balance_outlined,
                    onChanged: (val) => cartProvider.setPaymentMethod(val!),
                  ),
                  const Divider(height: 14),
                  _buildPaymentRadioTile(
                    title: 'Cash on Delivery (COD)',
                    subtitle: 'Pay upon delivery at your doorstep',
                    value: 'cod',
                    groupValue: cartProvider.selectedPaymentMethod,
                    icon: Icons.local_atm_outlined,
                    onChanged: (val) => cartProvider.setPaymentMethod(val!),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Safe Payments Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primarySurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primaryBorder),
              ),
              child: const Row(
                children: [
                  Icon(Icons.lock_rounded, color: AppColors.primary, size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '100% Safe & Secure Payments • All transactions are encrypted with 256-bit SSL protocols',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 80),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total Payable',
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                  Text(
                    CurrencyFormatter.format(cartProvider.totalPayable),
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 20),
              Expanded(
                child: CustomButton(
                  text: 'Place Order',
                  suffixIcon: Icons.arrow_forward_rounded,
                  isLoading: _isPlacingOrder,
                  onPressed: cartProvider.items.isEmpty
                      ? null
                      : () async {
                          if (userProvider.deliveryRecipient.trim().isEmpty ||
                              userProvider.deliveryAddress.trim().isEmpty) {
                            _showEditAddressModal(context, userProvider);
                            return;
                          }

                          setState(() {
                            _isPlacingOrder = true;
                          });

                          final newOrder = await userProvider.placeOrderApi(
                            items: cartProvider.items,
                            subtotal: cartProvider.subtotal,
                            discountAmount: cartProvider.couponDiscount,
                            shippingCost: cartProvider.deliveryFee,
                            taxAmount: 0.0,
                            totalPayable: cartProvider.totalPayable,
                            couponCode: cartProvider.appliedCoupon,
                            paymentMethod: cartProvider.selectedPaymentMethod,
                            deliveryType: cartProvider.selectedDeliveryMethod,
                            deliveryAddress: userProvider.deliveryAddress,
                            orderNotes: 'Order placed via SurexoGlobal App',
                          );

                          if (!mounted) return;
                          setState(() {
                            _isPlacingOrder = false;
                          });

                          if (newOrder != null) {
                            cartProvider.clearCart();
                            if (!context.mounted) return;
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    TrackOrderScreen(order: newOrder),
                              ),
                            );
                          } else {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  userProvider.lastErrorMessage ??
                                      'Failed to place order. Please try again.',
                                ),
                                backgroundColor: AppColors.error,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep(String title, bool isDone, {bool isCurrent = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isDone ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 16,
          color: isDone ? AppColors.primary : AppColors.textMuted,
        ),
        const SizedBox(width: 4),
        Text(
          title,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isCurrent || isDone ? FontWeight.w700 : FontWeight.w500,
            color: isCurrent || isDone
                ? AppColors.primary
                : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildStepDivider() {
    return Container(width: 14, height: 1, color: AppColors.border);
  }

  Widget _buildRadioTile({
    required String title,
    required String price,
    required String value,
    required String groupValue,
    required ValueChanged<String?> onChanged,
  }) {
    final isSelected = value == groupValue;
    return InkWell(
      onTap: () => onChanged(value),
      child: Row(
        children: [
          Radio<String>(
            value: value,
            groupValue: groupValue,
            activeColor: AppColors.primary,
            onChanged: onChanged,
          ),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Text(
            price,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: price == 'FREE'
                  ? AppColors.success
                  : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentRadioTile({
    required String title,
    required String subtitle,
    String? tag,
    required String value,
    required String groupValue,
    required IconData icon,
    required ValueChanged<String?> onChanged,
  }) {
    final isSelected = value == groupValue;
    return InkWell(
      onTap: () => onChanged(value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Radio<String>(
              value: value,
              groupValue: groupValue,
              activeColor: AppColors.primary,
              onChanged: onChanged,
            ),
            Icon(icon, color: AppColors.primary, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (tag != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primarySurface,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            tag,
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditAddressModal(BuildContext context, UserProvider userProvider) {
    final recipientCtrl = TextEditingController(
      text: userProvider.deliveryRecipient,
    );
    final phoneCtrl = TextEditingController(text: userProvider.phone);
    final addressCtrl = TextEditingController(
      text: userProvider.hasCustomDeliveryAddress
          ? userProvider.deliveryAddress
          : '',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Edit Delivery Address',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: recipientCtrl,
                decoration: const InputDecoration(labelText: 'Recipient Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Contact Phone'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: addressCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Full Address',
                  hintText: 'Door No, Street, Area, City, State - Pincode',
                ),
              ),
              const SizedBox(height: 16),
              CustomButton(
                text: 'Save Address',
                onPressed: () {
                  userProvider.updateUser(
                    recipient: recipientCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                    address: addressCtrl.text.trim(),
                  );
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
