import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/product_provider.dart';
import '../../widgets/category_selector_widgets.dart';
import '../../widgets/product_card.dart';

class ExploreScreen extends StatefulWidget {
  final Function(int)? onNavigateTab;

  const ExploreScreen({super.key, this.onNavigateTab});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: context.read<ProductProvider>().searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productProvider = context.watch<ProductProvider>();
    final products = productProvider.filteredProducts;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          await productProvider.initStorefront();
          await productProvider.fetchProductsFromApi();
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverAppBar(
              floating: true,
              snap: true,
              backgroundColor: Colors.white,
              elevation: 0,
              title: const Text('Explore Products'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.filter_list_rounded),
                  onPressed: () => _showFilterBottomSheet(context),
                ),
              ],
            ),
            SliverToBoxAdapter(child: _buildSearchBar(context, productProvider)),
            SliverToBoxAdapter(
              child: _buildCategorySelector(context, productProvider),
            ),
            if (productProvider.isExploreLoading)
              const SliverToBoxAdapter(
                child: LinearProgressIndicator(
                  minHeight: 2,
                  color: AppColors.primary,
                  backgroundColor: AppColors.primarySurface,
                ),
              ),
            if ((productProvider.isLoading ||
                    productProvider.isExploreLoading) &&
                products.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (products.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.search_off_rounded,
                        size: 50,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'No products found matching filters',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => _resetFilters(productProvider),
                        child: const Text('Reset All Filters'),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisExtent: 362,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 20,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => ProductCard(product: products[index]),
                    childCount: products.length,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  child: _buildSourcingCard(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSourcingCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF9E6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFE082)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: Color(0xFFFFECB3),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lightbulb_outline_rounded,
              color: Color(0xFFB78103),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Can't Find What You're Looking For?",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Our global sourcing team finds exact matches from verified factories.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => widget.onNavigateTab?.call(2),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Request a Product',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(
    BuildContext context,
    ProductProvider productProvider,
  ) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFD1D5DB), width: 1.1),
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
                onChanged: (value) {
                  productProvider.setSearchQuery(value);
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
                  productProvider.setSearchQuery('');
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
              onTap: () => widget.onNavigateTab?.call(1),
              borderRadius: BorderRadius.circular(16),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Icon(
                  Icons.mic_none_rounded,
                  color: AppColors.textMuted,
                  size: 21,
                ),
              ),
            ),
            InkWell(
              onTap: () => widget.onNavigateTab?.call(2),
              borderRadius: BorderRadius.circular(16),
              child: const Padding(
                padding: EdgeInsets.only(left: 6, right: 12, top: 6, bottom: 6),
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
    );
  }

  Widget _buildCategorySelector(
    BuildContext context,
    ProductProvider productProvider,
  ) {
    final subcategories = productProvider.activeExploreSubcategories;
    final hasCategorySelected =
        productProvider.selectedCategoryId != 'all' &&
        productProvider.selectedCategoryId != 'cat_all';

    return Container(
      color: Colors.white,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 12, 6),
            child: Text(
              'Shop by Category',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                letterSpacing: -0.2,
              ),
            ),
          ),
          SizedBox(
            height: 98,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: productProvider.categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 4),
              itemBuilder: (context, index) {
                final category = productProvider.categories[index];
                return CategoryImageTile(
                  category: category,
                  isSelected: category.id == productProvider.selectedCategoryId,
                  onTap: () => productProvider.selectCategory(category.id),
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
                    padding: const EdgeInsets.only(top: 12, bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            'Explore ${productProvider.selectedExploreCategory?.name ?? ''}',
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
                            padding: const EdgeInsets.symmetric(horizontal: 14),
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
                                  isSelected:
                                      productProvider
                                          .selectedExploreSubcategoryId ==
                                      null,
                                  onTap: () => productProvider
                                      .selectExploreSubcategory(null),
                                );
                              }
                              final subcategory = subcategories[index - 1];
                              return SubcategoryPill(
                                label: subcategory.name.replaceAll('\n', ' '),
                                image: subcategory.image,
                                isSelected:
                                    subcategory.id ==
                                    productProvider
                                        .selectedExploreSubcategoryId,
                                onTap: () => productProvider
                                    .selectExploreSubcategory(subcategory.id),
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
    );
  }

  void _resetFilters(ProductProvider productProvider) {
    _searchController.clear();
    productProvider.selectCategory('all');
    productProvider.setSearchQuery('');
    if (productProvider.filterInStock) {
      productProvider.toggleInStockFilter();
    }
    if (productProvider.minRating != 0) {
      productProvider.setMinRating(productProvider.minRating);
    }
    if (productProvider.minDiscount != 0) {
      productProvider.setMinDiscount(productProvider.minDiscount);
    }
    if (productProvider.selectedSort != 'recommended') {
      productProvider.setSort('recommended');
    }
    setState(() {});
  }

  void _showFilterBottomSheet(BuildContext context) {
    const sortOptions = [
      ('recommended', 'Recommended'),
      ('price-low', 'Price: Low to High'),
      ('price-high', 'Price: High to Low'),
      ('rating', 'Top Rated'),
      ('newest', 'Newest First'),
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final provider = context.watch<ProductProvider>();
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Sort & Filter Products',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton(
                      onPressed: () => _resetFilters(provider),
                      child: const Text('Reset'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Sort By',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: sortOptions.map((opt) {
                    final (value, label) = opt;
                    final isSelected = provider.selectedSort == value;
                    return ChoiceChip(
                      label: Text(label),
                      selected: isSelected,
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? Colors.white
                            : AppColors.textPrimary,
                      ),
                      onSelected: (_) => provider.setSort(value),
                    );
                  }).toList(),
                ),
                const Divider(height: 24),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show In-Stock Only'),
                  trailing: Switch(
                    value: provider.filterInStock,
                    activeThumbColor: AppColors.primary,
                    onChanged: (_) => provider.toggleInStockFilter(),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Rating 4.0+'),
                  trailing: Switch(
                    value: provider.minRating >= 4.0,
                    activeThumbColor: AppColors.primary,
                    onChanged: (_) => provider.setMinRating(4.0),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Discount 20%+'),
                  trailing: Switch(
                    value: provider.minDiscount >= 20,
                    activeThumbColor: AppColors.primary,
                    onChanged: (_) => provider.setMinDiscount(20),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Apply Filters'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
