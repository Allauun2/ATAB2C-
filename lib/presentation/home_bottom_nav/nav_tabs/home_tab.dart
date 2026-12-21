import '../../booking_history/view/manage_booking_screen.dart';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/configs/sp.dart';
import '../../../app/data/app_content.dart';
import '../../../app/data/data_controller.dart';
import '../../../app/data/providers.dart';
import '../../../app/utils/custom_widgets/sp_widgets.dart';
import '../../auth/view/login_screen.dart';
import '../model/booking_trip.dart';
import '../views/flight_results.dart';
import 'for_you.dart';
import '../../../app/data/analytics.dart';
import 'components/search_tabs/cityselection.dart';
import 'travel_services_screen.dart';

/// FR-HOM. The home screen of the prototype: the two things SafarPlus sells
/// side by side in one search card, the four quick actions under it, then
/// where customers fly, who flies them and how they pay.
class HomeTab extends StatefulWidget {
  const HomeTab({this.onOpenTab, super.key});

  /// Switches the bottom navigation to another tab (0 home .. 3 more).
  final ValueChanged<int>? onOpenTab;

  @override
  State<HomeTab> createState() => HomeTabState();
}

class Place {
  const Place(this.code, this.name);
  final String code, name;
}

class HomeTabState extends State<HomeTab> {
  static const _maxSeated = 9;

  final _dataController = Get.put(DataController());
  final _scroll = ScrollController();
  final _content = Get.put(AppContentController());
  Worker? _popupWorker;
  Worker? _pushWorker;

  int _product = 0; // 0 flights, 1 cargo
  int _searchCount = 0; // reloads "For you" after each search
  bool _roundTrip = false;

  // Mogadishu is where nearly every SafarPlus journey starts (FR-HOM-005).
  Place? _from = const Place('MGQ', 'Mogadishu');
  Place? _to;
  late DateTime _depart;
  late DateTime _return;

  int _adults = 1, _children = 0, _infants = 0;

  // Cargo
  Place? _cargoTo;
  late DateTime _cargoDate;
  int _weight = 50;

  String? _error;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _depart = today;
    _return = today.add(const Duration(days: 3));
    _cargoDate = today;
    // A pop-up may come from the cache straight away or from the network later.
    _popupWorker = ever(_content.items, (_) => _showPopup());
    _pushWorker = ever(_content.pending, (AppContentItem? item) {
      if (item == null || !mounted) return;
      _content.pending.value = null;
      _openContent(item);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _showPopup());
  }

