import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../providers/cart_provider.dart';
import '../providers/custom_request_provider.dart';
import '../providers/product_provider.dart';
import '../providers/user_provider.dart';
import '../providers/wishlist_provider.dart';
import 'account/account_screen.dart';
import 'cart/cart_screen.dart';
import 'custom_request/custom_request_screen.dart';
import 'explore/explore_screen.dart';
import 'home/home_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  final int initialIndex;

  const MainNavigationScreen({super.key, this.initialIndex = 0});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  late int _currentIndex;
  bool _isBottomBarVisible = true;
  double _scrollDeltaAccumulator = 0.0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncAllFromBootstrap();
    });
  }

  Future<void> _syncAllFromBootstrap() async {
    if (!mounted) return;
    final productProvider = context.read<ProductProvider>();
    final cartProvider = context.read<CartProvider>();
    final wishlistProvider = context.read<WishlistProvider>();
    final userProvider = context.read<UserProvider>();
    final customRequestProvider = context.read<CustomRequestProvider>();

    final bundle = await productProvider.initStorefront();
    if (!mounted || bundle == null) return;

    cartProvider.hydrateFromBootstrap(
      items: bundle.cart,
      coupons: bundle.coupons,
    );
    wishlistProvider.hydrateFromBootstrap(bundle.wishlist);

    if (bundle.user != null) {
      userProvider.hydrateFromBootstrap(
        user: bundle.user,
        orders: bundle.orders,
      );
      customRequestProvider.hydrateFromBootstrap(bundle.customRequests);
    } else if (userProvider.isLoggedIn || userProvider.email.isNotEmpty) {
      await Future.wait([
        userProvider.fetchOrdersFromApi(),
        customRequestProvider.syncWithApi(userProvider.email),
      ]);
    }
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
      _isBottomBarVisible = true;
      _scrollDeltaAccumulator = 0.0;
    });

    if (index == 2) {
      final email = context.read<UserProvider>().email.trim();
      if (email.isNotEmpty || context.read<UserProvider>().isLoggedIn) {
        context.read<CustomRequestProvider>().syncWithApi(email);
      }
    } else if (index == 3) {
      context.read<CartProvider>().syncWithApi();
    } else if (index == 4) {
      context.read<UserProvider>().fetchOrdersFromApi();
    }
  }

  void _setBottomBarVisible(bool visible) {
    if (_isBottomBarVisible != visible) {
      setState(() {
        _isBottomBarVisible = visible;
      });
    }
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) {
      return false;
    }

    if (notification.metrics.pixels <= 16) {
      _scrollDeltaAccumulator = 0.0;
      _setBottomBarVisible(true);
      return false;
    }

    if (notification.metrics.outOfRange && notification.metrics.pixels > 0) {
      return false;
    }

    if (notification is ScrollUpdateNotification) {
      final delta = notification.scrollDelta ?? 0.0;
      if (delta == 0.0) return false;

      if (delta > 0) {
        if (_scrollDeltaAccumulator < 0) {
          _scrollDeltaAccumulator = 0.0;
        }
        _scrollDeltaAccumulator += delta;

        if (_scrollDeltaAccumulator > 18 && notification.metrics.pixels > 28) {
          _setBottomBarVisible(false);
        }
      } else {
        if (_scrollDeltaAccumulator > 0) {
          _scrollDeltaAccumulator = 0.0;
        }
        _scrollDeltaAccumulator += delta;

        if (_scrollDeltaAccumulator < -8) {
          _setBottomBarVisible(true);
        }
      }
    }

    return false;
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final cartCount = cartProvider.itemCount;
    final bottomInset = MediaQuery.of(context).padding.bottom;
    const navBarHeight = 62.0;

    final screens = [
      HomeScreen(onNavigateTab: _onTabTapped),
      ExploreScreen(onNavigateTab: _onTabTapped),
      const CustomRequestScreen(),
      CartScreen(onNavigateTab: _onTabTapped),
      AccountScreen(onNavigateTab: _onTabTapped),
    ];

    return Scaffold(
      body: NotificationListener<ScrollNotification>(
        onNotification: _handleScrollNotification,
        child: IndexedStack(index: _currentIndex, children: screens),
      ),
      bottomNavigationBar: ClipRect(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          height: _isBottomBarVisible ? (navBarHeight + bottomInset) : 0,
          decoration: BoxDecoration(
            color: Colors.white,
            border: const Border(
              top: BorderSide(color: AppColors.border, width: 0.8),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: Wrap(
            children: [
              SizedBox(
                height: navBarHeight + bottomInset,
                child: NavigationBarTheme(
                  data: NavigationBarThemeData(
                    labelTextStyle: WidgetStateProperty.resolveWith((states) {
                      final isSelected = states.contains(WidgetState.selected);
                      return TextStyle(
                        fontSize: 11,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      );
                    }),
                  ),
                  child: NavigationBar(
                    selectedIndex: _currentIndex,
                    onDestinationSelected: _onTabTapped,
                    backgroundColor: Colors.white,
                    elevation: 0,
                    indicatorColor: AppColors.primarySurface,
                    height: navBarHeight,
                    destinations: [
                      const NavigationDestination(
                        icon: Icon(
                          CupertinoIcons.house,
                          size: 22,
                          color: AppColors.textSecondary,
                        ),
                        selectedIcon: Icon(
                          CupertinoIcons.house_fill,
                          size: 22,
                          color: AppColors.primary,
                        ),
                        label: 'Home',
                      ),
                      const NavigationDestination(
                        icon: Icon(
                          CupertinoIcons.square_grid_2x2,
                          size: 22,
                          color: AppColors.textSecondary,
                        ),
                        selectedIcon: Icon(
                          CupertinoIcons.square_grid_2x2_fill,
                          size: 22,
                          color: AppColors.primary,
                        ),
                        label: 'Explore',
                      ),
                      const NavigationDestination(
                        icon: Icon(
                          CupertinoIcons.plus_app,
                          size: 22,
                          color: AppColors.textSecondary,
                        ),
                        selectedIcon: Icon(
                          CupertinoIcons.plus_app_fill,
                          size: 22,
                          color: AppColors.primary,
                        ),
                        label: 'Request',
                      ),
                      NavigationDestination(
                        icon: Badge(
                          isLabelVisible: cartCount > 0,
                          label: Text(
                            '$cartCount',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          backgroundColor: AppColors.logoOrange,
                          child: const Icon(
                            CupertinoIcons.bag,
                            size: 22,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        selectedIcon: Badge(
                          isLabelVisible: cartCount > 0,
                          label: Text(
                            '$cartCount',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          backgroundColor: AppColors.logoOrange,
                          child: const Icon(
                            CupertinoIcons.bag_fill,
                            size: 22,
                            color: AppColors.primary,
                          ),
                        ),
                        label: 'Cart',
                      ),
                      const NavigationDestination(
                        icon: Icon(
                          CupertinoIcons.person_crop_circle,
                          size: 23,
                          color: AppColors.textSecondary,
                        ),
                        selectedIcon: Icon(
                          CupertinoIcons.person_crop_circle_fill,
                          size: 23,
                          color: AppColors.primary,
                        ),
                        label: 'Account',
                      ),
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
}
