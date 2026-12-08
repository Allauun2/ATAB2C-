import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_app/app/configs/sp.dart';
import 'package:travel_app/app/data/providers.dart';
import 'package:travel_app/presentation/home_bottom_nav/controller/search_controller.dart';

/// FR-SRC-002. The airport picker of the approved design: one search box over
/// a flat list of airports, searchable by city, airport name and code. The
/// airport the other field already holds is left out (FR-SRC-003).
class CitySelectionModal extends StatefulWidget {
  const CitySelectionModal({
    super.key,
    required this.onCitySelected,
    this.title,
    this.exclude,
  });

  /// "CODE,City" of the airport picked.
  final Function(String) onCitySelected;
  final String? title;
  final String? exclude;

  @override
  State<CitySelectionModal> createState() => _CitySelectionModalState();
}

class _Row {
  const _Row(this.code, this.city, this.detail, {this.recent = false});
  final String code, city, detail;
  final bool recent;
}

class _CitySelectionModalState extends State<CitySelectionModal> {
  final SearchController1 searchController = Get.put(SearchController1());
  final TextEditingController cityController = TextEditingController();

  String _query = '';

  @override
  void initState() {
    super.initState();
    searchController.mySearch1.value = '';
    searchController.searchModel.value.airports?.clear();
  }

  @override
  void dispose() {
    cityController.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    final v = value.trim();
    setState(() => _query = v);
    if (v.isEmpty) {
      searchController.mySearch1.value = '';
      searchController.searchModel.value.airports?.clear();
      searchController.searchModel.refresh();
    } else {
      searchController.fetchSearch1(v);
    }
  }

  void _select(String code, String city) {
    widget.onCitySelected('$code,$city');
    Navigator.pop(context);
  }

  Future<void> _clearRecent() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('recentCities');
    setState(() => (GetProviders.cityData[0]['value'] as List).clear());
  }

  /// The airports shown: live matches from the API first while searching,
  /// then what the app knows locally. Each code appears once.
  List<_Row> _rows(List airports) {
    final rows = <_Row>[];
    final seen = <String>{};
    void add(_Row r) {
      final code = r.code.toUpperCase();
      if (code.isEmpty || code == widget.exclude?.toUpperCase()) return;
      if (!seen.add(code)) return;
      rows.add(r);
    }

    if (_query.isNotEmpty) {
      for (final a in airports) {
        add(_Row(a.code, a.city, [a.name, a.country].where((s) => '$s'.isNotEmpty).join(', ')));
      }
    }
    for (var g = 0; g < GetProviders.cityData.length; g++) {
      final group = GetProviders.cityData[g];
      for (final c in group['value'] as List) {
        final city = '${c['name']}';
        final code = '${c['code']}';
        if (_query.isNotEmpty &&
            !city.toLowerCase().contains(_query.toLowerCase()) &&
            !code.toLowerCase().contains(_query.toLowerCase())) {
          continue;
        }
        add(_Row(code, city, '${group['name']}', recent: g == 0));
      }
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final recentCount = (GetProviders.cityData[0]['value'] as List).length;
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.88,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Row(
              children: [
                Expanded(
                    child: Text(widget.title ?? 'city.whereTo'.tr, style: Sp.h1)),
                if (_query.isEmpty && recentCount > 0)
                  TextButton(
                    onPressed: _clearRecent,
                    child: Text('city.clearRecent'.tr,
                        style: const TextStyle(fontSize: 12.5, color: Sp.blue)),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: TextField(
              controller: cityController,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _onChanged,
              decoration: InputDecoration(
                hintText: 'city.searchHint'.tr,
                hintStyle: const TextStyle(color: Sp.muted, fontSize: 15),
                prefixIcon: const Icon(Icons.search_rounded, color: Sp.muted),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          cityController.clear();
                          _onChanged('');
                        },
                      ),
                filled: true,
                fillColor: Sp.surface,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Sp.rMd),
                  borderSide: const BorderSide(color: Sp.line, width: 1.4),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Sp.rMd),
                  borderSide: const BorderSide(color: Sp.line, width: 1.4),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Sp.rMd),
                  borderSide: const BorderSide(color: Sp.ink, width: 1.6),
                ),
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
              final airports = searchController.searchModel.value.airports ?? [];
              final rows = _rows(airports);
              final loading = searchController.isLoading.value;
              if (rows.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      loading ? 'common.loading'.tr : 'city.noMatch'.tr,
                      textAlign: TextAlign.center,
                      style: Sp.body,
                    ),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.only(bottom: 24),
                itemCount: rows.length,
                separatorBuilder: (_, __) => const Padding(
                  padding: EdgeInsets.only(left: 76),
                  child: Divider(height: 1, color: Sp.line),
                ),
                itemBuilder: (_, i) => _tile(rows[i]),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _tile(_Row row) => InkWell(
        onTap: () => _select(row.code, row.city),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Sp.blueTint,
                  borderRadius: BorderRadius.circular(Sp.rSm),
                ),
                child: Text(row.code,
                    style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Sp.blue)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(row.city,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Sp.h3),
                    if (row.detail.isNotEmpty)
                      Text(row.detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Sp.small),
                  ],
                ),
              ),
              if (row.recent)
                const Icon(Icons.history_rounded, size: 17, color: Sp.muted),
            ],
          ),
        ),
      );
}
