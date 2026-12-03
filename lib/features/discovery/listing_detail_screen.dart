import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_sticky_header/flutter_sticky_header.dart';
import 'package:go_router/go_router.dart';
import 'package:homizi/core/config/app_config_provider.dart';
import 'package:homizi/core/format/place_label.dart';
import 'package:homizi/core/ids/uuid_id.dart';
import 'package:homizi/core/l10n/translate.dart';
import 'package:homizi/core/motion/homizi_app_bar.dart';
import 'package:homizi/core/motion/homizi_motion.dart';
import 'package:homizi/core/routing/route_paths.dart';
import 'package:homizi/core/theme/homizi_colors.dart';
import 'package:homizi/core/widgets/homizi_back.dart';
import 'package:homizi/core/widgets/listing_widgets.dart';
import 'package:homizi/core/widgets/state_views.dart';
import 'package:homizi/features/account/account_providers.dart';
import 'package:homizi/features/analytics/analytics_providers.dart';
import 'package:homizi/features/chat/open_profile_chat.dart';
import 'package:homizi/features/demo/demo_success.dart';
import 'package:homizi/features/discovery/discovery_controller.dart';
import 'package:homizi/features/discovery/discovery_providers.dart';
import 'package:homizi/features/discovery/domain/contact_gate.dart';
import 'package:homizi/features/discovery/domain/discovery_parse.dart';
import 'package:homizi/features/discovery/domain/listing.dart';
import 'package:homizi/features/discovery/listing_badges.dart';
import 'package:homizi/features/discovery/listing_detail_gallery.dart';
import 'package:homizi/features/discovery/listing_detail_lower.dart';
import 'package:homizi/features/discovery/listing_detail_sections.dart';
import 'package:homizi/features/discovery/listing_match_providers.dart';
import 'package:homizi/features/discovery/listing_share_sheet.dart';
import 'package:homizi/features/discovery/own_contact_share.dart';
import 'package:homizi/features/explore/explore_gateway.dart';
import 'package:homizi/features/explore/explore_providers.dart';
import 'package:homizi/features/listings/domain/photo_caption.dart';
import 'package:homizi/features/listings/published_search.dart';
import 'package:homizi/features/listings/rent_cost_breakdown.dart';
import 'package:homizi/features/maps/domain/geo.dart';
import 'package:homizi/features/owner/owner_providers.dart';
import 'package:homizi/features/owner/owner_rules.dart';
import 'package:homizi/features/profile_create/verification_gate.dart';
import 'package:homizi/features/trust/trust_badge_row.dart';
import 'package:homizi/ui/kit/kit.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ListingDetailScreen extends ConsumerStatefulWidget {
  const ListingDetailScreen({required this.listingId, super.key});

  final String listingId;

  @override
  ConsumerState<ListingDetailScreen> createState() =>
      _ListingDetailScreenState();
}

