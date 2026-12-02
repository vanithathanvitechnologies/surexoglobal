import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/cart_provider.dart';
import '../../providers/custom_request_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/wishlist_provider.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/category_selector_widgets.dart';
import '../../widgets/product_card.dart';
import '../wishlist/wishlist_screen.dart';

class HomeScreen extends StatefulWidget {
  final Function(int)? onNavigateTab;

  const HomeScreen({super.key, this.onNavigateTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refreshStorefront() async {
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
    }
  }

  void _showDeliveryLocationSheet(
    BuildContext context,
    UserProvider userProvider,
  ) {
    final cityCtrl = TextEditingController(text: userProvider.city);
    final stateCtrl = TextEditingController(text: userProvider.state);
    final addressCtrl = TextEditingController(
      text: userProvider.hasCustomDeliveryAddress
          ? userProvider.deliveryAddress
          : '',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Update Delivery Location',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: cityCtrl,
                      decoration: InputDecoration(
                        labelText: 'City',
                        prefixIcon: const Icon(
                          Icons.location_city_rounded,
                          color: AppColors.primary,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: stateCtrl,
                      decoration: InputDecoration(
                        labelText: 'State',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: addressCtrl,
                decoration: InputDecoration(
                  labelText: 'Full Address & Pincode',
                  hintText: 'Door No, Street, Area, Pincode',
                  prefixIcon: const Icon(
                    Icons.pin_drop_outlined,
                    color: AppColors.primary,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () async {
                    await userProvider.updateProfileApi(
                      city: cityCtrl.text.trim().isNotEmpty
                          ? cityCtrl.text.trim()
                          : userProvider.city,
                      state: stateCtrl.text.trim().isNotEmpty
                          ? stateCtrl.text.trim()
                          : userProvider.state,
                      address: addressCtrl.text.trim().isNotEmpty
                          ? addressCtrl.text.trim()
                          : null,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Save Location',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatLocationDisplay(UserProvider userProvider) {
    final pinMatch = RegExp(
      r'\b\d{6}\b',
    ).firstMatch(userProvider.deliveryAddress);
    final city = userProvider.city.trim().isNotEmpty
        ? userProvider.city.trim()
        : 'Chennai';
    if (pinMatch != null) {
      return '$city - ${pinMatch.group(0)}';
    }
    final state = userProvider.state.trim();
    return state.isNotEmpty ? '$city, $state' : city;
  }

  @override
  Widget build(BuildContext context) {
    final productProvider = context.watch<ProductProvider>();
    final wishlistProvider = context.watch<WishlistProvider>();
    final cartProvider = context.watch<CartProvider>();
    final userProvider = context.watch<UserProvider>();

    final categories = productProvider.homeCategories;
    final selectedCatId = productProvider.selectedHomeCategoryId;
    final subcategories = productProvider.activeHomeSubcategories;
    final selectedSubId = productProvider.selectedHomeSubcategoryId;
    final products = productProvider.homeFilteredProducts;
    final hasCategorySelected = selectedCatId != null;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _refreshStorefront,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              // 1. Top App Bar: Logo + Delivering To Location + Wishlist & Cart
              SliverToBoxAdapter(
                child: Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(14, 10, 10, 8),
                  child: Row(
                    children: [
                      const AppLogo(height: 32, isHorizontal: true),
                      Container(
                        height: 24,
                        width: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        color: AppColors.border,
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: () =>
                              _showDeliveryLocationSheet(context, userProvider),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.location_on_rounded,
                                      size: 12,
                                      color: AppColors.primary,
                                    ),
                                    SizedBox(width: 3),
                                    Text(
                                      'Delivering to',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 1),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        _formatLocationDisplay(userProvider),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 16,
                                      color: AppColors.primary,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const WishlistScreen(),
                            ),
                          );
                        },
                        icon: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Icon(
                              Icons.favorite_border_rounded,
                              color: AppColors.textPrimary,
                              size: 24,
                            ),
                            if (wishlistProvider.count > 0)
                              Positioned(
                                right: -5,
                                top: -5,
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minWidth: 18,
                                    minHeight: 18,
                                  ),
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: AppColors.logoOrange,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${wishlistProvider.count}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => widget.onNavigateTab?.call(3),
                        icon: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Icon(
                              Icons.shopping_cart_outlined,
                              color: AppColors.textPrimary,
                              size: 24,
                            ),
                            if (cartProvider.itemCount > 0)
                              Positioned(
                                right: -5,
                                top: -5,
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minWidth: 18,
                                    minHeight: 18,
                                  ),
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: AppColors.logoOrange,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${cartProvider.itemCount}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 2. Search Bar Row
              SliverToBoxAdapter(
                child: Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: const Color(0xFFD1D5DB),
                        width: 1.1,
                      ),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 14),
                        const Icon(
                          Icons.search_rounded,
                          color: AppColors.textMuted,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            autofillHints: const <String>[],
                            enableSuggestions: false,
                            autocorrect: false,
                            onChanged: (val) {
                              productProvider.setHomeSearchQuery(val);
                              setState(() {});
                            },
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppColors.textPrimary,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Search by Keyword or Product ID',
                              hintStyle: TextStyle(
                                fontSize: 13.5,
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w400,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                              filled: false,
                            ),
                          ),
                        ),
                        if (_searchController.text.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              _searchController.clear();
                              productProvider.setHomeSearchQuery('');
                              setState(() {});
                            },
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6),
                              child: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        InkWell(
                          onTap: () {
                            widget.onNavigateTab?.call(1);
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            child: Icon(
                              Icons.mic_none_rounded,
                              color: AppColors.textMuted,
                              size: 21,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () {
                            widget.onNavigateTab?.call(2);
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: const Padding(
                            padding: EdgeInsets.only(
                              left: 6,
                              right: 12,
                              top: 6,
                              bottom: 6,
                            ),
                            child: Icon(
                              Icons.camera_alt_outlined,
                              color: AppColors.textMuted,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 3. Banner Carousel
              SliverToBoxAdapter(
                child: _HomeBannerCarousel(
                  promoTag: productProvider.promoBadgeText,
                  onBannerTap: (categoryKey) {
                    final keys = categoryKey.split('|');
                    final match = categories.where(
                      (c) => keys.any(
                        (k) =>
                            c.id.toLowerCase().contains(k) ||
                            c.name.toLowerCase().contains(k),
                      ),
                    );
                    if (match.isNotEmpty &&
                        productProvider.selectedHomeCategoryId !=
                            match.first.id) {
                      productProvider.selectHomeCategory(match.first.id);
                    }
                  },
                ),
              ),

              // 4. Categories Row + Subcategories Panel
              SliverToBoxAdapter(
                child: Container(
                  color: Colors.white,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 12, 6),
                        child: Row(
                          children: [
                            const Text(
                              'Shop by Category',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: () => widget.onNavigateTab?.call(1),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 4,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'See all',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (categories.isNotEmpty)
                        SizedBox(
                          height: 98,
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            itemCount: categories.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 4),
                            itemBuilder: (context, index) {
                              final cat = categories[index];
                              final isSelected = cat.id == selectedCatId;
                              return CategoryImageTile(
                                category: cat,
                                isSelected: isSelected,
                                onTap: () =>
                                    productProvider.selectHomeCategory(cat.id),
                              );
                            },
                          ),
                        ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        child: (hasCategorySelected && subcategories.isNotEmpty)
                            ? Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(top: 4),
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Color(0xFFE2F9F1),
                                      Color(0xFFECFCF6),
                                      Color(0xFFF3FDF9),
                                    ],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                                ),
                                padding: const EdgeInsets.only(
                                  top: 12,
                                  bottom: 14,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      child: Text(
                                        'Explore ${productProvider.selectedHomeCategory?.name ?? ''}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primaryDark,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    SizedBox(
                                      height: 40,
                                      child: ListView.separated(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                        ),
                                        scrollDirection: Axis.horizontal,
                                        physics: const BouncingScrollPhysics(),
                                        itemCount: subcategories.length + 1,
                                        separatorBuilder: (_, _) =>
                                            const SizedBox(width: 8),
                                        itemBuilder: (context, index) {
                                          if (index == 0) {
                                            return SubcategoryPill(
                                              label: 'All',
                                              image: null,
                                              isSelected: selectedSubId == null,
                                              onTap: () {
                                                if (selectedSubId != null) {
                                                  productProvider
                                                      .selectHomeSubcategory(
                                                        null,
                                                      );
                                                }
                                              },
                                            );
                                          }
                                          final sub = subcategories[index - 1];
                                          return SubcategoryPill(
                                            label: sub.name.replaceAll(
                                              '\n',
                                              ' ',
                                            ),
                                            image: sub.image,
                                            isSelected: sub.id == selectedSubId,
                                            onTap: () => productProvider
                                                .selectHomeSubcategory(sub.id),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : const SizedBox(height: 8),
                      ),
                    ],
                  ),
                ),
              ),

              // 5. 2-Column Products Grid
              if (productProvider.isLoading && products.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else if (products.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.inventory_2_outlined,
                          size: 48,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          productProvider.allProducts.isEmpty &&
                                  productProvider.errorMessage != null
                              ? 'Could not load catalog'
                              : 'No matching products found',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          productProvider.allProducts.isEmpty &&
                                  productProvider.errorMessage != null
                              ? productProvider.errorMessage!
                              : 'Try selecting another subcategory or clearing your search.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton(
                          onPressed: () {
                            if (productProvider.allProducts.isEmpty) {
                              _refreshStorefront();
                            } else {
                              _searchController.clear();
                              productProvider.setHomeSearchQuery('');
                              productProvider.selectHomeSubcategory(null);
                              if (productProvider.selectedHomeCategoryId !=
                                  null) {
                                productProvider.selectHomeCategory(
                                  productProvider.selectedHomeCategoryId!,
                                );
                              }
                              setState(() {});
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.primary),
                          ),
                          child: Text(
                            productProvider.allProducts.isEmpty
                                ? 'Retry'
                                : 'Show All Products',
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                DecoratedSliver(
                  decoration: BoxDecoration(
                    gradient: (hasCategorySelected && subcategories.isNotEmpty)
                        ? const LinearGradient(
                            colors: [
                              Color(0xFFF3FDF9),
                              Color(0xFFFAFEFD),
                              Colors.white,
                            ],
                            stops: [0.0, 0.06, 0.14],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          )
                        : const LinearGradient(
                            colors: [Colors.white, Colors.white],
                          ),
                  ),
                  sliver: SliverPadding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisExtent: 362,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 20,
                          ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final product = products[index];
                        return ProductCard(product: product);
                      }, childCount: products.length),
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

class _HomeBannerCarousel extends StatefulWidget {
  final String promoTag;
  final ValueChanged<String> onBannerTap;

  const _HomeBannerCarousel({
    required this.promoTag,
    required this.onBannerTap,
  });

  @override
  State<_HomeBannerCarousel> createState() => _HomeBannerCarouselState();
}

class _HomeBannerCarouselState extends State<_HomeBannerCarousel> {
  static const _banners = [
    (
      'Furniture for every home',
      'furniture',
      'https://images.unsplash.com/photo-1555041469-a586c61ea9bc?w=1200&q=85',
      'Comfortable finds for every corner.',
    ),
    (
      'Everyday essentials',
      'vegetables|fruits|food|kitchen',
      'https://images.unsplash.com/photo-1542838132-92c53300491e?w=1200&q=85',
      'Fresh picks and daily must-haves.',
    ),
    (
      'Find your style',
      'womens-fashion|mens-fashion|fashion',
      'https://images.unsplash.com/photo-1483985988355-763728e1935b?w=1200&q=85',
      'Discover something made for you.',
    ),
  ];

  final PageController _pageController = PageController();
  Timer? _autoPlayTimer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      final nextPage = (_currentPage + 1) % _banners.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
      child: Column(
        children: [
          SizedBox(
            height: 152,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: PageView.builder(
                controller: _pageController,
                itemCount: _banners.length,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                itemBuilder: (context, index) {
                  final (title, categoryKey, imageUrl, subtitle) =
                      _banners[index];
                  return GestureDetector(
                    onTap: () => widget.onBannerTap(categoryKey),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              Container(color: AppColors.primaryDark),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.black.withOpacity(0.72),
                                Colors.black.withOpacity(0.35),
                                Colors.transparent,
                              ],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3.5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.logoOrange,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  widget.promoTag,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_banners.length, (idx) {
              final active = idx == _currentPage;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                height: 5,
                width: active ? 18 : 6,
                decoration: BoxDecoration(
                  color: active ? AppColors.primary : const Color(0xFFD1D5DB),
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
