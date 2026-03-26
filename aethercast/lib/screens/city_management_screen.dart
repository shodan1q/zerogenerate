import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:aether_cast/models/weather_models.dart';
import 'package:aether_cast/providers/weather_provider.dart';
import 'package:aether_cast/widgets/glass_container.dart';
import 'package:aether_cast/theme/app_theme.dart';
import 'dart:math';

class CityManagementScreen extends StatefulWidget {
  final WeatherProvider weatherProvider;

  const CityManagementScreen({
    Key? key,
    required this.weatherProvider,
  }) : super(key: key);

  @override
  State<CityManagementScreen> createState() => _CityManagementScreenState();
}

class _CityManagementScreenState extends State<CityManagementScreen>
    with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();

  WeatherProvider get _provider => widget.weatherProvider;

  late AnimationController _entranceController;
  late Animation<double> _headerOpacity;
  late Animation<double> _headerSlide;
  late Animation<double> _emptyStateOpacity;

  late AnimationController _ambientController;
  late Animation<double> _ambientAnimation;

  late AnimationController _fabController;
  late Animation<double> _fabScale;
  late Animation<double> _fabRotation;

  final Map<int, AnimationController> _itemControllers =
      <int, AnimationController>{};
  final Map<int, Animation<double>> _itemSlideAnimations =
      <int, Animation<double>>{};
  final Map<int, Animation<double>> _itemOpacityAnimations =
      <int, Animation<double>>{};

  bool _fabPressed = false;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _headerOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
      ),
    );

    _headerSlide = Tween<double>(begin: -30.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.4, curve: Curves.easeOutCubic),
      ),
    );

    _emptyStateOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.3, 0.7, curve: Curves.easeOut),
      ),
    );

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 8000),
    );
    _ambientAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _ambientController, curve: Curves.easeInOut),
    );
    _ambientController.repeat(reverse: true);

    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fabScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _fabController,
        curve: Curves.easeOutBack,
      ),
    );
    _fabRotation = Tween<double>(begin: -0.25, end: 0.0).animate(
      CurvedAnimation(
        parent: _fabController,
        curve: Curves.easeOutCubic,
      ),
    );

    _entranceController.forward();

    Future<void>.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _fabController.forward();
      }
    });

    _provider.addListener(_onProviderChanged);
    _initItemAnimations();
  }

  void _onProviderChanged() {
    if (mounted) {
      setState(() {});
      _refreshItemAnimations();
    }
  }

  void _initItemAnimations() {
    final int count = _provider.savedCities.length;
    for (int i = 0; i < count; i++) {
      _createItemAnimation(i);
    }
  }

  void _createItemAnimation(int index) {
    if (_itemControllers.containsKey(index)) return;

    final AnimationController controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _itemControllers[index] = controller;

    _itemSlideAnimations[index] = Tween<double>(begin: 50.0, end: 0.0).animate(
      CurvedAnimation(
        parent: controller,
        curve: Curves.easeOutCubic,
      ),
    );

    _itemOpacityAnimations[index] =
        Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: controller,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    final int delayMs = 150 + index * 80;
    Future<void>.delayed(Duration(milliseconds: delayMs), () {
      if (mounted && _itemControllers.containsKey(index)) {
        controller.forward();
      }
    });
  }

  void _refreshItemAnimations() {
    final int count = _provider.savedCities.length;
    for (int i = 0; i < count; i++) {
      if (!_itemControllers.containsKey(i)) {
        _createItemAnimation(i);
      }
    }

    final List<int> toRemove = <int>[];
    for (final int key in _itemControllers.keys) {
      if (key >= count) {
        toRemove.add(key);
      }
    }
    for (final int key in toRemove) {
      _itemControllers[key]?.dispose();
      _itemControllers.remove(key);
      _itemSlideAnimations.remove(key);
      _itemOpacityAnimations.remove(key);
    }
  }

  @override
  void dispose() {
    _provider.removeListener(_onProviderChanged);
    _searchController.dispose();
    _entranceController.dispose();
    _ambientController.dispose();
    _fabController.dispose();
    for (final AnimationController controller in _itemControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _showSearchSheet() {
    HapticFeedback.lightImpact();
    _searchController.clear();
    _provider.searchCities('');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return _SearchSheet(
          searchController: _searchController,
          provider: _provider,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[
          _entranceController,
          _ambientController,
        ]),
        builder: (BuildContext context, Widget? child) {
          return Stack(
            children: <Widget>[
              Positioned.fill(
                child: CustomPaint(
                  painter: _CityBackgroundPainter(
                    ambientValue: _ambientAnimation.value,
                  ),
                ),
              ),
              SafeArea(
                child: Column(
                  children: <Widget>[
                    _buildHeader(context),
                    Expanded(
                      child: _buildCityList(context),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: AnimatedBuilder(
        animation: _fabController,
        builder: (BuildContext context, Widget? child) {
          return Transform.scale(
            scale: _fabScale.value,
            child: Transform.rotate(
              angle: _fabRotation.value * pi * 2,
              child: child,
            ),
          );
        },
        child: GestureDetector(
          onTapDown: (_) {
            setState(() {
              _fabPressed = true;
            });
          },
          onTapUp: (_) {
            setState(() {
              _fabPressed = false;
            });
            _showSearchSheet();
          },
          onTapCancel: () {
            setState(() {
              _fabPressed = false;
            });
          },
          child: AnimatedScale(
            scale: _fabPressed ? 0.88 : 1.0,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeInOut,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    Color(0xFF4FC3F7),
                    Color(0xFF0288D1),
                  ],
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: AppColors.accent.withOpacity(0.3),
                    blurRadius: 16,
                    spreadRadius: 2,
                    offset: const Offset(0, 4),
                  ),
                  BoxShadow(
                    color: AppColors.accent.withOpacity(0.1),
                    blurRadius: 32,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: const Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final int cityCount = _provider.savedCities.length;

    return Transform.translate(
      offset: Offset(0, _headerSlide.value),
      child: Opacity(
        opacity: _headerOpacity.value,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: GlassContainer(
            borderRadius: 22,
            fillColor: Colors.white.withOpacity(0.05),
            borderColor: Colors.white.withOpacity(0.1),
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: <Widget>[
                GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.of(context).pop();
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.06),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.1),
                        width: 1.0,
                      ),
                    ),
                    child: const Icon(
                      Icons.arrow_back_ios_new,
                      color: Colors.white70,
                      size: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Cities',
                        style:
                            Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$cityCount ${cityCount == 1 ? 'city' : 'cities'} saved',
                        style:
                            Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Colors.white38,
                                  fontSize: 12,
                                ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCityList(BuildContext context) {
    return ListenableBuilder(
      listenable: _provider,
      builder: (BuildContext context, Widget? child) {
        final List<CityLocation> cities = _provider.savedCities;

        if (cities.isEmpty) {
          return _buildEmptyState(context);
        }

        return ReorderableListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          proxyDecorator:
              (Widget child, int index, Animation<double> animation) {
            return AnimatedBuilder(
              animation: animation,
              builder: (BuildContext context, Widget? child) {
                final double elevation =
                    Tween<double>(begin: 0.0, end: 8.0)
                        .animate(animation)
                        .value;
                final double scale =
                    Tween<double>(begin: 1.0, end: 1.03)
                        .animate(
                          CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeInOut,
                          ),
                        )
                        .value;
                return Transform.scale(
                  scale: scale,
                  child: Material(
                    color: Colors.transparent,
                    elevation: elevation,
                    shadowColor: AppColors.accent.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(18),
                    child: child,
                  ),
                );
              },
              child: child,
            );
          },
          itemCount: cities.length,
          onReorder: (int oldIndex, int newIndex) {
            HapticFeedback.lightImpact();
            _provider.reorderCities(oldIndex, newIndex);
          },
          itemBuilder: (BuildContext context, int index) {
            final CityLocation city = cities[index];
            final bool isSelected =
                city.id == _provider.selectedCity?.id;

            Widget card = _buildCityCard(
              context,
              city: city,
              index: index,
              isSelected: isSelected,
            );

            final AnimationController? itemCtrl =
                _itemControllers[index];
            final Animation<double>? itemSlide =
                _itemSlideAnimations[index];
            final Animation<double>? itemOpacity =
                _itemOpacityAnimations[index];

            if (itemCtrl != null &&
                itemSlide != null &&
                itemOpacity != null) {
              card = AnimatedBuilder(
                animation: itemCtrl,
                builder: (BuildContext context, Widget? child) {
                  return Transform.translate(
                    offset: Offset(0, itemSlide.value),
                    child: Opacity(
                      opacity: itemOpacity.value,
                      child: child,
                    ),
                  );
                },
                child: card,
              );
            }

            return card;
          },
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Opacity(
      opacity: _emptyStateOpacity.value,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accent.withOpacity(0.06),
                  border: Border.all(
                    color: AppColors.accent.withOpacity(0.1),
                    width: 1.0,
                  ),
                ),
                child: Icon(
                  Icons.location_city_rounded,
                  size: 36,
                  color: AppColors.accent.withOpacity(0.3),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'No cities added',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white54,
                      fontSize: 17,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tap the + button to search and add cities to track weather conditions.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white24,
                      fontSize: 13,
                      height: 1.5,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCityCard(
    BuildContext context, {
    required CityLocation city,
    required int index,
    required bool isSelected,
  }) {
    return Dismissible(
      key: ValueKey<String>(city.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            colors: <Color>[
              Colors.red.withOpacity(0.0),
              Colors.red.withOpacity(0.15),
              Colors.red.withOpacity(0.25),
            ],
            stops: const <double>[0.0, 0.5, 1.0],
          ),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.red.withOpacity(0.2),
                border: Border.all(
                  color: Colors.red.withOpacity(0.3),
                  width: 1.0,
                ),
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: Colors.white70,
                size: 20,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Remove',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: 9,
                    color: Colors.white38,
                    letterSpacing: 0.3,
                  ),
            ),
          ],
        ),
      ),
      confirmDismiss: (DismissDirection direction) async {
        HapticFeedback.mediumImpact();
        return true;
      },
      onDismissed: (DismissDirection direction) {
        _provider.removeCity(city);
        _itemControllers[index]?.dispose();
        _itemControllers.remove(index);
        _itemSlideAnimations.remove(index);
        _itemOpacityAnimations.remove(index);
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            _provider.selectCity(city);
            Navigator.of(context).pop();
          },
          child: GlassContainer(
            borderRadius: 18,
            fillColor: isSelected
                ? Colors.white.withOpacity(0.07)
                : Colors.white.withOpacity(0.04),
            borderColor: isSelected
                ? AppColors.accent.withOpacity(0.35)
                : Colors.white.withOpacity(0.08),
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Hero(
              tag: 'city_${city.id}',
              child: Material(
                color: Colors.transparent,
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? AppColors.accent.withOpacity(0.12)
                            : Colors.white.withOpacity(0.05),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.accent.withOpacity(0.25)
                              : Colors.white.withOpacity(0.08),
                          width: 1.0,
                        ),
                      ),
                      child: Icon(
                        Icons.location_on_outlined,
                        color: isSelected
                            ? AppColors.accent
                            : Colors.white.withOpacity(0.4),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  city.name,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyLarge
                                      ?.copyWith(
                                        fontSize: 15,
                                        fontWeight: isSelected
                                            ? FontWeight.w500
                                            : FontWeight.w400,
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.white
                                                .withOpacity(0.85),
                                      ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isSelected) ...<Widget>[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    borderRadius:
                                        BorderRadius.circular(8),
                                    color: AppColors.accent
                                        .withOpacity(0.15),
                                    border: Border.all(
                                      color: AppColors.accent
                                          .withOpacity(0.3),
                                      width: 0.5,
                                    ),
                                  ),
                                  child: Text(
                                    'ACTIVE',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          fontSize: 8,
                                          letterSpacing: 1.0,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.accent,
                                        ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: <Widget>[
                              Text(
                                city.country,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      fontSize: 12,
                                      color: Colors.white30,
                                    ),
                              ),
                              if (city.timezone.isNotEmpty) ...<Widget>[
                                Text(
                                  '  \u2022  ',
                                  style: TextStyle(
                                    color:
                                        Colors.white.withOpacity(0.12),
                                    fontSize: 10,
                                  ),
                                ),
                                Text(
                                  city.timezone,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        fontSize: 11,
                                        color: Colors.white.withOpacity(0.2),
                                      ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.drag_handle_rounded,
                      color: Colors.white.withOpacity(0.15),
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchSheet extends StatefulWidget {
  final TextEditingController searchController;
  final WeatherProvider provider;

  const _SearchSheet({
    Key? key,
    required this.searchController,
    required this.provider,
  }) : super(key: key);

  @override
  State<_SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends State<_SearchSheet>
    with TickerProviderStateMixin {
  late AnimationController _sheetEntranceController;
  late Animation<double> _searchBarOpacity;
  late Animation<double> _searchBarSlide;

  bool _isSearching = false;
  String _lastQuery = '';

  final Map<int, AnimationController> _resultControllers =
      <int, AnimationController>{};
  final Map<int, Animation<double>> _resultSlideAnimations =
      <int, Animation<double>>{};
  final Map<int, Animation<double>> _resultOpacityAnimations =
      <int, Animation<double>>{};

  @override
  void initState() {
    super.initState();

    _sheetEntranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _searchBarOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _sheetEntranceController,
        curve: const Interval(0.1, 0.5, curve: Curves.easeOut),
      ),
    );

    _searchBarSlide = Tween<double>(begin: 20.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _sheetEntranceController,
        curve: const Interval(0.1, 0.6, curve: Curves.easeOutCubic),
      ),
    );

    _sheetEntranceController.forward();
    widget.provider.addListener(_onResultsChanged);
  }

  void _onResultsChanged() {
    if (mounted) {
      _animateResults();
      setState(() {});
    }
  }

  void _animateResults() {
    for (final AnimationController c in _resultControllers.values) {
      c.dispose();
    }
    _resultControllers.clear();
    _resultSlideAnimations.clear();
    _resultOpacityAnimations.clear();

    final int count = widget.provider.searchResults.length;
    for (int i = 0; i < count; i++) {
      final AnimationController controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 400),
      );
      _resultControllers[i] = controller;

      _resultSlideAnimations[i] =
          Tween<double>(begin: 30.0, end: 0.0).animate(
        CurvedAnimation(
          parent: controller,
          curve: Curves.easeOutCubic,
        ),
      );

      _resultOpacityAnimations[i] =
          Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: controller,
          curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
        ),
      );

      final int delayMs = i * 50;
      Future<void>.delayed(Duration(milliseconds: delayMs), () {
        if (mounted && _resultControllers.containsKey(i)) {
          controller.forward();
        }
      });
    }
  }

  @override
  void dispose() {
    widget.provider.removeListener(_onResultsChanged);
    _sheetEntranceController.dispose();
    for (final AnimationController c in _resultControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _lastQuery = value;
    if (value.length >= 2) {
      setState(() {
        _isSearching = true;
      });
      widget.provider.searchCities(value).then((_) {
        if (mounted) {
          setState(() {
            _isSearching = false;
          });
        }
      });
    } else {
      widget.provider.searchCities('');
      setState(() {
        _isSearching = false;
      });
    }
  }

  void _onCitySelected(CityLocation city) {
    HapticFeedback.mediumImpact();
    widget.provider.addCity(city);
    widget.searchController.clear();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return AnimatedBuilder(
      animation: _sheetEntranceController,
      builder: (BuildContext context, Widget? child) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.75,
          padding: EdgeInsets.only(bottom: bottomInset),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(
                color: AppColors.accent.withOpacity(0.15),
                width: 1.0,
              ),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.accent.withOpacity(0.05),
                blurRadius: 30,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          child: Column(
            children: <Widget>[
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.search_rounded,
                      size: 14,
                      color: AppColors.accent.withOpacity(0.6),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Add City',
                      style:
                          Theme.of(context).textTheme.labelLarge?.copyWith(
                                fontSize: 12,
                                color: Colors.white.withOpacity(0.5),
                                letterSpacing: 0.8,
                                fontWeight: FontWeight.w600,
                              ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Transform.translate(
                offset: Offset(0, _searchBarSlide.value),
                child: Opacity(
                  opacity: _searchBarOpacity.value,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: GlassContainer(
                      borderRadius: 16,
                      fillColor: Colors.white.withOpacity(0.06),
                      borderColor: Colors.white.withOpacity(0.1),
                      child: TextField(
                        controller: widget.searchController,
                        autofocus: true,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search city name...',
                          hintStyle: TextStyle(
                            color: Colors.white.withOpacity(0.25),
                            fontSize: 15,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: Colors.white.withOpacity(0.3),
                            size: 20,
                          ),
                          suffixIcon: _lastQuery.isNotEmpty
                              ? GestureDetector(
                                  onTap: () {
                                    widget.searchController.clear();
                                    _onSearchChanged('');
                                  },
                                  child: Icon(
                                    Icons.close_rounded,
                                    color:
                                        Colors.white.withOpacity(0.3),
                                    size: 18,
                                  ),
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding:
                              const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 14),
                        ),
                        onChanged: _onSearchChanged,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _buildSearchResults(context),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSearchResults(BuildContext context) {
    final List<CityLocation> results = widget.provider.searchResults;

    if (_isSearching) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                strokeWidth: 2.0,
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColors.accent.withOpacity(0.5),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Searching...',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white30,
                    fontSize: 12,
                  ),
            ),
          ],
        ),
      );
    }

    if (_lastQuery.length >= 2 && results.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.search_off_rounded,
              size: 40,
              color: Colors.white.withOpacity(0.15),
            ),
            const SizedBox(height: 12),
            Text(
              'No cities found',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white30,
                    fontSize: 14,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Try a different search term',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withOpacity(0.2),
                    fontSize: 12,
                  ),
            ),
          ],
        ),
      );
    }

    if (_lastQuery.length < 2 && results.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.travel_explore_rounded,
              size: 40,
              color: Colors.white.withOpacity(0.1),
            ),
            const SizedBox(height: 12),
            Text(
              'Type at least 2 characters',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white24,
                    fontSize: 13,
                  ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: results.length,
      itemBuilder: (BuildContext context, int index) {
        final CityLocation city = results[index];
        final bool alreadyAdded = widget.provider.savedCities
            .any((CityLocation c) => c.id == city.id);

        final AnimationController? ctrl = _resultControllers[index];
        final Animation<double>? slideAnim =
            _resultSlideAnimations[index];
        final Animation<double>? opacityAnim =
            _resultOpacityAnimations[index];

        Widget item = _buildSearchResultItem(
          context,
          city: city,
          alreadyAdded: alreadyAdded,
        );

        if (ctrl != null &&
            slideAnim != null &&
            opacityAnim != null) {
          item = AnimatedBuilder(
            animation: ctrl,
            builder: (BuildContext context, Widget? child) {
              return Transform.translate(
                offset: Offset(0, slideAnim.value),
                child: Opacity(
                  opacity: opacityAnim.value,
                  child: child,
                ),
              );
            },
            child: item,
          );
        }

        return item;
      },
    );
  }

  Widget _buildSearchResultItem(
    BuildContext context, {
    required CityLocation city,
    required bool alreadyAdded,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: alreadyAdded ? null : () => _onCitySelected(city),
        child: GlassContainer(
          borderRadius: 14,
          fillColor: alreadyAdded
              ? Colors.white.withOpacity(0.02)
              : Colors.white.withOpacity(0.05),
          borderColor: alreadyAdded
              ? Colors.white.withOpacity(0.05)
              : Colors.white.withOpacity(0.08),
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: alreadyAdded
                      ? Colors.white.withOpacity(0.03)
                      : AppColors.accent.withOpacity(0.08),
                  border: Border.all(
                    color: alreadyAdded
                        ? Colors.white.withOpacity(0.05)
                        : AppColors.accent.withOpacity(0.15),
                    width: 1.0,
                  ),
                ),
                child: Icon(
                  alreadyAdded
                      ? Icons.check_rounded
                      : Icons.location_on_outlined,
                  color: alreadyAdded
                      ? Colors.white.withOpacity(0.2)
                      : AppColors.accent.withOpacity(0.6),
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      city.name,
                      style:
                          Theme.of(context).textTheme.bodyLarge?.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: alreadyAdded
                                    ? Colors.white30
                                    : Colors.white
                                        .withOpacity(0.85),
                              ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: <Widget>[
                        Text(
                          city.country,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                fontSize: 11,
                                color: alreadyAdded
                                    ? Colors.white.withOpacity(0.15)
                                    : Colors.white30,
                              ),
                        ),
                        if (city.timezone.isNotEmpty) ...<Widget>[
                          Text(
                            '  \u2022  ',
                            style: TextStyle(
                              color:
                                  Colors.white.withOpacity(0.08),
                              fontSize: 9,
                            ),
                          ),
                          Text(
                            city.timezone,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  fontSize: 10,
                                  color: alreadyAdded
                                      ? Colors.white10
                                      : Colors.white.withOpacity(0.2),
                                ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (alreadyAdded)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.white.withOpacity(0.04),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.06),
                      width: 0.5,
                    ),
                  ),
                  child: Text(
                    'Added',
                    style: Theme.of(context)
                        .textTheme
                        .labelMedium
                        ?.copyWith(
                          fontSize: 9,
                          color: Colors.white.withOpacity(0.2),
                          letterSpacing: 0.3,
                        ),
                  ),
                )
              else
                Icon(
                  Icons.add_circle_outline_rounded,
                  color: AppColors.accent.withOpacity(0.4),
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CityBackgroundPainter extends CustomPainter {
  final double ambientValue;

  _CityBackgroundPainter({required this.ambientValue});

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final Paint bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const <Color>[
          Color(0xFF0A1628),
          Color(0xFF0D1B33),
          Color(0xFF101E3A),
          Color(0xFF0A1628),
        ],
        stops: const <double>[0.0, 0.3, 0.7, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    final double glow1X =
        size.width * (0.25 + sin(ambientValue * pi) * 0.25);
    final double glow1Y =
        size.height * (0.2 + cos(ambientValue * pi * 0.6) * 0.1);
    final Paint glow1 = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          AppColors.accent
              .withOpacity(0.012 + sin(ambientValue * pi) * 0.006),
          AppColors.accent.withOpacity(0.0),
        ],
        stops: const <double>[0.0, 1.0],
      ).createShader(Rect.fromCenter(
        center: Offset(glow1X, glow1Y),
        width: size.width * 0.8,
        height: size.width * 0.8,
      ));
    canvas.drawCircle(Offset(glow1X, glow1Y), size.width * 0.4, glow1);

    final double glow2X =
        size.width * (0.75 - cos(ambientValue * pi * 0.5) * 0.2);
    final double glow2Y =
        size.height * (0.65 + sin(ambientValue * pi * 0.8) * 0.12);
    final Paint glow2 = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          AppColors.secondary
              .withOpacity(0.018 + cos(ambientValue * pi) * 0.008),
          AppColors.secondary.withOpacity(0.0),
        ],
        stops: const <double>[0.0, 1.0],
      ).createShader(Rect.fromCenter(
        center: Offset(glow2X, glow2Y),
        width: size.width * 0.7,
        height: size.width * 0.7,
      ));
    canvas.drawCircle(Offset(glow2X, glow2Y), size.width * 0.35, glow2);
  }

  @override
  bool shouldRepaint(covariant _CityBackgroundPainter oldDelegate) {
    return oldDelegate.ambientValue != ambientValue;
  }
}