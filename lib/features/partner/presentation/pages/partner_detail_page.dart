import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:ionicons/ionicons.dart';

import '../../../../core/constants/service_type_emoji.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/image_utils.dart';
import '../../../favorites/data/favorites_repository.dart';
import '../../../home/data/home_repository.dart';
import '../../domain/entities/partner_entity.dart';

/// Trang chi tiết Partner - Giao diện mới gọn gàng, dễ đọc
class PartnerDetailPage extends StatefulWidget {
  final String partnerId;

  const PartnerDetailPage({super.key, required this.partnerId});

  @override
  State<PartnerDetailPage> createState() => _PartnerDetailPageState();
}

class _PartnerDetailPageState extends State<PartnerDetailPage> {
  PartnerEntity? _partner;
  bool _isLoading = true;
  bool _isFavorite = false;
  bool _isFavoriteLoading = false;
  String? _currentUserId;
  final ScrollController _scrollController = ScrollController();

  bool get _isOwnProfile =>
      _currentUserId != null && _currentUserId == widget.partnerId;

  @override
  void initState() {
    super.initState();
    _currentUserId = LocalStorageService.instance.userId;
    _loadPartner();
    _checkFavoriteStatus();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _checkFavoriteStatus() async {
    try {
      final repository = getIt<FavoritesRepository>();
      final isFav = await repository.isFavorite(widget.partnerId);
      if (mounted) setState(() => _isFavorite = isFav);
    } catch (e) {
      debugPrint('Check favorite error: $e');
    }
  }

  Future<void> _toggleFavorite() async {
    if (_isFavoriteLoading) return;
    HapticFeedback.mediumImpact();
    setState(() => _isFavoriteLoading = true);
    try {
      final repository = getIt<FavoritesRepository>();
      if (_isFavorite) {
        await repository.removeFavorite(widget.partnerId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Đã xóa khỏi danh sách yêu thích'),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } else {
        await repository.addFavorite(widget.partnerId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Đã thêm vào danh sách yêu thích'),
              backgroundColor: AppColors.success,
            ),
          );
        }
      }
      if (mounted) setState(() => _isFavorite = !_isFavorite);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isFavoriteLoading = false);
    }
  }

  Future<void> _loadPartner() async {
    setState(() => _isLoading = true);
    try {
      final repository = getIt<HomeRepository>();
      _partner = await repository.getPartnerById(widget.partnerId);
    } catch (e) {
      if (mounted) {
        String errorMessage = 'Không thể tải thông tin';
        if (e is DioException && e.response?.statusCode == 403) {
          errorMessage = e.response?.data?['message'] ??
              'Không thể xem hồ sơ người dùng này';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: AppColors.error,
            ),
          );
          context.pop();
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$errorMessage: $e')),
        );
      }
    }
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: _isLoading
          ? _buildLoading()
          : _partner == null
              ? _buildErrorState()
              : RefreshIndicator(
                  onRefresh: () async {
                    await _loadPartner();
                    await _checkFavoriteStatus();
                  },
                  child: CustomScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      _buildAppBar(),
                      SliverToBoxAdapter(child: _buildContent()),
                    ],
                  ),
                ),
      bottomNavigationBar:
          _partner != null && !_isLoading ? _buildBottomBar() : null,
    );
  }

  SliverAppBar _buildAppBar() {
    final gallery = _partner!.gallery.isNotEmpty
        ? _partner!.gallery
        : [_partner!.avatarUrl];
    final coverUrl = _partner!.coverPhotoUrl ??
        (gallery.isNotEmpty ? gallery[0] : _partner!.avatarUrl);

    return SliverAppBar(
      expandedHeight: 280,
      pinned: true,
      stretch: true,
      backgroundColor: AppColors.backgroundLight,
      leading: IconButton(
        onPressed: () => context.pop(),
        icon: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: const Icon(Ionicons.chevron_back_outline, size: 20, color: AppColors.textPrimary),
        ),
      ),
      actions: [
        IconButton(
          onPressed: _showShareSheet,
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(Ionicons.share_social_outline, size: 20, color: AppColors.textPrimary),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          onPressed: _isFavoriteLoading ? null : _toggleFavorite,
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _isFavorite ? AppColors.error.withOpacity(0.15) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: _isFavoriteLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    _isFavorite ? Icons.favorite : Ionicons.heart_outline,
                    size: 20,
                    color: _isFavorite ? AppColors.error : AppColors.textPrimary,
                  ),
          ),
        ),
        const SizedBox(width: 16),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              onTap: () {
                if (gallery.length > 1) _showImageViewer(gallery, 0);
              },
              child: CachedNetworkImage(
                imageUrl: ImageUtils.buildImageUrl(coverUrl),
                fit: BoxFit.cover,
              placeholder: (_, __) => Container(
                color: AppColors.surfaceDark,
                child: const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                    strokeWidth: 2,
                  ),
                ),
              ),
              errorWidget: (_, __, ___) => Container(
                color: AppColors.surfaceDark,
                child: const Icon(
                  Ionicons.image_outline,
                  size: 48,
                  color: Colors.white24,
                ),
              ),
              ),
            ),
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.6),
                    ],
                  ),
                ),
              ),
            ),
            if (_partner!.isPremium)
              Positioned(
                top: MediaQuery.of(context).padding.top + 8,
                right: 72,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFD700), Color(0xFFFF8C00)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFFD700).withOpacity(0.4),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Ionicons.ribbon_outline, size: 14, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(
                          'Premium',
                          style: AppTypography.labelSmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: IgnorePointer(
                child: Row(
                  children: [
                    Hero(
                    tag: 'partner_${_partner!.id}',
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 40,
                        backgroundColor: AppColors.surfaceDark,
                        backgroundImage: CachedNetworkImageProvider(
                          _partner!.avatarUrl.startsWith('http')
                              ? _partner!.avatarUrl
                              : ImageUtils.buildImageUrl(_partner!.avatarUrl),
                        ),
                      ),
                    ),
                  ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  '${_partner!.name}, ${_partner!.age}',
                                  style: AppTypography.headlineSmall.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (_partner!.isVerified) ...[
                                const SizedBox(width: 8),
                                Icon(
                                Ionicons.checkmark_done_outline,
                                color: AppColors.info,
                                size: 20,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: _partner!.isOnline
                                      ? AppColors.success
                                      : Colors.white54,
                                  shape: BoxShape.circle,
                                  boxShadow: _partner!.isOnline
                                      ? [
                                          BoxShadow(
                                            color: AppColors.success.withOpacity(0.6),
                                            blurRadius: 6,
                                          ),
                                        ]
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _partner!.isOnline ? 'Online' : 'Offline',
                                style: AppTypography.labelMedium.copyWith(
                                  color: Colors.white.withOpacity(0.95),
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        _buildInfoCard(),
        _buildStatsRow(),
         if (_partner!.gallery.isNotEmpty) ...[
          _buildSectionTitle('Ảnh', Ionicons.image_outline),
          _buildGallery(),
        ],
        _buildSectionTitle('Dịch vụ', Ionicons.briefcase_outline),
        _buildServices(),
        _buildSectionTitle('Giới thiệu', Ionicons.person_outline),
        _buildAboutCard(),
        _buildSectionTitle('Đánh giá', Ionicons.star_outline),
        _buildReviewsCard(),
       ],
    );
  }

  Widget _buildInfoCard() {
    final currency = _partner!.currency ?? 'VND';
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_partner!.location != null) ...[
            Row(
              children: [
                Icon(
                  Ionicons.location_outline,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _partner!.location!,
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            if (_partner!.distance != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _partner!.formattedDistance,
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
          ],
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Giá dịch vụ',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.textHint,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          _partner!.formattedHourlyRate,
                          style: AppTypography.titleLarge.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          ' $currency / giờ',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textHint,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (_partner!.workingHours != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Ionicons.time_outline,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _partner!.workingHours!,
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (_partner!.minimumHours != null && _partner!.minimumHours! > 0) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Ionicons.time_outline, size: 16, color: AppColors.textHint),
                const SizedBox(width: 6),
                Text(
                  'Tối thiểu ${_partner!.minimumHours} giờ',
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
          if (_partner!.experienceYears != null &&
              _partner!.experienceYears! > 0) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Ionicons.ribbon_outline, size: 16, color: AppColors.textHint),
                const SizedBox(width: 6),
                Text(
                  '${_partner!.experienceYears} năm kinh nghiệm',
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          _statChip(
            Ionicons.star_outline,
            _partner!.rating.toStringAsFixed(1),
            'Đánh giá',
            AppColors.starFilled,
          ),
          const SizedBox(width: 12),
          _statChip(
            Ionicons.chatbubble_outline,
            '${_partner!.reviewCount}',
            'Reviews',
            AppColors.info,
          ),
          const SizedBox(width: 12),
          _statChip(
            Ionicons.calendar_outline,
            '${_partner!.completedBookings}',
            'Đặt lịch',
            AppColors.success,
          ),
          const SizedBox(width: 12),
          _statChip(
            Ionicons.pulse_outline,
            '${_partner!.responseRate}%',
            'Phản hồi',
            AppColors.primary,
          ),
        ],
      ),
    );
  }

  Widget _statChip(IconData icon, String value, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: AppTypography.titleSmall.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.textHint,
                fontSize: 10,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildSectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Text(
            title,
            style: AppTypography.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGallery() {
    final gallery = _partner!.gallery;
    return SizedBox(
      height: 120,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: gallery.length,
        itemBuilder: (context, index) {
          return GestureDetector(
            onTap: () => _showImageViewer(gallery, index),
            child: Container(
              width: 100,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: CachedNetworkImage(
                  imageUrl: ImageUtils.buildImageUrl(gallery[index]),
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    color: AppColors.surfaceDark,
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                        strokeWidth: 2,
                      ),
                    ),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    color: AppColors.surfaceDark,
                    child: const Icon(
                      Ionicons.image_outline,
                      size: 32,
                      color: Colors.white54,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildServices() {
    final serviceList = _partner!.serviceTypesDetail ?? _partner!.services;
    if (serviceList.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Text(
          'Chưa cập nhật dịch vụ',
          style: AppTypography.bodySmall.copyWith(color: AppColors.textHint),
        ),
      );
    }
    return SizedBox(
      height: 100,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: serviceList.length,
        itemBuilder: (context, index) {
          final item = serviceList[index];
          final nameVi = item is Map<String, dynamic>
              ? (item['nameVi'] ?? item['name'] ?? '').toString()
              : ServiceTypeEmoji.get(item.toString()).nameVi;
          final emoji = item is Map<String, dynamic>
              ? (item['icon'] ?? '➕').toString()
              : ServiceTypeEmoji.get(item.toString()).emoji;
          final color = item is Map<String, dynamic>
              ? AppColors.primary
              : Color(ServiceTypeEmoji.get(item.toString()).color);
          return Container(
            width: 100,
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withOpacity(0.3)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(emoji, style: TextStyle(fontSize: 28, color: color)),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    nameVi,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAboutCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_partner!.bio != null && _partner!.bio!.isNotEmpty) ...[
            Text(
              _partner!.bio!,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
            if ((_partner!.interestsDetail?.isNotEmpty ?? _partner!.interests.isNotEmpty) ||
                (_partner!.talentsDetail?.isNotEmpty ?? _partner!.talents.isNotEmpty) ||
                _partner!.languages.isNotEmpty)
              const SizedBox(height: 20),
          ],
          if (_partner!.interestsDetail?.isNotEmpty ?? _partner!.interests.isNotEmpty) ...[
            Text(
              'Sở thích',
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.textHint,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: (_partner!.interestsDetail ??
                      _partner!.interests.map((e) => {'nameVi': e, 'icon': null}).toList())
                  .map<Widget>((e) {
                final m = Map<String, dynamic>.from(e is Map ? e : {'nameVi': e, 'icon': null});
                final label = (m['nameVi'] ?? m['name'] ?? '').toString();
                final icon = m['icon'] as String?;
                return Chip(
                  avatar: icon != null ? Text(icon, style: const TextStyle(fontSize: 14)) : null,
                  label: Text(label, style: AppTypography.labelSmall),
                  backgroundColor: AppColors.primary.withOpacity(0.08),
                  padding: EdgeInsets.zero,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],
          if (_partner!.talentsDetail?.isNotEmpty ?? _partner!.talents.isNotEmpty) ...[
            Text(
              'Tài năng',
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.textHint,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: (_partner!.talentsDetail ??
                      _partner!.talents.map((e) => {'nameVi': e, 'icon': null}).toList())
                  .map<Widget>((e) {
                final m = Map<String, dynamic>.from(e is Map ? e : {'nameVi': e, 'icon': null});
                final label = (m['nameVi'] ?? m['name'] ?? '').toString();
                final icon = m['icon'] as String?;
                return Chip(
                  avatar: icon != null ? Text(icon, style: const TextStyle(fontSize: 14)) : null,
                  label: Text(label, style: AppTypography.labelSmall),
                  backgroundColor: AppColors.info.withOpacity(0.08),
                  padding: EdgeInsets.zero,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],
          if (_partner!.languages.isNotEmpty) ...[
            Text(
              'Ngôn ngữ',
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.textHint,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _partner!.languages
                  .map((e) => Chip(
                        avatar: Icon(
                          Ionicons.globe_outline,
                          size: 16,
                          color: AppColors.info,
                        ),
                        label: Text(
                          e,
                          style: AppTypography.labelSmall,
                        ),
                        backgroundColor: AppColors.info.withOpacity(0.08),
                        padding: EdgeInsets.zero,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ))
                  .toList(),
            ),
          ],
          if ((_partner!.bio == null || _partner!.bio!.isEmpty) &&
              (_partner!.interestsDetail?.isEmpty ?? _partner!.interests.isEmpty) &&
              (_partner!.talentsDetail?.isEmpty ?? _partner!.talents.isEmpty) &&
              _partner!.languages.isEmpty)
            Text(
              'Chưa có thông tin giới thiệu.',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textHint,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildReviewsCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              HapticFeedback.mediumImpact();
              context.push('/partner/${_partner!.id}/reviews');
            },
            borderRadius: BorderRadius.circular(12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.starFilled.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _partner!.rating.toStringAsFixed(1),
                    style: AppTypography.titleLarge.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.starFilled,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: List.generate(5, (i) {
                        return Icon(
                          i < _partner!.rating.floor()
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 16,
                          color: AppColors.starFilled,
                        );
                      }),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_partner!.reviewCount} đánh giá',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  'Xem tất cả',
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Ionicons.chevron_forward_outline, size: 16, color: AppColors.primary),
              ],
            ),
          ),
          if (_partner!.reviews.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildSampleReview(_partner!.reviews.first),
          ] else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Chưa có đánh giá nào',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textHint,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSampleReview(ReviewEntity review) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primary.withOpacity(0.2),
                backgroundImage: review.userAvatar != null
                    ? CachedNetworkImageProvider(
                        ImageUtils.buildImageUrl(review.userAvatar!),
                      )
                    : null,
                child: review.userAvatar == null
                    ? Icon(Ionicons.person_outline, size: 18, color: AppColors.primary)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.userName,
                      style: AppTypography.labelMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      review.timeAgo,
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.textHint,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.starFilled.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded, size: 12, color: AppColors.starFilled),
                    const SizedBox(width: 4),
                    Text(
                      review.rating.toStringAsFixed(1),
                      style: AppTypography.labelSmall.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              review.comment,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textSecondary,
                height: 1.4,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).padding.bottom + 16,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          if (!_isOwnProfile) ...[
            SizedBox(
              width: 56,
              height: 56,
              child: OutlinedButton(
                onPressed: () => context.push(
                    '/chat/user/${_partner!.userId ?? _partner!.id}'),
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(56, 56),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Icon(Ionicons.chatbubble_outline, color: AppColors.primary),
              ),
            ),
            const SizedBox(width: 16),
          ],
          Expanded(
            child: _isOwnProfile
                ? Container(
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.backgroundLight,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      'Đây là hồ sơ của bạn',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                : FilledButton(
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      context.push('/booking/create?partnerId=${_partner!.id}');
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Ionicons.calendar_outline, size: 22),
                        SizedBox(width: 10),
                        Text('Đặt lịch ngay'),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppColors.primary),
          const SizedBox(height: 20),
          Text(
            'Đang tải...',
            style: AppTypography.bodyMedium.copyWith(color: AppColors.textHint),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return SafeArea(
      child: Column(
        children: [
          Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(Ionicons.chevron_back_outline),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Ionicons.person_remove_outline,
                      size: 64,
                      color: AppColors.textHint,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Không thể tải hồ sơ',
                      style: AppTypography.titleLarge.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Hồ sơ không khả dụng hoặc bạn không có quyền xem.',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textHint,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () => context.pop(),
                      icon: const Icon(Ionicons.chevron_back_outline),
                      label: const Text('Quay lại'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showShareSheet() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Chia sẻ hồ sơ',
              style: AppTypography.titleMedium.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _shareOption(Ionicons.copy_outline, 'Sao chép'),
                _shareOption(Ionicons.chatbubble_outline, 'Tin nhắn'),
                _shareOption(Icons.facebook, 'Facebook'),
                _shareOption(Icons.share, 'Khác'),
              ],
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
          ],
        ),
      ),
    );
  }

  Widget _shareOption(IconData icon, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: AppColors.backgroundLight,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              child: Icon(icon, color: AppColors.primary, size: 26),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  void _showImageViewer(List<String> images, int initialIndex) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black87,
        pageBuilder: (context, animation, secondaryAnimation) {
          return _FullScreenGallery(
            images: images,
            initialIndex: initialIndex,
            partnerId: _partner!.id,
          );
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }
}

class _FullScreenGallery extends StatefulWidget {
  final List<String> images;
  final int initialIndex;
  final String partnerId;

  const _FullScreenGallery({
    required this.images,
    required this.initialIndex,
    required this.partnerId,
  });

  @override
  State<_FullScreenGallery> createState() => _FullScreenGalleryState();
}

class _FullScreenGalleryState extends State<_FullScreenGallery> {
  late PageController _controller;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          '${_currentIndex + 1}/${widget.images.length}',
          style: const TextStyle(color: Colors.white),
        ),
        centerTitle: true,
      ),
      body: PageView.builder(
        controller: _controller,
        onPageChanged: (index) => setState(() => _currentIndex = index),
        itemCount: widget.images.length,
        itemBuilder: (context, index) {
          return InteractiveViewer(
            minScale: 0.5,
            maxScale: 4.0,
            child: Center(
              child: CachedNetworkImage(
                imageUrl: ImageUtils.buildImageUrl(widget.images[index]),
                fit: BoxFit.contain,
                placeholder: (_, __) => const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
                errorWidget: (_, __, ___) => const Center(
                  child: Icon(Icons.error, color: Colors.white, size: 48),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
