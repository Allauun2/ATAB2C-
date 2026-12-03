import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/configs/sp.dart';
import '../../../app/utils/custom_widgets/sp_widgets.dart';
import '../../auth/view/guest_account_prompt.dart';
import '../controller/flight_search_service.dart';
import '../model/booking_trip.dart';
import '../model/flight_quote_model.dart';
import 'passenger_details.dart';

/// FR-RES. Search results and fare selection: a date strip, sorting and
/// filters, one card per flight, and the fares of that flight under
/// "Choose fare".
class FlightResultsScreen extends StatefulWidget {
  const FlightResultsScreen({
    required this.from,
    required this.to,
    required this.departDate,
    required this.party,
    this.returnDate,
    super.key,
  });

  final String from, to; // airport codes
  final DateTime departDate;
  final DateTime? returnDate;
  final TravellerParty party;

  @override
  State<FlightResultsScreen> createState() => _FlightResultsScreenState();
}

enum _Sort { cheapest, fastest, earliest }

/// Every fare offered on one physical flight. The quote API returns one entry
/// per fare, so entries that share a flight number and departure are the
/// fares of the same flight.
class _Flight {
  _Flight(this.fares);

  final List<QuotedFlight> fares;

  QuotedFlight get cheapest =>
      fares.reduce((a, b) => a.total <= b.total ? a : b);
  double get price => cheapest.total;
  OutBound get out => cheapest.flight.outBound!;
  OutBound? get back => cheapest.flight.inBound;
  String get airline => cheapest.airline;

  String get flightNumbers {
    final numbers = <String>{
      for (final s in out.segments ?? <Segments>[]) '${s.flightNumber}',
      for (final s in back?.segments ?? <Segments>[]) '${s.flightNumber}',
    }..removeWhere((n) => n.isEmpty || n == 'null');
    return numbers.join(', ');
  }

  int get minutes {
    int of(OutBound? b) => int.tryParse('${b?.duration}') ?? 0;
    return of(out) + of(back);
  }

  int get stops {
    int of(OutBound? b) =>
        ((b?.segments?.length ?? 1) - 1).clamp(0, 9).toInt();
    return of(out) + (back == null ? 0 : of(back));
  }

  String get departureKey => '${out.departureDateTime}';

  /// Key that puts every fare of one flight in the same group.
  static String keyOf(QuotedFlight q) {
    String part(OutBound? b) {
      if (b == null) return '';
      final numbers =
          (b.segments ?? <Segments>[]).map((s) => '${s.flightNumber}').join('-');
      return '$numbers@${b.departureDateTime}';
    }

    return '${part(q.flight.outBound)}|${part(q.flight.inBound)}';
  }
}

class _FlightResultsScreenState extends State<FlightResultsScreen> {
  static final _api = DateFormat('yyyy-MM-dd');

  late DateTime _depart = widget.departDate;
  DateTime? get _return => widget.returnDate == null
      ? null
      : _depart.add(widget.returnDate!.difference(widget.departDate));

  List<QuotedFlight>? _quotes;
  bool _failed = false;
  int _requestNo = 0;

