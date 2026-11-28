import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/core/widgets/home/home_section_entrance.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_network_image.dart';
import 'package:mnd_delivery_app/features/customer/presentation/providers/customer_search_provider.dart';
import 'package:mnd_delivery_app/features/customer/presentation/providers/home_recommended_provider.dart';
import 'package:mnd_delivery_app/core/widgets/coming_soon_bottom_sheet.dart';

const double _kCardWidth = 156;
const double _kImageHeight = 104;
const int _kMaxTeaserItems = 8;

/// Home "Food Delivery" teaser shown while food ordering is not live yet.
/// Tapping a card opens the "Food delivery launching soon" sheet.
class HomeFoodsTeaserSection extends ConsumerWidget {
  const HomeFoodsTeaserSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<RecommendedPick>> picksAsync =
        ref.watch(homeRecommendedPicksProvider);
    final List<RecommendedPick> picks =
        picksAsync.asData?.value ?? const <RecommendedPick>[];
    if (!picksAsync.isLoading && picks.isEmpty) {
      return const SizedBox.shrink();
    }
    final bool loading = picksAsync.isLoading && picks.isEmpty;
    final int count = picks.length > _kMaxTeaserItems
        ? _kMaxTeaserItems
        : picks.length;

    return HomeSectionEntrance(
      delay: const Duration(milliseconds: 140),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const _TeaserHeader(),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            // Image + padding are fixed; text block scales with font size.
            height: _kImageHeight +
                16 +
                MediaQuery.textScalerOf(context).scale(74),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: loading
                  ? const NeverScrollableScrollPhysics()
                  : const BouncingScrollPhysics(),
              itemCount: loading ? 3 : count,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (BuildContext context, int index) {
                if (loading) {
                  return const _TeaserSkeleton();
                }
                final SearchProduct item = picks[index].product;
                return _FoodTeaserCard(
                  product: item,
                  // Eta is looked up per visible card, not by rebuilding a
                  // full store map on every provider tick.
                  eta: ref.watch(
                    homeNearbyStoresStreamProvider.select(
                      (AsyncValue<List<SearchStore>> v) =>
                          _etaFor(v.asData?.value, item.storeId),
                    ),
                  ),
                  onTap: () => showComingSoonBottomSheet(
                    context,
                    service: ComingSoonService.food,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

String _etaFor(List<SearchStore>? stores, String storeId) {
  if (stores == null) {
    return '';
  }
  for (final SearchStore s in stores) {
    if (s.id == storeId) {
      final String eta = s.eta.trim();
      return eta.toLowerCase() == 'n/a' ? '' : eta;
    }
  }
  return '';
}

class _TeaserHeader extends StatelessWidget {
  const _TeaserHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: const Color(0xFFFFF7ED),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: const Color(0xFFFFEDD5)),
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
                  color: Color(0xFF2E0A00),
                  letterSpacing: -0.3,
                ),
              ),
              SizedBox(height: 1),
              Text(
                'Top restaurants & tasty meals arriving soon',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: Color(0xFF7A6A63),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        const _SoonPill(),
      ],
    );
  }
}

class _SoonPill extends StatelessWidget {
  const _SoonPill();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.auto_awesome_rounded, size: 13, color: Color(0xFFB45309)),
          SizedBox(width: 4),
          Text(
            'Coming Soon',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Color(0xFFB45309),
            ),
          ),
        ],
      ),
    );
  }
}

class _TeaserSkeleton extends StatelessWidget {
  const _TeaserSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _kCardWidth,
      decoration: BoxDecoration(
        color: AppColors.homeMutedFill,
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }
}

class _FoodTeaserCard extends StatelessWidget {
  const _FoodTeaserCard({
    required this.product,
    required this.eta,
    required this.onTap,
  });

  final SearchProduct product;
  final String eta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: _kCardWidth,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFEADFC8), width: 0.8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  height: _kImageHeight,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      ColoredBox(
                        color: const Color(0xFFF7F0DC),
                        child: MndNetworkImage(
                          imageUrl: product.imageUrl,
                          width: _kCardWidth,
                          height: _kImageHeight,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const Positioned(
                        top: 8,
                        left: 8,
                        child: _SoonChip(),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: Color(0xFF2E0A00),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        product.storeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF7A6A63),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              product.price,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFFF8A00),
                              ),
                            ),
                          ),
                          if (eta.isNotEmpty) ...<Widget>[
                            const Icon(
                              Icons.schedule_rounded,
                              size: 12,
                              color: Color(0xFF7A6A63),
                            ),
                            const SizedBox(width: 2),
                            Text(
                              eta,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Color(0xFF7A6A63),
                              ),
                            ),
                          ],
                        ],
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
}

class _SoonChip extends StatelessWidget {
  const _SoonChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.lock_clock_outlined, size: 10, color: Colors.white),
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
    );
  }
}
