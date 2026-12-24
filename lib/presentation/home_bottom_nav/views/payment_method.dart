import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:travel_app/app/configs/app_colors.dart';
import 'package:travel_app/app/configs/sp.dart';
import 'package:travel_app/app/utils/custom_widgets/sp_widgets.dart';

import '../../../app/utils/custom_widgets/common_text.dart';
import '../controller/flight_booking_controller.dart';
import '../controller/flight_search_service.dart';
import '../../../app/data/data_controller.dart';
import '../../rewards/wallet_screen.dart';
import '../../../app/data/currency.dart';
import '../model/booking_trip.dart';
import 'passenger_details.dart';

/// Final step: the customer pays with EVC Plus. The API puts the fare on hold
/// on that number (the phone asks for the PIN), issues the ticket and only then
/// takes the money — so the request stays open while the customer approves.
class PaymentMethodScreen extends StatefulWidget {
  const PaymentMethodScreen({
    required this.trip,
    required this.passengers,
    super.key,
  });

  final BookingTrip trip;
  final List<Map<String, dynamic>> passengers;

  @override
  State<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends State<PaymentMethodScreen> {
  /// PaymentGatewayEnum.WaafiPay on the API — the only method for customers.
  static const _evcPaymentTypeId = 3;
  static final _evcPattern = RegExp(r'^6\d{8}$');

  final FlightBookingController flightBookingController =
      Get.put(FlightBookingController());
  final _formKey = GlobalKey<FormState>();
  final _evc = TextEditingController();
  final _promo = TextEditingController();

  /// The applied promo code and what it takes off; null when none.
  String? _promoCode;
  double _discount = 0;
  bool _checkingPromo = false;
  String? _promoError;

  /// Wallet balance (signed-in customers) and whether to spend it here.
  double _walletBalance = 0;
  bool _useWallet = false;

  /// What the wallet covers: the API always leaves at least 1 USD to pay by EVC.
  double get _walletUse {
    if (!_useWallet) return 0;
    final left = widget.trip.total - _discount - 1;
    return left <= 0 ? 0 : (_walletBalance < left ? _walletBalance : left);
  }

  Map<String, double> get _deductions => {
        if (_promoCode != null)
          "${'promo.discount'.tr} ($_promoCode)": _discount,
        if (_walletUse > 0) 'wallet.used'.tr: _walletUse,
      };

  double get _toPay => widget.trip.total - _discount - _walletUse;

  @override
  void initState() {
    super.initState();
    if (Get.put(DataController()).myLoggedIn.value) {
      WalletScreen.balance().then((b) {
        if (mounted) setState(() => _walletBalance = b);
      });
    }
  }

  static String _money(num v) => NumberFormat('#,##0.00').format(v);

  @override
  void dispose() {
    _evc.dispose();
    _promo.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final phone = _evc.text.trim();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('payment.confirmTitle'.tr),
        content: Text('payment.confirmBody'.trParams({
          'amount': '\$${_money(_toPay)}',
          'count': '${widget.passengers.length}',
          'phone': '+252 $phone',
        })),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('common.cancel'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('payment.confirm'.tr),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await flightBookingController.book(
      trip: widget.trip,
      paymentTypeId: _evcPaymentTypeId,
      passengers: widget.passengers,
      evcNumber: '252$phone',
      promoCode: _promoCode,
      useWallet: _walletUse > 0,
    );
    // A changed fare updates trip.total; redraw so the new amount shows.
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final booking = flightBookingController.isLoading.value;
      return PopScope(
        canPop: !booking,
        child: Scaffold(
          backgroundColor: Sp.canvas,
          body: SafeArea(
            bottom: false,
            child: booking
                ? _waiting()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SpHeader(
                        title: 'payment.title'.tr,
                        subtitle: 'payment.subtitle'.tr,
                      ),
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 2, 16, 10),
                        child: SpSteps(current: 2),
                      ),
                      Expanded(
                        child: Form(
                          key: _formKey,
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            children: [
                              TripSummaryCard(trip: widget.trip),
                              const SizedBox(height: 12),
                              _breakdownCard(),
                              const SizedBox(height: 12),
                              _promoCard(),
                              const SizedBox(height: 12),
                              if (_walletBalance > 0) ...[
                                _walletCard(),
                                const SizedBox(height: 12),
                              ],
                              _methodCard(),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          bottomNavigationBar: booking
              ? null
              : FareBar(
                  trip: widget.trip,
                  deductions: _deductions,
                  buttonLabel:
                      "${'payment.pay'.tr} \$${_money(_toPay)}",
                  onPressed: _confirm,
                ),
        ),
      );
    });
  }

  // FR-PAY-001
  Widget _breakdownCard() {
    final seats = widget.passengers.length;
    return SpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('payment.breakdown'.tr, style: Sp.h2),
          const SizedBox(height: 12),
          _row(
              "${'payment.fareFor'.tr} $seats "
              "${seats == 1 ? 'results.passenger'.tr : 'results.passengers'.tr}",
              "\$${_money(widget.trip.fare)}"),
          _row('passenger.taxesAndFees'.tr, "\$${_money(widget.trip.tax)}"),
          for (final d in _deductions.entries)
            _row(d.key, "-\$${_money(d.value)}"),
          const Divider(height: 20, color: Sp.line),
          _row('passenger.total'.tr, "\$${_money(_toPay)}", strong: true),
          if (!Money.isUsd)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('currency.payNote'.trParams({'amount': Money.show(_toPay)}), style: Sp.small),
            ),
        ],
      ),
    );
  }

  Future<void> _applyPromo() async {
    final code = _promo.text.trim().toUpperCase();
    if (code.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _checkingPromo = true;
      _promoError = null;
    });
    try {
      // The code is checked against the price the booking will use.
      await FlightSearchService.priceTrip(widget.trip);
      final discount = await FlightSearchService.validatePromo(widget.trip, code);
      setState(() {
        _promoCode = code;
        _discount = discount;
      });
    } on PromoRefused catch (e) {
      setState(() => _promoError =
          e.message.isNotEmpty ? e.message : 'promo.invalid'.tr);
    } catch (_) {
      setState(() => _promoError = 'common.error'.tr);
    } finally {
      if (mounted) setState(() => _checkingPromo = false);
    }
  }

  void _dropPromo() => setState(() {
        _promoCode = null;
        _discount = 0;
        _promo.text = '';
      });

  Widget _promoCard() => SpCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('promo.title'.tr, style: Sp.h2),
            const SizedBox(height: 10),
            if (_promoCode != null)
              Row(
                children: [
                  const Icon(Icons.local_offer_rounded, color: Sp.green, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                        'promo.applied'.trParams(
                            {'code': _promoCode!, 'amount': '\$${_money(_discount)}'}),
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, color: Sp.green)),
                  ),
                  TextButton(
                      onPressed: _dropPromo, child: Text('promo.remove'.tr)),
                ],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _promo,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _applyPromo(),
                      decoration: InputDecoration(
                        hintText: 'promo.hint'.tr,
                        errorText: _promoError,
                        errorMaxLines: 2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 104,
                    child: SpButton(
                      label: 'promo.apply'.tr,
                      height: 48,
                      style: SpButtonStyle.outline,
                      busy: _checkingPromo,
                      onPressed: _checkingPromo ? null : _applyPromo,
                    ),
                  ),
                ],
              ),
          ],
        ),
      );

  Widget _walletCard() => SpCard(
        child: Row(
          children: [
            const SpIconTile(Icons.account_balance_wallet_outlined, size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('wallet.useTitle'.tr, style: Sp.h3),
                  Text(
                      'wallet.available'
                          .trParams({'amount': '\$${_money(_walletBalance)}'}),
                      style: Sp.small),
                ],
              ),
            ),
            Switch(
              value: _useWallet,
              onChanged: (v) => setState(() => _useWallet = v),
            ),
          ],
        ),
      );

  Widget _row(String label, String value, {bool strong = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(label, style: strong ? Sp.h3 : Sp.body)),
            Text(value,
                style: TextStyle(
                    fontSize: strong ? 19 : 14.5,
                    fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
                    color: Sp.ink)),
          ],
        ),
      );

  // FR-PAY-002, FR-PAY-003. EVC Plus is what SafarPlus can take today; the
  // other gateways of the design are listed so customers see them coming.
  Widget _methodCard() {
    return SpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('payment.methodTitle'.tr, style: Sp.h2),
          const SizedBox(height: 6),
          _method('payment.evcPlus'.tr, 'payment.mobileMoneyHint'.tr,
              Icons.phone_iphone_rounded,
              selected: true),
          for (final m in const ['ZAAD', 'SAHAL', 'M-Pesa'])
            _method(m, 'payment.mobileMoneyHint'.tr, Icons.phone_iphone_rounded),
          _method('payment.card'.tr, 'payment.cardHint'.tr,
              Icons.credit_card_rounded),
          const SizedBox(height: 10),
          TextFormField(
            controller: _evc,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(9),
            ],
            decoration: InputDecoration(
              labelText: 'payment.evcNumber'.tr,
              hintText: 'register.phoneHint'.tr,
              prefixText: '+252 ',
              errorMaxLines: 2,
            ),
            validator: (v) => _evcPattern.hasMatch(v?.trim() ?? '')
                ? null
                : 'payment.invalidEvc'.tr,
            // A full number needs no more typing: drop the keyboard so the
            // Pay bar underneath shows.
            onChanged: (v) {
              if (v.length == 9) FocusScope.of(context).unfocus();
            },
            onFieldSubmitted: (_) => _confirm(),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.verified_user_outlined, size: 16, color: Sp.green),
              const SizedBox(width: 6),
              Expanded(child: Text('payment.notChargedNote'.tr, style: Sp.small)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _method(String name, String hint, IconData icon,
          {bool selected = false}) =>
      Opacity(
        opacity: selected ? 1 : 0.55,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              SpIconTile(icon, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: Sp.h3),
                    Text(hint, style: Sp.small),
                  ],
                ),
              ),
              if (selected)
                const Icon(Icons.radio_button_checked, color: Sp.blue)
              else
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: Sp.amberTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text('common.soon'.tr,
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Sp.amberInk)),
                ),
            ],
          ),
        ),
      );

  /// Shown while the API waits for the customer to approve on their phone.
  Widget _waiting() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.phonelink_ring_rounded,
                size: 56, color: AppColors.appColorPrimary),
            const SizedBox(height: 18),
            CommonText(
              text: 'payment.waiting'.tr,
              fontSize: 18.0,
              weight: FontWeight.w700,
              color: AppColors.appColorPrimaryDark,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            CommonText(
              text: 'payment.waitingHint'.tr,
              fontSize: 13.5,
              color: AppColors.appColorTextDarkGray,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