  _Sort _sort = _Sort.cheapest;
  bool _nonStopOnly = false;
  String? _airline; // null = all
  String? _expanded; // key of the flight showing its fares
  QuotedFlight? _chosenFare;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = ++_requestNo;
    setState(() {
      _quotes = null;
      _failed = false;
      _expanded = null;
      _chosenFare = null;
    });
    try {
      final flights = await FlightSearchService.search(
        from: widget.from,
        to: widget.to,
        departDate: _api.format(_depart),
        returnDate: _return == null ? null : _api.format(_return!),
        party: widget.party,
      );
      // A slower, older request must not overwrite a newer date's results.
      if (!mounted || request != _requestNo) return;
      setState(() => _quotes = flights);
    } on SearchFailure {
      if (!mounted || request != _requestNo) return;
      setState(() => _failed = true);
    }
  }

  // ------------------------------------------------------------- grouping

  List<_Flight> get _all {
    final groups = <String, List<QuotedFlight>>{};
    for (final q in _quotes ?? const <QuotedFlight>[]) {
      groups.putIfAbsent(_Flight.keyOf(q), () => []).add(q);
    }
    return [
      for (final fares in groups.values)
        _Flight(fares..sort((a, b) => a.total.compareTo(b.total)))
    ];
  }

  List<_Flight> get _shown {
    final list = [
      for (final f in _all)
        if ((!_nonStopOnly || f.stops == 0) &&
            (_airline == null || f.airline == _airline))
          f
    ];
    switch (_sort) {
      case _Sort.cheapest:
        list.sort((a, b) => a.price.compareTo(b.price));
      case _Sort.fastest:
        list.sort((a, b) => a.minutes.compareTo(b.minutes));
      case _Sort.earliest:
        list.sort((a, b) => a.departureKey.compareTo(b.departureKey));
    }
    return list;
  }

  /// FR-REG-001. A guest is offered an account once the flight is picked,
  /// and the flight is kept whatever they choose.
  Future<void> _select(QuotedFlight q) async {
    final trip = BookingTrip(selections: [q], party: widget.party);
    await showGuestAccountPrompt(context);
    if (!mounted) return;
    Get.to(() => PassengerDetailsScreen(trip: trip));
  }

  // --------------------------------------------------------------- format

  static String duration(int minutes) {
    if (minutes <= 0) return '';
    final h = minutes ~/ 60, m = minutes % 60;
    return h == 0 ? '${m}m' : (m == 0 ? '${h}h' : '${h}h ${m}m');
  }

  String _passengers() {
    final p = widget.party;
    final n = p.adults + p.children + p.infants;
    return '$n ${n == 1 ? 'results.passenger'.tr : 'results.passengers'.tr}';
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Sp.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SpHeader(
              title: '${widget.from}  →  ${widget.to}',
              subtitle: _subtitle(),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 2, 16, 12),
              child: SpSteps(current: 0),
            ),
            _dateStrip(),
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  String _subtitle() {
    final way = widget.returnDate == null
        ? 'home.oneWay'.tr
        : 'home.return'.tr;
    return '$way · ${DateFormat('EEE d MMM').format(_depart)} · ${_passengers()}';
  }

  // FR-RES-002. Nearby dates; the fares of other days are not quoted until
  // the day is chosen, so the strip carries dates only.
  Widget _dateStrip() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final first = _depart.subtract(const Duration(days: 2));
    final start = first.isBefore(today) ? today : first;
    return SizedBox(
      height: 72,
      child: ListView.separated(
        // Rebuild from the start so the chosen day is always in view.
        key: ValueKey(_depart.toIso8601String()),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 14,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final d = start.add(Duration(days: i));
          final on = d.year == _depart.year &&
              d.month == _depart.month &&
              d.day == _depart.day;
          return GestureDetector(
            onTap: on
                ? null
                : () {
                    _depart = d;
                    _load();
                  },
            child: Container(
              width: 66,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? Sp.ink : Sp.surface,
                borderRadius: BorderRadius.circular(Sp.rMd),
                border: Border.all(color: on ? Sp.ink : Sp.line),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(DateFormat('EEE').format(d),
                      style: TextStyle(
                          fontSize: 12,
                          color: on ? Colors.white70 : Sp.muted)),
                  const SizedBox(height: 2),
                  Text('${d.day}',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: on ? Colors.white : Sp.ink)),
                  Text(DateFormat('MMM').format(d),
                      style: TextStyle(
                          fontSize: 11,
                          color: on ? Colors.white70 : Sp.muted)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _body() {
    if (_failed) {
      return _message(Icons.wifi_off_rounded, 'results.failedTitle'.tr,
          'results.failedBody'.tr, onRetry: _load);
    }
    if (_quotes == null) {
      return const Center(child: CircularProgressIndicator(color: Sp.blue));
    }
    if (_quotes!.isEmpty) {
      return _message(Icons.search_off_rounded, 'results.emptyTitle'.tr,
          'results.emptyBody'.tr);
    }
    final shown = _shown;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _filters(),
        Expanded(
          child: shown.isEmpty
              // FR-RES-012
              ? _message(Icons.filter_alt_off_outlined,
                  'results.noMatchTitle'.tr, 'results.noMatchBody'.tr)
              : Builder(builder: (_) {
                  final cheapestKey = shown.length < 2
                      ? null
                      : _Flight.keyOf(shown
                          .reduce((a, b) => a.price <= b.price ? a : b)
                          .cheapest);
                  final timed = shown.where((f) => f.minutes > 0).toList();
                  final fastestKey = timed.length < 2
                      ? null
                      : _Flight.keyOf(timed
                          .reduce((a, b) => a.minutes <= b.minutes ? a : b)
                          .cheapest);
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    itemCount: shown.length,
                    itemBuilder: (_, i) => _card(shown[i],
                        cheapestKey: cheapestKey, fastestKey: fastestKey),
                  );
                }),
        ),
      ],
    );
  }

  Widget _message(IconData icon, String title, String body,
          {VoidCallback? onRetry}) =>
      Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 44, color: Sp.muted),
              const SizedBox(height: 14),
              Text(title, textAlign: TextAlign.center, style: Sp.h2),
              const SizedBox(height: 6),
              Text(body, textAlign: TextAlign.center, style: Sp.body),
              if (onRetry != null) ...[
                const SizedBox(height: 18),
                SizedBox(
                  width: 180,
                  child: SpButton(label: 'results.retry'.tr, onPressed: onRetry),
                ),
              ],
            ],
          ),
        ),
      );

  // FR-RES-003, FR-RES-004, FR-RES-005
  Widget _filters() {
    final airlines = <String>{for (final f in _all) f.airline}.toList()..sort();
    final anyStops = _all.any((f) => f.stops > 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _chip('results.cheapest'.tr, _sort == _Sort.cheapest,
                  () => setState(() => _sort = _Sort.cheapest)),
              _chip('results.fastest'.tr, _sort == _Sort.fastest,
                  () => setState(() => _sort = _Sort.fastest)),
              _chip('results.earliest'.tr, _sort == _Sort.earliest,
                  () => setState(() => _sort = _Sort.earliest)),
              if (anyStops)
                _chip('results.nonStopOnly'.tr, _nonStopOnly,
                    () => setState(() => _nonStopOnly = !_nonStopOnly),
                    outlined: true),
            ],
          ),
        ),
        if (airlines.length > 1)
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _chip('results.allAirlines'.tr, _airline == null,
                    () => setState(() => _airline = null)),
                for (final a in airlines)
                  _chip(a, _airline == a,
                      () => setState(() => _airline = _airline == a ? null : a)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _chip(String label, bool on, VoidCallback onTap,
          {bool outlined = false}) =>
      Padding(
        padding: const EdgeInsets.only(right: 8),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 15),
            decoration: BoxDecoration(
              color: on ? Sp.ink : Sp.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                  color: on
                      ? Sp.ink
                      : (outlined ? Sp.blue.withOpacity(0.4) : Sp.line)),
            ),
            child: Text(label,
                style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: on ? Colors.white : Sp.ink)),
          ),
        ),
      );

  // --------------------------------------------------------------- cards

  // FR-RES-006. The cheapest and the fastest flight are labelled from the
  // results actually shown.
  Widget _card(_Flight f, {String? cheapestKey, String? fastestKey}) {
    final key = _Flight.keyOf(f.cheapest);
    final open = _expanded == key;
    final cheapest = key == cheapestKey;
    final fastest = key == fastestKey;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SpCard(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SpAirlineBadge(f.airline),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(f.airline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Sp.h3),
                      if (f.flightNumbers.isNotEmpty)
                        Text(f.flightNumbers, style: Sp.small),
                    ],
                  ),
                ),
                if (cheapest) SpTag('results.cheapest'.tr),
                if (!cheapest && fastest)
                  SpTag('results.fastest'.tr,
                      color: Sp.amberInk, background: Sp.amberTint),
              ],
            ),
            const SizedBox(height: 12),
            _leg(f.out),
            if (f.back != null) ...[
              const SizedBox(height: 10),
              const Divider(height: 1, color: Sp.line),
              const SizedBox(height: 10),
              _leg(f.back!),
            ],
            const SizedBox(height: 10),
            Text(_detailLine(f), style: Sp.small),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text('results.from'.tr, style: Sp.small),
                      const SizedBox(width: 6),
                      Text('\$${f.price.toStringAsFixed(0)}',
                          style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: Sp.ink)),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _expanded = open ? null : key;
                    _chosenFare = open ? null : f.fares.first;
                  }),
                  style: TextButton.styleFrom(
                    backgroundColor: open ? Sp.ink : Sp.blueTint,
                    foregroundColor: open ? Colors.white : Sp.ink,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Sp.rSm)),
                  ),
                  child: Text(
                      open ? 'results.close'.tr : 'results.chooseFare'.tr,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: open ? Colors.white : Sp.ink)),
                ),
              ],
            ),
            if (open) ...[
              const SizedBox(height: 14),
              _fares(f),
            ],
          ],
        ),
      ),
    );
  }

  Widget _leg(OutBound b) {
    final seg = b.segments?.first;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _time(b.departureTime ?? '', b.departureAirport ?? '',
            seg?.departure ?? b.departure ?? '', CrossAxisAlignment.start),
        Expanded(
          child: Center(
            child: SpHop(duration: duration(int.tryParse('${b.duration}') ?? 0)),
          ),
        ),
        _time(b.arrivalTime ?? '', b.arrivalAirport ?? '',
            b.segments?.last.arrival ?? b.arrival ?? '',
            CrossAxisAlignment.end),
      ],
    );
  }

  Widget _time(String time, String city, String code, CrossAxisAlignment a) =>
      Column(
        crossAxisAlignment: a,
        children: [
          Text(time.length >= 5 ? time.substring(0, 5) : time,
              style: const TextStyle(
                  fontSize: 21, fontWeight: FontWeight.w800, color: Sp.ink)),
          const SizedBox(height: 2),
          SizedBox(
            width: 96,
            child: Text(
              [if (city.isNotEmpty) city, code].join(' ').trim(),
              textAlign:
                  a == CrossAxisAlignment.end ? TextAlign.end : TextAlign.start,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Sp.small,
            ),
          ),
        ],
      );

  String _detailLine(_Flight f) {
    final parts = <String>[];
    if (f.stops == 0) {
      parts.add('results.nonStop'.tr);
    } else {
      final stop = f.out.segments?.first.arrival ?? '';
      parts.add(stop.isEmpty
          ? '${f.stops} ${'results.stops'.tr}'
          : '${f.stops} ${'results.stopIn'.tr} $stop');
    }
    final bag = '${f.out.baggageAllowance ?? ''}'.trim();
    if (bag.isNotEmpty) parts.add('$bag ${'results.baggageOnLowest'.tr}');
    final fares = f.fares.length;
    if (fares > 1) parts.add('$fares ${'results.fareOptions'.tr}');
    return parts.join(', ');
  }

  // FR-RES-007, FR-RES-008
  Widget _fares(_Flight f) {
    final chosen = f.fares.contains(_chosenFare) ? _chosenFare! : f.fares.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final q in f.fares) ...[
              if (q != f.fares.first) const SizedBox(width: 8),
              Expanded(child: _fareChip(q, q == chosen)),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Sp.greenTint.withOpacity(0.55),
            borderRadius: BorderRadius.circular(Sp.rMd),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Sp.green,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(_fareName(chosen).characters.first.toUpperCase(),
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Colors.white)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_fareName(chosen), style: Sp.h3)),
                  Text('\$${chosen.total.toStringAsFixed(2)}',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Sp.ink)),
                ],
              ),
              const SizedBox(height: 10),
              _fareRow('results.baggage'.tr,
                  '${f.out.baggageAllowance ?? ''}'.trim().isEmpty
                      ? 'results.perAirline'.tr
                      : '${f.out.baggageAllowance}'),
              _fareRow('results.cabin'.tr, _fareName(chosen)),
              _fareRow('results.taxes'.tr,
                  chosen.tax > 0
                      ? '\$${chosen.tax.toStringAsFixed(2)}'
                      : 'results.included'.tr),
              const SizedBox(height: 6),
              // The airline's change, refund and no-show fees are not in the
              // quote; support confirms them before a change (FRD item 3).
              Text('results.rulesNote'.tr, style: Sp.small),
              const SizedBox(height: 12),
              SpButton(
                label:
                    '${'results.selectFor'.tr} \$${chosen.total.toStringAsFixed(0)}',
                style: SpButtonStyle.green,
                onPressed: () => _select(chosen),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fareChip(QuotedFlight q, bool on) => GestureDetector(
        onTap: () => setState(() => _chosenFare = q),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: on ? Sp.green : Sp.canvas,
            borderRadius: BorderRadius.circular(Sp.rMd),
          ),
          child: Column(
            children: [
              Text(_fareName(q),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: on ? Colors.white70 : Sp.muted)),
              const SizedBox(height: 2),
              Text('\$${q.total.toStringAsFixed(0)}',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: on ? Colors.white : Sp.ink)),
            ],
          ),
        ),
      );

  /// "M.CLASS" from the airline becomes "M Class".
  String _fareName(QuotedFlight q) {
    final raw = (q.flight.outBound?.segments?.first.cabinType ?? '').trim();
    if (raw.isEmpty) return 'results.standard'.tr;
    return raw
        .split(RegExp(r'[\s.]+'))
        .where((w) => w.isNotEmpty)
        .map((w) => w.length == 1
            ? w.toUpperCase()
            : w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }

  Widget _fareRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(child: Text(label, style: Sp.small)),
            Text(value,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: Sp.ink)),
          ],
        ),
      );
}