class _ListingDetailScreenState extends ConsumerState<ListingDetailScreen> {
  String? _note;
  PreciseAddress _address = const PreciseAddress.hidden();
  int? _replyHours;
  List<String>? _galleryLabels;
  int? _commuteMinutes;
  int? _maxCommute;
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    unawaited(_loadAddress());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(
        ref
            .read(analyticsGatewayProvider)
            .log('listing_view', properties: {'listing_id': widget.listingId}),
      );
      unawaited(_recordView());
      unawaited(_loadReply());
      unawaited(_loadGalleryLabels());
    });
  }

  Future<void> _loadGalleryLabels() async {
    final config = ref.read(appConfigProvider);
    if (!config.connectsToSupabase ||
        ref.read(forceDemoModeProvider) ||
        !isUuid(widget.listingId)) {
      return;
    }
    try {
      final rawRows = await Supabase.instance.client
          .from('property_photos')
          .select('sort_order, photo_type, caption, moderation_status')
          .eq('property_id', widget.listingId)
          .order('sort_order');
      if (!mounted) {
        return;
      }
      final rows = <Map<String, dynamic>>[for (final raw in rawRows) raw];
      final listing = ref.read(discoveryProvider).byId(widget.listingId);
      final assets = listing?.photoAssets ?? const <String>[];
      setState(() {
        _galleryLabels = alignGalleryLabels(
          assets: assets,
          fromServer: galleryLabelsFromPhotoRows(rows),
        );
      });
    } catch (_) {
      // Demo mode, or a project that has not applied the caption column yet.
    }
  }

  Future<void> _loadReply() async {
    final listing = ref.read(discoveryProvider).byId(widget.listingId);
    final gateway = ref.read(ownerGatewayProvider);
    await gateway.recordView(widget.listingId);
    if (listing == null) {
      return;
    }
    final hours = await gateway.replyHours(listing.hostUserId);
    if (!mounted) {
      return;
    }
    setState(() => _replyHours = hours ?? listing.replyWithinHours);
  }

  Future<void> _recordView() async {
    try {
      await ref
          .read(exploreGatewayProvider)
          .recordListingView(widget.listingId);
      ref.invalidate(listingViewCountsProvider);
      ref.invalidate(recentlyViewedProvider);
    } on ExploreFailure {
      // A failed view write must not block the listing.
    }
  }

  Future<void> _requestPhotos() async {
    if (demoModeOn(ref)) {
      openDemoSuccess(
        context,
        title: 'Request sent',
        detail: 'The host can see this photo request in the demo.',
      );
      return;
    }
    try {
      final result = await ref
          .read(exploreGatewayProvider)
          .requestPhotos(widget.listingId);
      if (!mounted) {
        return;
      }
      setState(() => _note = result.message);
    } on ExploreFailure catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _note = error.message);
    }
  }

  Future<void> _loadAddress() async {
    final address = await ref
        .read(discoveryGatewayProvider)
        .preciseAddress(widget.listingId);
    if (!mounted) {
      return;
    }
    setState(() => _address = address);
  }

  Future<void> _toggleSave(String listingId) async {
    if (demoModeOn(ref)) {
      openDemoSuccess(
        context,
        title: 'Request sent',
        detail: 'This home is saved for the demo.',
      );
      return;
    }
    final notice = await ref
        .read(discoveryProvider.notifier)
        .toggleSave(listingId);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(homiziText(context, notice.message))),
    );
  }

  Future<void> _like(Listing listing) async {
    if (!contactActionsOpen(ref)) {
      await guardVerifiedAction(context, ref, action: () => _like(listing));
      return;
    }
    final notice = await ref.read(discoveryProvider.notifier).like(listing.id);
    if (!mounted) {
      return;
    }
    if (demoModeOn(ref)) {
      openDemoSuccess(
        context,
        title: 'Interest sent',
        detail: 'The host can see this interest in the demo.',
      );
      return;
    }
    setState(() => _note = notice.message);
  }

  Future<void> _skip(Listing listing) async {
    final notice = await ref.read(discoveryProvider.notifier).pass(listing.id);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(homiziText(context, notice.message))),
    );
  }

  void _share(Listing listing) {
    final place = listingPlaceLine(listing.locality, listing.city);
    unawaited(
      showListingShareSheet(
        context: context,
        listingId: listing.id,
        title: listing.title,
        place: place,
      ),
    );
  }

  void _onCommute(int? minutes, int? maxMinutes) {
    if (!mounted || (_commuteMinutes == minutes && _maxCommute == maxMinutes)) {
      return;
    }
    setState(() {
      _commuteMinutes = minutes;
      _maxCommute = maxMinutes;
    });
  }

  @override
  Widget build(BuildContext context) {
    final discovery = ref.watch(discoveryProvider);
    final published = ref.watch(publishedSearchProvider);
    if (discovery.loading && discovery.byId(widget.listingId) == null) {
      return const Scaffold(
        body: LoadingState(message: 'Opening the listing…'),
      );
    }
    final listing = discovery.byId(widget.listingId);
    PublishedHome? publishedHome;
    for (final home in published) {
      if (home.listing.id == widget.listingId) {
        publishedHome = home;
      }
    }
    if (listing == null) {
      return Scaffold(
        appBar: HomiziAppBar(
          automaticallyImplyLeading: false,
          leading: const HomiziBackButton(),
          title: Text(homiziText(context, 'Listing')),
        ),
        body: EmptyMessage(
          text: homiziText(
            context,
            'That listing is not in the published feed.',
          ),
        ),
      );
    }
    final match = discovery.matchForHost(listing.hostUserId);
    final gate = match?.contact ?? const ContactGate.hidden('no_match');
    final matchScore = ref.watch(listingScorerProvider)(listing);
    final areaPoint = publicPin(
      storedLatitude: listing.approxLatitude,
      storedLongitude: listing.approxLongitude,
      city: listing.city,
      locality: listing.locality,
      salt: listing.id,
    );
    final badges = listingBadges(listing, published: publishedHome);
    final saved = discovery.savedIds.contains(listing.id);
    final hours = _replyHours ?? listing.replyWithinHours;
    final labels =
        _galleryLabels ?? galleryLabelsForAssets(listing.photoAssets);
    final cost = publishedHome?.cost ?? rentingCostForListing(listing);
    return Scaffold(
      backgroundColor: HomiziColors.white,
      bottomNavigationBar: ListingActionBar(
        saved: saved,
        busy: discovery.busy,
        note: _note,
        onSkip: () => unawaited(_skip(listing)),
        onSave: () => unawaited(_toggleSave(listing.id)),
        onInterested: () => unawaited(_like(listing)),
      ),
      body: ContentBody(
        pageId: 'listing-${listing.id}',
        maxWidth: 880,
        child: Stack(
          children: [
            HomiziStagger(
              child: CustomScrollView(
                controller: _scroll,
                // The page is a handful of sections. Building them all keeps
                // it as it was when it was one long column (find-in-page,
                // screen readers, the contact gate).
                scrollCacheExtent: const ScrollCacheExtent.pixels(6000),
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ListingDetailGallery(
                          scrollController: _scroll,
                          assets: listing.photoAssets,
                          labels: labels,
                          heroTag: listing.heroTag,
                          verified: badges.verifiedListing,
                          saved: saved,
                          onSave: discovery.busy
                              ? null
                              : () => unawaited(_toggleSave(listing.id)),
                          onShare: () => _share(listing),
                          onReport: () => context.push(
                            RoutePaths.reportLocation(
                              targetType: 'property',
                              targetId: listing.id,
                              blockedUserId: listing.hostUserId,
                            ),
                          ),
                        ),
                        if (listing.photoCount < 3)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: OutlinedButton.icon(
                                key: const Key('request-photos'),
                                onPressed: () => unawaited(_requestPhotos()),
                                icon: const Icon(Icons.add_a_photo_outlined),
                                label: Text(
                                  homiziText(context, 'Request photos'),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  _GlassGap(height: _glassHeight(context)),
                  _DetailSection(
                    title: 'About this home',
                    sectionKey: const Key('listing-section-about'),
                    children: [
                      HomiziStaggerItem(
                        index: 0,
                        child: ListingTitleBlock(
                          listing: listing,
                          match: matchScore,
                        ),
                      ),
                      const SizedBox(height: 8),
                      HomiziStaggerItem(
                        index: 1,
                        child: ListingPlaceRow(listing: listing),
                      ),
                      const SizedBox(height: 12),
                      HomiziStaggerItem(
                        index: 2,
                        child: ListingPriceBlock(listing: listing),
                      ),
                      const SizedBox(height: 16),
                      HomiziStaggerItem(
                        index: 3,
                        child: ListingSpecRow(listing: listing),
                      ),
                      const SizedBox(height: 20),
                      HomiziStaggerItem(
                        index: 4,
                        child: ListingAmenityGrid(listing: listing),
                      ),
                    ],
                  ),
                  _DetailSection(
                    title: 'Location',
                    sectionKey: const Key('listing-section-location'),
                    children: [
                      ListingPlaceCards(
                        listing: listing,
                        point: areaPoint,
                        onCommute: _onCommute,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        homiziText(
                          context,
                          'The circle is the locality, not the building. The exact point stays hidden until a visit is agreed.',
                        ),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: HomiziColors.muted,
                        ),
                      ),
                    ],
                  ),
                  _DetailSection(
                    title: 'Host and trust',
                    sectionKey: const Key('listing-section-host'),
                    children: [
                      ListingHostRow(
                        listing: listing,
                        verifiedHost: badges.hostVerified || badges.verified,
                        replyLabel: hours == null
                            ? null
                            : replyWithinLabel(hours),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (badges.verified)
                            VerifiedBadge(
                              label: homiziText(context, 'Verified'),
                              showCheck: true,
                            ),
                          if (badges.verifiedListing)
                            const VerifiedBadge(
                              label: 'Verified listing',
                              showCheck: true,
                            ),
                          VerifiedBadge(
                            label: badges.photosVerified
                                ? 'Photos verified'
                                : 'Photos declared',
                            showCheck: badges.photosVerified,
                          ),
                          VerifiedBadge(label: listing.hostKind),
                        ],
                      ),
                      if (listing.trust.any) ...[
                        const SizedBox(height: 8),
                        TrustBadgeRow(badges: listing.trust),
                      ],
                      if (!listing.trust.anyIdentity) ...[
                        const SizedBox(height: 8),
                        Text(
                          homiziText(
                            context,
                            'Aadhaar and face badges appear only after Digio confirms them.',
                          ),
                          key: const Key('listing-identity-note'),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: 20),
                      ListingWhyMatch(listing: listing, match: matchScore),
                      const SizedBox(height: 8),
                      if (!_summaryIsBoilerplate(listing.summary)) ...[
                        Text(homiziText(context, listing.summary)),
                        const SizedBox(height: 12),
                      ],
                      if (listing.friendlyTags.isNotEmpty) ...[
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final tag in listing.friendlyTags)
                              Chip(
                                key: Key('detail-tag-$tag'),
                                label: Text(
                                  homiziText(
                                    context,
                                    listingFriendlyTagLabel(tag),
                                  ),
                                ),
                                side: BorderSide.none,
                                backgroundColor: HomiziColors.accentWash,
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ),
                  _DetailSection(
                    title: 'Cost and details',
                    sectionKey: const Key('listing-section-cost'),
                    last: true,
                    children: [
                      ListingLowerSection(
                        listing: listing,
                        cost: cost,
                        detailed: publishedHome != null,
                        addressShown: _address.showsLine,
                        addressLine: _address.line,
                        landmark: _address.landmark,
                        gate: gate,
                        matchId: match?.matchId,
                        onMessage: () => unawaited(
                          openProfileChat(
                            context,
                            ref,
                            otherUserId: listing.hostUserId,
                            name:
                                match?.otherDisplayName ??
                                listing.hostDisplayName,
                            avatarUrl: listing.hostAvatarUrl,
                            listingId: listing.id,
                            listingTitle: listing.title,
                          ),
                        ),
                      ),
                      if (match != null)
                        OwnContactShare(
                          match: match,
                          onDeviceOnly:
                              !ref
                                  .watch(appConfigProvider)
                                  .connectsToSupabase ||
                              ref.watch(forceDemoModeProvider),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _GlassTitle(
                controller: _scroll,
                title: listing.title,
                place: listingPlaceLine(listing.locality, listing.city),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Frosted strip with the listing name once the photo has scrolled away.
/// It carries no buttons, so the page keeps its single Back button.
class _GlassTitle extends StatelessWidget {
  const _GlassTitle({
    required this.controller,
    required this.title,
    required this.place,
  });

  final ScrollController controller;
  final String title;
  final String place;

  @override
  Widget build(BuildContext context) {
    final heroHeight = listingHeroHeight(context);
    final start = heroHeight - 120;
    final end = heroHeight - 60;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, child) {
          final t = homiziScrollProgress(controller, start: start, end: end);
          if (t == 0) {
            return const SizedBox.shrink();
          }
          return Opacity(opacity: t, child: child);
        },
        child: HomiziGlass(
          key: const Key('listing-glass-title'),
          controller: controller,
          start: start,
          end: end,
          restOpaque: false,
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: 52,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      homiziText(context, title),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: HomiziColors.ink,
                      ),
                    ),
                    if (place.isNotEmpty)
                      Text(
                        homiziText(context, place),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: HomiziColors.muted,
                        ),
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

bool _summaryIsBoilerplate(String summary) {
  final text = summary.trim().toLowerCase();
  return text.isEmpty ||
      text.contains('street address') ||
      text.startsWith('published home');
}

class EmptyMessage extends StatelessWidget {
  const EmptyMessage({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(homiziText(context, text)),
      ),
    );
  }
}

/// Height of the glass title that fades in over the page once the photo has
/// scrolled away. Pinned section headers sit just below it.
double _glassHeight(BuildContext context) =>
    MediaQuery.paddingOf(context).top + 52;

/// One section of the detail page, with a header that pins under the glass
/// title while its content scrolls past.
class _DetailSection extends StatelessWidget {
  const _DetailSection({
    required this.title,
    required this.sectionKey,
    required this.children,
    this.last = false,
  });

  final String title;
  final Key sectionKey;
  final List<Widget> children;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return SliverStickyHeader.builder(
      key: sectionKey,
      builder: (context, state) =>
          _SectionHeader(title: title, pinned: state.isPinned),
      sliver: SliverPadding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, last ? 24 : 20),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.pinned});

  final String title;
  final bool pinned;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: HomiziColors.white,
        border: Border(
          bottom: BorderSide(
            color: pinned ? HomiziColors.line : HomiziColors.clear,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            homiziText(context, title),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: HomiziColors.ink,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

/// A sliver that takes no room in the scroll but tells the slivers after it
/// that the top [height] of the viewport is covered, so pinned headers stop
/// below the glass title instead of under it.
class _GlassGap extends SingleChildRenderObjectWidget {
  const _GlassGap({required this.height});

  final double height;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGlassGap(height);

  @override
  void updateRenderObject(BuildContext context, _RenderGlassGap renderObject) {
    renderObject.height = height;
  }
}

class _RenderGlassGap extends RenderSliver {
  _RenderGlassGap(this._height);

  double _height;

  set height(double value) {
    if (_height != value) {
      _height = value;
      markNeedsLayout();
    }
  }

  @override
  void performLayout() {
    final paint = math.min(_height, constraints.remainingPaintExtent);
    geometry = SliverGeometry(paintExtent: paint, maxPaintExtent: _height);
  }
}
