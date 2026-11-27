import 'package:flutter/material.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/core/widgets/home/home_section_entrance.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_snackbar.dart';

class _FoodTeaserItem {
  const _FoodTeaserItem({
    required this.name,
    required this.category,
    required this.assetPath,
    required this.price,
    required this.rating,
    required this.eta,
  });

  final String name;
  final String category;
  final String assetPath;
  final String price;
  final double rating;
  final String eta;
}

class HomeFoodsTeaserSection extends StatelessWidget {
  const HomeFoodsTeaserSection({super.key});

  static const List<_FoodTeaserItem> _dishes = <_FoodTeaserItem>[
    _FoodTeaserItem(
      name: 'Chicken Cheese Kottu',
      category: 'Street Food Special',
      assetPath: 'assets/images/dishes/kottu.png',
      price: 'From Rs. 1,250',
      rating: 4.9,
      eta: '20-30 min',
    ),
    _FoodTeaserItem(
      name: 'Seafood Fried Rice',
      category: 'Chinese & Fusion',
      assetPath: 'assets/images/dishes/fried_rice.png',
      price: 'From Rs. 1,450',
      rating: 4.8,
      eta: '25-35 min',
    ),
    _FoodTeaserItem(
      name: 'Sri Lankan Rice & Curry',
      category: 'Traditional Lunch',
      assetPath: 'assets/images/dishes/rice_curry.png',
      price: 'From Rs. 650',
      rating: 4.9,
      eta: '15-25 min',
    ),
    _FoodTeaserItem(
      name: 'Creamy Chicken Pasta',
      category: 'Italian Kitchen',
      assetPath: 'assets/images/dishes/pasta.png',
      price: 'From Rs. 1,550',
      rating: 4.7,
      eta: '20-30 min',
    ),
    _FoodTeaserItem(
      name: 'Wok Special Noodles',
      category: 'Asian Stir Fry',
      assetPath: 'assets/images/dishes/noodles.png',
      price: 'From Rs. 1,150',
      rating: 4.8,
      eta: '20-30 min',
    ),
    _FoodTeaserItem(
      name: 'Spicy Short Eats Platter',
      category: 'Evening Snacks',
      assetPath: 'assets/images/dishes/shot_eats.png',
      price: 'From Rs. 850',
      rating: 4.8,
      eta: '15-20 min',
    ),
    _FoodTeaserItem(
      name: 'Sweet Desserts & Cakes',
      category: 'Bakery & Sweets',
      assetPath: 'assets/images/dishes/desert.png',
      price: 'From Rs. 750',
      rating: 4.9,
      eta: '15-20 min',
    ),
    _FoodTeaserItem(
      name: 'Chilled Fresh Beverages',
      category: 'Juices & Shakes',
      assetPath: 'assets/images/dishes/beverages.png',
      price: 'From Rs. 450',
      rating: 4.7,
      eta: '10-20 min',
    ),
  ];

  void _showComingSoonNotice(BuildContext context, String dishName) {
    showMndSnackBar(
      context,
      '🍔 Food Delivery Coming Soon! "$dishName" and top restaurants are launching soon.',
      variant: MndSnackBarVariant.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    return HomeSectionEntrance(
      delay: const Duration(milliseconds: 140),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // ── Section Header ──
          Row(
            children: <Widget>[
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: const Color(0xFFFFEDD5),
                    width: 1,
                  ),
                ),
                alignment: Alignment.center,
                child: const Text('🍔', style: TextStyle(fontSize: 16)),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Food Delivery',
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: Color(0xFF0B1C30),
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 1),
                    Text(
                      'Top restaurants & tasty meals arriving soon',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              // Coming Soon Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFFFDE68A),
                    width: 1,
                  ),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x0DD97706),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 13,
                      color: Color(0xFFB45309),
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Coming Soon',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFB45309),
                        letterSpacing: 0.1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.sm),

          // ── Horizontal Food Teaser Rail ──
          SizedBox(
            height: 236,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: _dishes.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (BuildContext context, int index) {
                final _FoodTeaserItem dish = _dishes[index];
                return _FoodTeaserCard(
                  dish: dish,
                  onTap: () => _showComingSoonNotice(context, dish.name),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FoodTeaserCard extends StatelessWidget {
  const _FoodTeaserCard({
    required this.dish,
    required this.onTap,
  });

  final _FoodTeaserItem dish;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 162,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFE2E8F0),
            width: 0.8,
          ),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x08000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Dish Image with subtle Coming Soon badge
            Stack(
              children: <Widget>[
                Container(
                  height: 108,
                  width: double.infinity,
                  color: const Color(0xFFF8FAFC),
                  child: Image.asset(
                    dish.assetPath,
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.lock_clock_outlined,
                          size: 10,
                          color: Colors.white,
                        ),
                        SizedBox(width: 2),
                        Text(
                          'Soon',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Content
            Padding(
              padding: const EdgeInsets.all(9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    dish.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: Color(0xFF0B1C30),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    dish.category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: <Widget>[
                      const Icon(
                        Icons.star_rounded,
                        size: 13,
                        color: Color(0xFFF59E0B),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        dish.rating.toString(),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0B1C30),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '• ${dish.eta}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          dish.price,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0B6EFF),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF4FF),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Preview',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0B6EFF),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