  @override
  void dispose() {
    _popupWorker?.dispose();
    _pushWorker?.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------- helpers

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  String _day(DateTime d) => DateFormat('d MMM').format(d);
  String _weekday(DateTime d) => DateFormat('EEEE').format(d);

  String get _travellers {
    final seated = _adults + _children;
    final parts = <String>[
      '$seated ${seated == 1 ? 'home.adult'.tr : 'home.adults'.tr}',
      if (_infants > 0)
        '$_infants ${_infants == 1 ? 'home.infant'.tr : 'home.infants'.tr}',
    ];
    if (_children > 0) {
      parts[0] = '$_adults ${_adults == 1 ? 'home.adult'.tr : 'home.adults'.tr}'
          ', $_children ${_children == 1 ? 'home.child'.tr : 'home.children'.tr}';
    }
    return parts.join(', ');
  }

  Future<void> _pickDate(DateTime initial, DateTime first,
      ValueChanged<DateTime> onPicked) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first) ? first : initial,
      firstDate: first,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => onPicked(picked));
  }

  /// FR-SRC-002. The airport list is searchable by city, airport and code;
  /// the airport held by the other end of the route is left out (FR-SRC-003).
  void _pickPlace(ValueChanged<Place> onPicked,
      {required String title, Place? exclude}) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Sp.rXl)),
      ),
      builder: (_) => CitySelectionModal(
        title: title,
        exclude: exclude?.code,
        onCitySelected: (selected) {
          final parts = selected.split(',');
          final code = parts[0].trim();
          final name = parts.length > 1 ? parts[1].trim() : code;
          setState(() {
            onPicked(Place(code, name));
            _error = null;
          });
          _rememberCity(code, name);
        },
      ),
    );
  }

  /// Keeps the last airports picked at the top of the list next time.
  Future<void> _rememberCity(String code, String name) async {
    final prefs = await SharedPreferences.getInstance();
    final recent = GetProviders.cityData[0]['value'] as List<dynamic>;
    recent.removeWhere((c) => c['code'] == code);
    recent.insert(0, {'name': name, 'code': code});
    if (recent.length > 5) recent.removeLast();
    await prefs.setStringList(
      'recentCities',
      [for (final c in recent) json.encode({'name': c['name'], 'code': c['code']})],
    );
  }

  /// FR-HOM-005. A popular destination drops straight into the search.
  void setDestination(String code, String city) {
    setState(() {
      _product = 0;
      _to = Place(code, city);
      _error = null;
    });
    _scroll.animateTo(0,
        duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
  }

  // ------------------------------------------------------ dynamic content

  /// A route fills the search form; otherwise a link opens in the browser.
  void _openContent(AppContentItem item) {
    if (item.toAirport != null) {
      if (item.fromAirport != null) {
        _from = item.fromAirport == 'MGQ'
            ? const Place('MGQ', 'Mogadishu')
            : Place(item.fromAirport!, item.fromAirport!);
      }
      setDestination(item.toAirport!,
          item.placement == 'destination' ? item.title : item.toAirport!);
    } else if (item.linkUrl != null) {
      launchUrl(Uri.parse(item.linkUrl!), mode: LaunchMode.externalApplication);
    }
  }

  bool _popupOpen = false;

  Future<void> _showPopup() async {
    if (_popupOpen || !mounted || _content.of('popup').isEmpty) return;
    _popupOpen = true;
    final item = await _content.takeUnseenPopup();
    if (item == null || !mounted) {
      _popupOpen = false;
      return;
    }
    final acts = item.toAirport != null || item.linkUrl != null;
    await showDialog(
      context: context,
      builder: (dialog) => Dialog(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Sp.rXl)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (item.imageUrl != null)
              AspectRatio(aspectRatio: 16 / 9, child: _contentImage(item.imageUrl!)),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item.badge != null) ...[
                    SpTag(item.badge!),
                    const SizedBox(height: 8),
                  ],
                  Text(item.title, style: Sp.h2),
                  if (item.body != null) ...[
                    const SizedBox(height: 6),
                    Text(item.body!, style: Sp.body),
                  ],
                  const SizedBox(height: 18),
                  SpButton(
                    label: acts ? 'home.popupCta'.tr : 'home.close'.tr,
                    height: 48,
                    onPressed: () {
                      Navigator.pop(dialog);
                      if (acts) _openContent(item);
                    },
                  ),
                  if (acts)
                    TextButton(
                      onPressed: () => Navigator.pop(dialog),
                      child: Text('home.close'.tr,
                          style: const TextStyle(color: Sp.muted)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    _popupOpen = false;
  }

  Widget _contentImage(String url) => Image.network(url,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) =>
          Container(decoration: const BoxDecoration(gradient: Sp.sky)));

  // FR-HOM: promotional banners, managed in the BackOffice.
  Widget _banners() => Obx(() {
        final banners = _content.of('banner');
        if (banners.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 18),
          child: SizedBox(
            height: 150,
            child: PageView.builder(
              controller: PageController(viewportFraction: 0.9),
              padEnds: banners.length == 1,
              itemCount: banners.length,
              itemBuilder: (_, i) => Padding(
                padding: EdgeInsets.only(left: i == 0 ? 18 : 6, right: 6),
                child: _bannerCard(banners[i]),
              ),
            ),
          ),
        );
      });

  Widget _bannerCard(AppContentItem b) => GestureDetector(
        onTap: () => _openContent(b),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Sp.rLg),
          child: Stack(
            fit: StackFit.expand,
            children: [
              b.imageUrl != null
                  ? _contentImage(b.imageUrl!)
                  : Container(decoration: const BoxDecoration(gradient: Sp.sky)),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xB30B1B3F)],
                  ),
                ),
              ),
              if (b.badge != null)
                Positioned(top: 12, left: 12, child: SpTag(b.badge!)),
              Positioned(
                left: 14,
                right: 14,
                bottom: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Colors.white)),
                    if (b.body != null)
                      Text(b.body!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12.5, color: Colors.white70)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  // Special offers, managed in the BackOffice.
  Widget _offers() => Obx(() {
        final offers = _content.of('offer');
        if (offers.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('home.offers'.tr),
              const SizedBox(height: 10),
              SizedBox(
                height: offers.any((o) => o.imageUrl != null) ? 214 : 116,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  itemCount: offers.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => _offerCard(offers[i]),
                ),
              ),
            ],
          ),
        );
      });

  Widget _offerCard(AppContentItem o) => SizedBox(
        width: 240,
        child: SpCard(
          padding: EdgeInsets.zero,
          onTap: () => _openContent(o),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (o.imageUrl != null)
                SizedBox(
                    height: 98, width: double.infinity, child: _contentImage(o.imageUrl!)),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (o.badge != null) ...[
                      SpTag(o.badge!),
                      const SizedBox(height: 6),
                    ],
                    Text(o.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Sp.h3),
                    if (o.body != null)
                      Text(o.body!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Sp.small),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  // -------------------------------------------------------------- search

  void _search() {
    // FR-SRC-003, FR-SRC-008
    if (_to == null) {
      setState(() => _error = 'home.errDestination'.tr);
      return;
    }
    if (_from == null) {
      setState(() => _error = 'home.errOrigin'.tr);
      return;
    }
    if (_from!.code == _to!.code) {
      setState(() => _error = 'home.errSameAirport'.tr);
      return;
    }
    // FR-SRC-007
    if (_infants > _adults) {
      setState(() => _error = 'home.errInfants'.tr);
      return;
    }
    if (_adults + _children > _maxSeated) {
      setState(() => _error = 'home.errMaxPax'.tr);
      return;
    }
    setState(() => _error = null);
    Analytics.track('search', '${_from!.code}-${_to!.code}');
    RecentSearch.save(RecentSearch(
      from: _from!.code,
      fromName: _from!.name,
      to: _to!.code,
      toName: _to!.name,
      depart: _depart,
      back: _roundTrip ? _return : null,
      adults: _adults,
      children: _children,
      infants: _infants,
    )).then((_) {
      if (mounted) setState(() => _searchCount++);
    });
    Get.to(() => FlightResultsScreen(
          from: _from!.code,
          to: _to!.code,
          departDate: _depart,
          returnDate: _roundTrip ? _return : null,
          party: TravellerParty(
            adults: _adults,
            children: _children,
            infants: _infants,
            childAges: List.filled(_children, 8),
            cabin: 'Economy',
          ),
        ));
  }

  // --------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Sp.canvas,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _topBar(),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.only(bottom: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _heroAndCard(),
                    _banners(),
                    const SizedBox(height: 18),
                    _quickActions(),
                    const SizedBox(height: 22),
                    Obx(() => ForYouSection(
                          key: ValueKey('${_dataController.myLoggedIn.value}-$_searchCount'),
                          onRoute: (from, to) {
                            setState(() => _from = from == 'MGQ'
                                ? const Place('MGQ', 'Mogadishu')
                                : Place(from, from));
                            setDestination(to, to);
                          },
                          onRecent: (r) {
                            setState(() {
                              _product = 0;
                              _from = Place(r.from, r.fromName);
                              _to = Place(r.to, r.toName);
                              _depart = r.depart;
                              _roundTrip = r.back != null;
                              if (r.back != null) _return = r.back!;
                              _adults = r.adults;
                              _children = r.children;
                              _infants = r.infants;
                            });
                            _search();
                          },
                        )),
                    _popularDestinations(),
                    const SizedBox(height: 22),
                    _offers(),
                    _airlines(),
                    const SizedBox(height: 22),
                    _payment(),
                    const SizedBox(height: 18),
                    _services(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // FR-HOM-001, FR-HOM-002
  Widget _topBar() => Container(
        color: Sp.surface,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        child: Row(
          children: [
            const SpLogo(height: 30),
            const Spacer(),
            Obx(() => _accountButton(_dataController.myLoggedIn.value)),
            const SizedBox(width: 8),
            SpSupportButton(message: 'support.whatsappIntro'.tr),
          ],
        ),
      );

  Widget _accountButton(bool signedIn) {
    final initials = _initials;
    return Material(
      color: signedIn ? Sp.blueTint : Sp.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: signedIn ? Sp.blueTint : Sp.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => signedIn
            ? widget.onOpenTab?.call(3)
            : Get.to(() => LoginScreen()),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: signedIn
                ? Text(initials,
                    style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: Sp.blue))
                : const Icon(Icons.person_outline_rounded,
                    size: 21, color: Sp.blue),
          ),
        ),
      ),
    );
  }

  String get _initials {
    final words = _dataController.myName.value
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    return (words.first[0] + (words.length > 1 ? words.last[0] : ''))
        .toUpperCase();
  }

  Widget _heroAndCard() => Stack(
        children: [
          Container(
            height: 150,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Sp.ink, Color(0xFF1550C8)],
              ),
            ),
            child: CustomPaint(painter: _HeroPainter(), child: const SizedBox.expand()),
          ),
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('home.heroTitle'.tr,
                        style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Colors.white)),
                    const SizedBox(height: 4),
                    Text('home.heroBody'.tr,
                        style: TextStyle(
                            fontSize: 13.5,
                            color: Colors.white.withOpacity(0.82))),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: _searchCard(),
              ),
            ],
          ),
        ],
      );

  // FR-HOM-003
  Widget _searchCard() => SpCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            Row(
              children: [
                _productTab(0, Icons.flight_takeoff_rounded, 'home.flights'.tr),
                _productTab(1, Icons.inventory_2_outlined, 'home.cargo'.tr),
              ],
            ),
            const Divider(height: 1, color: Sp.line),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
              child: _product == 0 ? _flightForm() : _cargoForm(),
            ),
          ],
        ),
      );

  Widget _productTab(int index, IconData icon, String label) {
    final on = _product == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() {
          _product = index;
          _error = null;
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: on ? Sp.blue : Colors.transparent,
                width: 2.5,
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: on ? Sp.blue : Sp.muted),
              const SizedBox(width: 7),
              Text(label,
                  style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: on ? Sp.ink : Sp.muted)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _flightForm() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // FR-SRC-001
          Align(
            alignment: Alignment.centerLeft,
            child: _segmented(
              ['home.oneWay'.tr, 'home.return'.tr],
              _roundTrip ? 1 : 0,
              (i) => setState(() => _roundTrip = i == 1),
            ),
          ),
          const SizedBox(height: 14),
          Stack(
            children: [
              Column(
                children: [
                  _placeField(
                      'home.from'.tr,
                      _from,
                      'home.chooseOrigin'.tr,
                      () => _pickPlace((p) => _from = p,
                          title: 'city.whereFrom'.tr, exclude: _to)),
                  const SizedBox(height: 8),
                  _placeField(
                      'home.to'.tr,
                      _to,
                      'home.chooseDestination'.tr,
                      () => _pickPlace((p) => _to = p,
                          title: 'city.whereTo'.tr, exclude: _from)),
                ],
              ),
              // FR-SRC-004
              Positioned(
                right: 6,
                top: 56,
                child: _swapButton(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_roundTrip)
            Row(
              children: [
                Expanded(
                  child: _field('home.depart'.tr, _day(_depart),
                      _weekday(_depart), () {
                    _pickDate(_depart, _today, (d) {
                      _depart = d;
                      if (_return.isBefore(d)) _return = d;
                    });
                  }),
                ),
                const SizedBox(width: 8),
                Expanded(
                  // FR-SRC-005
                  child: _field('home.returnDate'.tr, _day(_return),
                      _weekday(_return),
                      () => _pickDate(_return, _depart, (d) => _return = d)),
                ),
              ],
            )
          else
            _field('home.depart'.tr, _day(_depart), _weekday(_depart),
                () => _pickDate(_depart, _today, (d) {
                      _depart = d;
                      if (_return.isBefore(d)) _return = d;
                    })),
          const SizedBox(height: 8),
          _field('home.travellers'.tr, _travellers, null, _openTravellers),
          if (_error != null) ...[
            const SizedBox(height: 10),
            _errorLine(_error!),
          ],
          const SizedBox(height: 14),
          SpButton(
            label: 'home.searchAll'.tr,
            icon: Icons.search_rounded,
            onPressed: _search,
          ),
        ],
      );

  Widget _cargoForm() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _placeField(
              'home.from'.tr,
              _from,
              'home.chooseOrigin'.tr,
              () => _pickPlace((p) => _from = p,
                  title: 'city.whereFrom'.tr, exclude: _cargoTo)),
          const SizedBox(height: 8),
          _placeField(
              'home.to'.tr,
              _cargoTo,
              'home.chooseDestination'.tr,
              () => _pickPlace((p) => _cargoTo = p,
                  title: 'city.whereTo'.tr, exclude: _from)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _field('home.date'.tr, _day(_cargoDate),
                    _weekday(_cargoDate),
                    () => _pickDate(_cargoDate, _today, (d) => _cargoDate = d)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _field('home.weight'.tr, '$_weight',
                    'home.kilograms'.tr, _openWeight),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SpButton(
            label: 'home.searchCargo'.tr,
            icon: Icons.search_rounded,
            onPressed: () => _openCargo(track: false),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => _openCargo(track: true),
              child: Text('home.trackCargoLink'.tr,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700, color: Sp.blue)),
            ),
          ),
        ],
      );

  void _openCargo({required bool track}) => widget.onOpenTab?.call(2);

  Widget _segmented(List<String> labels, int selected, ValueChanged<int> onTap) =>
      Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Sp.canvas,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < labels.length; i++)
              GestureDetector(
                onTap: () => onTap(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    color: i == selected ? Sp.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: i == selected ? Sp.card : null,
                  ),
                  child: Text(labels[i],
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: i == selected ? Sp.ink : Sp.muted)),
                ),
              ),
          ],
        ),
      );

  Widget _placeField(
          String label, Place? place, String placeholder, VoidCallback onTap) =>
      _box(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Sp.label),
            const SizedBox(height: 2),
            if (place == null)
              Text(placeholder,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700, color: Sp.muted))
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: Text(place.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Sp.ink)),
                  ),
                  const SizedBox(width: 6),
                  Text(place.code,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Sp.muted)),
                ],
              ),
          ],
        ),
      );

  Widget _field(String label, String value, String? hint, VoidCallback onTap) =>
      _box(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Sp.label),
            const SizedBox(height: 2),
            Text(value,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w800, color: Sp.ink)),
            if (hint != null)
              Text(hint,
                  style: const TextStyle(fontSize: 12.5, color: Sp.muted)),
          ],
        ),
      );

  Widget _box({required Widget child, required VoidCallback onTap}) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Sp.rMd),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          decoration: BoxDecoration(
            border: Border.all(color: Sp.line, width: 1.4),
            borderRadius: BorderRadius.circular(Sp.rMd),
          ),
          child: child,
        ),
      );

  Widget _swapButton() => Material(
        color: Sp.surface,
        shape: const CircleBorder(side: BorderSide(color: Sp.line, width: 1.4)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => setState(() {
            final t = _from;
            _from = _to;
            _to = t;
            _error = null;
          }),
          child: const SizedBox(
            width: 34,
            height: 34,
            child: Icon(Icons.swap_vert_rounded, size: 19, color: Sp.blue),
          ),
        ),
      );

  Widget _errorLine(String text) => Row(
        children: [
          const Icon(Icons.error_outline_rounded, size: 16, color: Sp.red),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 12.5, color: Sp.red)),
          ),
        ],
      );

  // FR-SRC-006, FR-SRC-007
  void _openTravellers() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Sp.rXl)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          void change(VoidCallback fn) {
            setSheet(fn);
            setState(() {});
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('home.passengers'.tr, style: Sp.h1),
                const SizedBox(height: 10),
                _counter(
                  'home.adults'.tr,
                  'home.adultsAge'.tr,
                  _adults,
                  min: 1,
                  max: _maxSeated - _children,
                  onChanged: (v) => change(() {
                    _adults = v;
                    if (_infants > _adults) _infants = _adults;
                  }),
                ),
                _counter(
                  'home.children'.tr,
                  'home.childrenAge'.tr,
                  _children,
                  min: 0,
                  max: _maxSeated - _adults,
                  onChanged: (v) => change(() => _children = v),
                ),
                _counter(
                  'home.infants'.tr,
                  'home.infantsAge'.tr,
                  _infants,
                  min: 0,
                  // FR-SRC-007: at most one infant per adult.
                  max: _adults,
                  onChanged: (v) => change(() => _infants = v),
                ),
                const SizedBox(height: 14),
                SpButton(
                  label: 'common.done'.tr,
                  style: SpButtonStyle.navy,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openWeight() {
    final controller = TextEditingController(text: '$_weight');
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Sp.rXl)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 4, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('home.weightTitle'.tr, style: Sp.h1),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'home.weight'.tr,
                suffixText: 'KG',
              ),
            ),
            const SizedBox(height: 14),
            SpButton(
              label: 'common.done'.tr,
              style: SpButtonStyle.navy,
              onPressed: () {
                // FR-CGO-001: at least 1 KG.
                final v = int.tryParse(controller.text.trim()) ?? _weight;
                setState(() => _weight = v < 1 ? 1 : v);
                Navigator.of(ctx).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _counter(String title, String note, int value,
          {required int min,
          required int max,
          required ValueChanged<int> onChanged}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Sp.h3),
                  Text(note, style: Sp.small),
                ],
              ),
            ),
            _step(Icons.remove_rounded,
                value > min ? () => onChanged(value - 1) : null),
            SizedBox(
              width: 38,
              child: Text('$value',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800, color: Sp.ink)),
            ),
            _step(Icons.add_rounded,
                value < max ? () => onChanged(value + 1) : null),
          ],
        ),
      );

  Widget _step(IconData icon, VoidCallback? onTap) => Material(
        color: onTap == null ? Sp.canvas : Sp.blueTint,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon,
                size: 19, color: onTap == null ? Sp.muted : Sp.blue),
          ),
        ),
      );

  // FR-HOM-004
  Widget _quickActions() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            _quickAction(Icons.flight_takeoff_rounded, 'home.flightSearch'.tr,
                () => setState(() => _product = 0)),
            _quickAction(Icons.inventory_2_outlined, 'home.sendCargo'.tr,
                () => widget.onOpenTab?.call(2)),
            _quickAction(Icons.travel_explore_rounded, 'home.trackCargo'.tr,
                () => widget.onOpenTab?.call(2)),
            _quickAction(Icons.work_outline_rounded, 'home.manageBooking'.tr,
                () => Get.to(() => const ManageBookingScreen())),
          ],
        ),
      );

  Widget _quickAction(IconData icon, String label, VoidCallback onTap) =>
      Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Sp.rMd),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            child: Column(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Sp.surface,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: Sp.card,
                  ),
                  child: Icon(icon, size: 21, color: Sp.blue),
                ),
                const SizedBox(height: 7),
                Text(label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: const TextStyle(
                        fontSize: 11.5,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                        color: Sp.ink)),
              ],
            ),
          ),
        ),
      );

  // FR-HOM-005
  // Destinations set in the BackOffice replace the built-in list.
  Widget _popularDestinations() => Obx(() {
        final featured = _content.of('destination');
        return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('home.popular'.tr),
          const SizedBox(height: 10),
          SizedBox(
            height: 118,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              itemCount: featured.isNotEmpty
                  ? featured.length
                  : GetProviders.popularDestinations.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                if (featured.isNotEmpty) {
                  final d = featured[i];
                  return GestureDetector(
                    onTap: () => _openContent(d),
                    child: _destinationCard(d.toAirport!, d.title, i,
                        imageUrl: d.imageUrl, note: d.badge ?? d.body),
                  );
                }
                final d = GetProviders.popularDestinations[i];
                return GestureDetector(
                  onTap: () => setDestination(d['code']!, d['city']!),
                  child: _destinationCard(d['code']!, d['city']!, i),
                );
              },
            ),
          ),
        ],
      );
      });

  static const _tints = [
    Color(0xFFE8F0FF),
    Color(0xFFE6F7F1),
    Color(0xFFEFEAFB),
    Color(0xFFFDF0E7),
    Color(0xFFE9F4FD),
  ];

  Widget _destinationCard(String code, String city, int i,
          {String? imageUrl, String? note}) =>
      Container(
          width: 148,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: _tints[i % _tints.length],
            borderRadius: BorderRadius.circular(Sp.rLg),
          ),
          child: Stack(
            children: [
              if (imageUrl != null) ...[
                Positioned.fill(child: _contentImage(imageUrl)),
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xCC0B1B3F)],
                      ),
                    ),
                  ),
                ),
              ],
              Positioned(
                top: 2,
                left: 10,
                child: Text(code,
                    style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w800,
                        color: (imageUrl != null ? Colors.white : Sp.ink)
                            .withOpacity(imageUrl != null ? 0.35 : 0.10))),
              ),
              Positioned(
                left: 14,
                right: 12,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(city,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: imageUrl != null ? Colors.white : Sp.ink)),
                    const SizedBox(height: 2),
                    Text(note ?? 'home.fromMogadishu'.tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: imageUrl != null
                            ? const TextStyle(fontSize: 12.5, color: Colors.white70)
                            : Sp.small),
                  ],
                ),
              ),
            ],
          ),
      );

  // FR-HOM-006
  Widget _airlines() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('home.airlines'.tr),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final name in GetProviders.airlinesOnSafarPlus)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: Sp.surface,
                      borderRadius: BorderRadius.circular(Sp.rMd),
                      boxShadow: Sp.card,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _airlineBadge(name),
                        const SizedBox(width: 8),
                        Text(name,
                            style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: Sp.ink)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      );

  Widget _airlineBadge(String name) {
    final words = name.split(' ').where((w) => w.isNotEmpty).toList();
    final initials =
        (words.first[0] + (words.length > 1 ? words[1][0] : '')).toUpperCase();
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Sp.blueTint,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(initials,
          style: const TextStyle(
              fontSize: 11, fontWeight: FontWeight.w800, color: Sp.blue)),
    );
  }

  // FR-HOM-007
  Widget _payment() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('home.paymentTitle'.tr),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: SpCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const SpIconTile(Icons.phone_iphone_rounded, size: 38),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('home.evcPlus'.tr, style: Sp.h3),
                            Text('home.evcBody'.tr, style: Sp.small),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('home.paymentMore'.tr, style: Sp.small),
                ],
              ),
            ),
          ),
        ],
      );

  // FR-HOM-008
  Widget _services() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: SpCard(
          onTap: () => Get.to(() => const TravelServicesScreen()),
          child: Row(
            children: [
              const SpIconTile(Icons.luggage_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('home.servicesTitle'.tr, style: Sp.h3),
                    Text('home.servicesBody'.tr, style: Sp.small),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Sp.muted),
            ],
          ),
        ),
      );

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Text(text, style: Sp.h1),
      );
}

/// Faint dotted route across the hero, as in the prototype.
class _HeroPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final route = Path()
      ..moveTo(-w * 0.05, h * 0.78)
      ..quadraticBezierTo(w * 0.45, -h * 0.35, w * 1.1, h * 0.35);
    final metric = route.computeMetrics().first;
    final dot = Paint()..color = Colors.white.withOpacity(0.33);
    for (double d = 0; d < metric.length; d += 10) {
      canvas.drawCircle(metric.getTangentForOffset(d)!.position, 1.3, dot);
    }
    final glow = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.92, h * 0.1), math.max(w, h) * 0.38, glow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
