import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/content_labels.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/language_picker.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../../../data/car_repository.dart';
import '../services/favorites_service.dart';
import '../widgets/car_card.dart';
import 'favorites_screen.dart';

class CarsScreen extends StatefulWidget {
  const CarsScreen({super.key});

  @override
  State<CarsScreen> createState() => _CarsScreenState();
}

class _CarsScreenState extends State<CarsScreen> {
  String selectedBrand = 'All';
  String searchQuery = '';
  Set<String> _favoriteIds = {};
  StreamSubscription<Set<String>>? _favoritesSub;

  // One live stream for both the brand chips and the list. Created once so
  // typing in the search box doesn't re-subscribe and flash a spinner.
  final Stream<QuerySnapshot<Map<String, dynamic>>> _carsStream = CarRepository
      .instance
      .watchAll();

  @override
  void initState() {
    super.initState();
    _favoritesSub = FavoritesService.watchFavoriteIds().listen((ids) {
      if (mounted) setState(() => _favoriteIds = ids);
    });
  }

  @override
  void dispose() {
    unawaited(_favoritesSub?.cancel());
    super.dispose();
  }

  Future<void> _toggleFavorite(String id, Map<String, dynamic> car) async {
    try {
      await FavoritesService.toggle(id, car);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showError(e);
    }
  }

  static double _price(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('availableCars')),
        actions: [
          const LanguageToggleButton(dark: true, showText: false),
          IconButton(
            tooltip: context.t('favorites'),
            icon: const Icon(Icons.favorite),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FavoritesScreen()),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: liveDataRefresh,
        color: AppTheme.accent,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                decoration: InputDecoration(
                  hintText: context.t('searchHint'),
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (value) => setState(() => searchQuery = value),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _carsStream,
                  builder: (context, snapshot) => Column(
                    children: [
                      _buildBrandChips(snapshot.data?.docs),
                      const SizedBox(height: 16),
                      Expanded(child: _buildCarList(snapshot)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBrandChips(
    List<QueryDocumentSnapshot<Map<String, dynamic>>>? docs,
  ) {
    if (docs == null) return const SizedBox.shrink();

    final brands = <String>{'All'};
    for (final doc in docs) {
      final brand = doc.data()['brand']?.toString();
      if (brand != null && brand.isNotEmpty) brands.add(brand);
    }

    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: brands.map((brand) {
          final selected = selectedBrand == brand;
          final displayLabel = brand == 'All' ? context.t('all') : brand;
          return Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: FilterChip(
              label: Text(displayLabel),
              selected: selected,
              onSelected: (_) {
                unawaited(Haptics.selection());
                setState(() => selectedBrand = brand);
              },
              selectedColor: AppTheme.accent.withValues(alpha: 0.3),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCarList(
    AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot,
  ) {
    if (snapshot.hasError) {
      return ErrorView(error: snapshot.error);
    }
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const SkeletonList(itemHeight: 260, padding: EdgeInsets.zero);
    }

    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
      return EmptyState(
        icon: Icons.directions_car_outlined,
        message: context.t('noCars'),
      );
    }

    final cars = snapshot.data!.docs.map((doc) {
      final data = doc.data();
      final price = _price(data['price_per_day']);
      return {
        'id': doc.id,
        'name': carNameOf(data),
        'searchName': '${data['name'] ?? ''} ${data['name_ar'] ?? ''}',
        'brand': (data['brand'] ?? '').toString(),
        'fuel_type': (data['fuel_type'] ?? '').toString(),
        'seats': data['seats'],
        'pricePerDay': price,
        'price': tr('egpPerDay', args: {'amount': price.toStringAsFixed(0)}),
        'imageUrl': data['image_url'],
        'available': data['available'] != false,
        'avgRating': data['avgRating'],
        'reviewCount': data['reviewCount'],
      };
    }).toList();

    final filtered = cars.where((car) {
      if (car['available'] != true) return false;
      final name = car['searchName'].toString().toLowerCase();
      final brand = car['brand'].toString().toLowerCase();
      final matchesBrand =
          selectedBrand == 'All' || car['brand'] == selectedBrand;
      final q = searchQuery.toLowerCase();
      final matchesSearch = q.isEmpty || name.contains(q) || brand.contains(q);
      return matchesBrand && matchesSearch;
    }).toList();

    if (filtered.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 300,
            child: Center(child: Text(context.t('noCarsMatch'))),
          ),
        ],
      );
    }

    return ListCascade(
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          final car = filtered[index];
          final id = car['id'] as String;
          final isFav = _favoriteIds.contains(id);
          // Keyed by car id: a stream update keeps each card's state, so
          // cards already shown don't replay; a newly arriving car does.
          return FadeSlideIn(
            key: ValueKey(id),
            index: index,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: RentableCarCard(
                car: car,
                isFavorite: isFav,
                onToggleFavorite: () => _toggleFavorite(id, car),
              ),
            ),
          );
        },
      ),
    );
  }
}
