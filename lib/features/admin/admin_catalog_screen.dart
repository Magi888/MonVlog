import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/form_factor.dart';
import '../../app/theme.dart';
import '../../auth/admin_auth_providers.dart';
import '../../data/catalog_providers.dart';
import '../../data/models/curated_channel.dart';
import '../../data/shelf_categorizer.dart';
import '../../data/youtube/youtube_config.dart';
import '../../data/youtube/youtube_id_parser.dart';
import '../../data/youtube/youtube_search_models.dart';
import '../../l10n/app_localizations.dart';

/// Admin-only: link YouTube channels/playlists into the curated catalog.
class AdminCatalogScreen extends ConsumerStatefulWidget {
  const AdminCatalogScreen({super.key});

  @override
  ConsumerState<AdminCatalogScreen> createState() => _AdminCatalogScreenState();
}

class _AdminCatalogScreenState extends ConsumerState<AdminCatalogScreen> {
  static const double _formMaxWidth = 720;

  final _channelLinkCtrl = TextEditingController();
  final _playlistLinkCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();

  /// Status shown under the action that produced it.
  String? _channelStatus;
  bool _channelStatusError = false;
  String? _playlistStatus;
  bool _playlistStatusError = false;
  String? _searchStatus;
  bool _searchStatusError = false;

  bool _linkingChannel = false;
  bool _linkingPlaylist = false;

  @override
  void dispose() {
    _channelLinkCtrl.dispose();
    _playlistLinkCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _runSearch() async {
    setState(() {
      _searchStatus = null;
      _searchStatusError = false;
    });
    ref.read(channelSearchQueryProvider.notifier).state =
        _searchCtrl.text.trim();
  }

  Future<void> _addHit(YoutubeSearchHit hit) async {
    final l10n = AppLocalizations.of(context);
    final store = ref.read(catalogStoreProvider);
    if (hit.isPlaylist) {
      await store.addPlaylist(
        playlistId: hit.id,
        title: hit.title,
        channelId: hit.channelId,
        channelName: hit.channelTitle,
      );
      setState(() {
        _searchStatus = l10n.addedPlaylist(hit.title);
        _searchStatusError = false;
      });
    } else {
      final channel = await store.addChannel(
        channelId: hit.id,
        displayName: hit.title,
        handle: hit.channelTitle.isNotEmpty ? '@${hit.channelTitle}' : '',
        descriptionForHeuristic: hit.description,
      );
      setState(() {
        _searchStatus = l10n.addedChannel(
          channel.displayName,
          ShelfTypes.localizedTitle(channel.category, l10n),
        );
        _searchStatusError = false;
      });
    }
    ref.invalidate(curatedCatalogProvider);
    ref.invalidate(localPlaylistsProvider);
    ref.invalidate(catalogRepositoryProvider);
    ref.invalidate(homeCatalogProvider);
  }

  Future<void> _linkChannelByUrl() async {
    final l10n = AppLocalizations.of(context);
    final raw = _channelLinkCtrl.text.trim();
    // Expanded parser: @handle, /channel/UC…, /c/, /user/, vanity, bare UC;
    // strips ?si= and other share query junk; accepts missing https://.
    final refParsed = YoutubeIdParser.parseChannelRef(raw);
    if (refParsed == null) {
      setState(() {
        _channelStatus = l10n.invalidChannelLink;
        _channelStatusError = true;
      });
      return;
    }

    setState(() {
      _linkingChannel = true;
      _channelStatus = null;
      _channelStatusError = false;
    });

    try {
      final api = ref.read(youtubeApiClientProvider);
      final result = await api.resolveChannel(refParsed);
      if (!mounted) return;

      if (result.needsApiKey) {
        // Localized helper: recommend API key or paste /channel/UC… id.
        setState(() {
          _channelStatus = l10n.channelLinkNeedsApiKey;
          _channelStatusError = true;
        });
        return;
      }
      final meta = result.channel;
      if (meta == null || meta.id.isEmpty) {
        setState(() {
          _channelStatus = result.message.isNotEmpty
              ? result.message
              : l10n.channelLinkError('not found');
          _channelStatusError = true;
        });
        return;
      }

      final store = ref.read(catalogStoreProvider);
      final handle = meta.handle.isNotEmpty
          ? (meta.handle.startsWith('@') ? meta.handle : '@${meta.handle}')
          : (refParsed.kind == YoutubeChannelRefKind.handle
              ? '@${refParsed.value}'
              : '');
      final title = meta.title.isNotEmpty ? meta.title : meta.id;
      final channel = await store.addChannel(
        channelId: meta.id,
        displayName: title,
        handle: handle,
        notes: 'Linked from channel URL ${refParsed.displayLabel}',
        descriptionForHeuristic: meta.description.isNotEmpty
            ? meta.description
            : title,
      );

      ref.invalidate(curatedCatalogProvider);
      ref.invalidate(localPlaylistsProvider);
      ref.invalidate(catalogRepositoryProvider);
      ref.invalidate(homeCatalogProvider);
      if (!mounted) return;
      setState(() {
        _channelStatus = meta.isMock
            ? l10n.addedChannelMock(channel.displayName)
            : l10n.addedChannel(
                channel.displayName,
                ShelfTypes.localizedTitle(channel.category, l10n),
              );
        _channelStatusError = false;
        _channelLinkCtrl.clear();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _channelStatus = l10n.channelLinkError('$e');
        _channelStatusError = true;
      });
    } finally {
      if (mounted) setState(() => _linkingChannel = false);
    }
  }

  Future<void> _linkPlaylistByUrlOrId() async {
    final l10n = AppLocalizations.of(context);
    final raw = _playlistLinkCtrl.text.trim();
    final playlistId = YoutubeIdParser.parsePlaylistId(raw);
    if (playlistId == null) {
      setState(() {
        _playlistStatus = l10n.invalidPlaylistLink;
        _playlistStatusError = true;
      });
      return;
    }

    setState(() {
      _linkingPlaylist = true;
      _playlistStatus = null;
      _playlistStatusError = false;
    });

    try {
      final api = ref.read(youtubeApiClientProvider);
      final meta = await api.getPlaylist(playlistId);
      final store = ref.read(catalogStoreProvider);
      final title = (meta?.title.isNotEmpty == true)
          ? meta!.title
          : 'Playlist $playlistId';
      final channelId = meta?.channelId ?? '';
      final channelName = meta?.channelTitle ?? '';

      // Ensure the owning channel is on the allowlist when we know its UC id.
      if (channelId.startsWith('UC')) {
        await store.addChannel(
          channelId: channelId,
          displayName: channelName.isNotEmpty ? channelName : channelId,
          notes: 'Auto-added from linked playlist $playlistId',
          descriptionForHeuristic: meta?.description ?? title,
        );
      }

      await store.addPlaylist(
        playlistId: playlistId,
        title: title,
        channelId: channelId,
        channelName: channelName,
      );

      ref.invalidate(curatedCatalogProvider);
      ref.invalidate(localPlaylistsProvider);
      ref.invalidate(catalogRepositoryProvider);
      ref.invalidate(homeCatalogProvider);
      if (!mounted) return;
      setState(() {
        _playlistStatus = meta?.isMock == true
            ? l10n.addedPlaylistMock(title)
            : l10n.addedPlaylist(title);
        _playlistStatusError = false;
        _playlistLinkCtrl.clear();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _playlistStatus = l10n.playlistLinkError('$e');
        _playlistStatusError = true;
      });
    } finally {
      if (mounted) setState(() => _linkingPlaylist = false);
    }
  }

  void _openChannel(CuratedChannel channel) {
    context.push(
      '/channel/${Uri.encodeComponent(channel.channelId)}',
      extra: channel.displayName,
    );
  }

  Future<void> _logout() async {
    await ref.read(adminSessionProvider.notifier).logout();
    if (mounted) context.go('/admin/login');
  }

  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.manrope(color: MonVlogTheme.muted),
      filled: true,
      fillColor: MonVlogTheme.communitySurface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      prefixIcon: Icon(icon),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );
  }

  ButtonStyle get _primaryButtonStyle => FilledButton.styleFrom(
        backgroundColor: MonVlogTheme.brandRed,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        minimumSize: const Size(0, 48),
      );

  @override
  Widget build(BuildContext context) {
    final isAdmin = ref.watch(isAdminProvider);
    if (!isAdmin) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/admin/login');
      });
      return const Scaffold(
        backgroundColor: MonVlogTheme.communityBg,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final l10n = AppLocalizations.of(context);
    final search = ref.watch(channelSearchProvider);
    final catalog = ref.watch(curatedCatalogProvider);
    final playlists = ref.watch(localPlaylistsProvider);
    final hasApiKey = YoutubeConfig.hasApiKey;
    final query = ref.watch(channelSearchQueryProvider).trim();

    return Scaffold(
      backgroundColor: MonVlogTheme.communityBg,
      appBar: AppBar(
        backgroundColor: MonVlogTheme.communitySurface,
        title: Text(
          l10n.catalogAdmin,
          style: GoogleFonts.manrope(fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton(
            onPressed: () => context.go(
              FormFactor.isTvLayout(context) ? '/tv' : '/phone',
            ),
            child: Text(
              l10n.browseApp,
              style: GoogleFonts.manrope(color: MonVlogTheme.coral),
            ),
          ),
          IconButton(
            tooltip: l10n.signOut,
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _formMaxWidth),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              if (!hasApiKey) ...[
                _ApiKeyTip(
                  title: l10n.youtubeApiKeyTipTitle,
                  body: l10n.youtubeApiKeyMissingBanner,
                ),
                const SizedBox(height: 20),
              ],

              // —— Primary: link channel / playlist ——
              _SectionLabel(
                title: l10n.linkChannelPlaylistTitle,
                subtitle: l10n.linkChannelPlaylistBlurb,
                primary: true,
              ),
              const SizedBox(height: 16),
              Text(
                l10n.linkChannelTitle,
                style: GoogleFonts.manrope(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: MonVlogTheme.onBg,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.linkChannelBlurb,
                style: GoogleFonts.manrope(
                  color: MonVlogTheme.muted,
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 10),
              _ActionRow(
                field: TextField(
                  controller: _channelLinkCtrl,
                  style: GoogleFonts.manrope(color: MonVlogTheme.onBg),
                  decoration: _fieldDecoration(
                    hint: l10n.channelLinkHint,
                    icon: Icons.link_rounded,
                  ),
                  onSubmitted: (_) {
                    if (!_linkingChannel) _linkChannelByUrl();
                  },
                ),
                button: FilledButton(
                  onPressed: _linkingChannel ? null : _linkChannelByUrl,
                  style: _primaryButtonStyle,
                  child: _linkingChannel
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          l10n.linkChannel,
                          style: GoogleFonts.manrope(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
              if (_channelStatus != null) ...[
                const SizedBox(height: 8),
                _InlineStatus(
                  message: _channelStatus!,
                  isError: _channelStatusError,
                ),
              ],
              const SizedBox(height: 20),
              Text(
                l10n.linkPlaylistTitle,
                style: GoogleFonts.manrope(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: MonVlogTheme.onBg,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.linkPlaylistBlurb,
                style: GoogleFonts.manrope(
                  color: MonVlogTheme.muted,
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 10),
              _ActionRow(
                field: TextField(
                  controller: _playlistLinkCtrl,
                  style: GoogleFonts.manrope(color: MonVlogTheme.onBg),
                  decoration: _fieldDecoration(
                    hint: l10n.playlistLinkHint,
                    icon: Icons.playlist_add_rounded,
                  ),
                  onSubmitted: (_) {
                    if (!_linkingPlaylist) _linkPlaylistByUrlOrId();
                  },
                ),
                button: FilledButton(
                  onPressed: _linkingPlaylist ? null : _linkPlaylistByUrlOrId,
                  style: _primaryButtonStyle,
                  child: _linkingPlaylist
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          l10n.linkPlaylist,
                          style: GoogleFonts.manrope(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
              if (_playlistStatus != null) ...[
                const SizedBox(height: 8),
                _InlineStatus(
                  message: _playlistStatus!,
                  isError: _playlistStatusError,
                ),
              ],

              const SizedBox(height: 28),
              Divider(
                height: 1,
                color: MonVlogTheme.muted.withValues(alpha: 0.2),
              ),
              const SizedBox(height: 20),

              // —— Secondary: search by name ——
              KeyedSubtree(
                key: const Key('admin_catalog_search_section'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SectionLabel(
                      title: l10n.searchByNameTitle,
                      subtitle: l10n.catalogAdminBlurb,
                      primary: false,
                    ),
                    const SizedBox(height: 10),
                    _ActionRow(
                      field: TextField(
                        controller: _searchCtrl,
                        style: GoogleFonts.manrope(color: MonVlogTheme.onBg),
                        decoration: _fieldDecoration(
                          hint: l10n.channelNameHint,
                          icon: Icons.search_rounded,
                        ),
                        onSubmitted: (_) => _runSearch(),
                      ),
                      button: FilledButton(
                        onPressed: _runSearch,
                        style: _primaryButtonStyle,
                        child: Text(
                          l10n.search,
                          style: GoogleFonts.manrope(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    if (_searchStatus != null) ...[
                      const SizedBox(height: 8),
                      _InlineStatus(
                        message: _searchStatus!,
                        isError: _searchStatusError,
                      ),
                    ],
                    const SizedBox(height: 12),
                    search.when(
                      loading: () => const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (e, _) => _InlineStatus(
                        message: l10n.searchError('$e'),
                        isError: true,
                      ),
                      data: (result) {
                        if (query.isEmpty) {
                          return Text(
                            l10n.enterChannelToSearch,
                            style: GoogleFonts.manrope(
                              color: MonVlogTheme.muted,
                              fontSize: 13,
                            ),
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (result.isMock)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  l10n.mockSearchBanner,
                                  style: GoogleFonts.manrope(
                                    color: MonVlogTheme.muted,
                                    fontSize: 12.5,
                                    height: 1.35,
                                  ),
                                ),
                              )
                            else if (result.message.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  result.message,
                                  style: GoogleFonts.manrope(
                                    color: MonVlogTheme.muted,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            if (result.hits.isEmpty)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                child: Text(
                                  l10n.noResults,
                                  style: GoogleFonts.manrope(
                                    color: MonVlogTheme.muted,
                                  ),
                                ),
                              ),
                            for (final hit in result.hits)
                              _SearchHitTile(
                                hit: hit,
                                onAdd: () => _addHit(hit),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              Divider(
                height: 1,
                color: MonVlogTheme.muted.withValues(alpha: 0.2),
              ),
              const SizedBox(height: 20),

              // —— Curated list ——
              _SectionLabel(
                title: l10n.curatedCatalog,
                primary: false,
              ),
              const SizedBox(height: 8),
              catalog.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => _InlineStatus(
                  message: '$e',
                  isError: true,
                ),
                data: (config) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.channelsSource(
                        config.channels.length,
                        config.source,
                      ),
                      style: GoogleFonts.manrope(
                        color: MonVlogTheme.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    for (final c in config.channels.take(40))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        onTap: () => _openChannel(c),
                        title: Text(
                          c.displayName,
                          style: GoogleFonts.manrope(
                            color: MonVlogTheme.onBg,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${c.channelId} · ${ShelfTypes.localizedTitle(c.category, l10n)}'
                          '${c.verified ? '' : ' · ${l10n.unverified}'}',
                          style: GoogleFonts.manrope(
                            color: MonVlogTheme.muted,
                            fontSize: 12,
                          ),
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: MonVlogTheme.muted.withValues(alpha: 0.8),
                        ),
                      ),
                  ],
                ),
              ),
              playlists.when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (list) {
                  if (list.isEmpty) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 12),
                      Text(
                        l10n.localPlaylists(list.length),
                        style: GoogleFonts.manrope(
                          fontWeight: FontWeight.w700,
                          color: MonVlogTheme.onBg,
                        ),
                      ),
                      for (final p in list)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          onTap: p.channelId.isEmpty
                              ? null
                              : () => context.push(
                                    '/channel/${Uri.encodeComponent(p.channelId)}',
                                    extra: p.channelName.isNotEmpty
                                        ? p.channelName
                                        : p.title,
                                  ),
                          title: Text(
                            p.title,
                            style:
                                GoogleFonts.manrope(color: MonVlogTheme.onBg),
                          ),
                          subtitle: Text(
                            '${p.playlistId} · ${ShelfTypes.localizedTitle(p.category, l10n)}',
                            style: GoogleFonts.manrope(
                              color: MonVlogTheme.muted,
                              fontSize: 12,
                            ),
                          ),
                          trailing: p.channelId.isEmpty
                              ? null
                              : Icon(
                                  Icons.chevron_right_rounded,
                                  color: MonVlogTheme.muted
                                      .withValues(alpha: 0.8),
                                ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.title,
    this.subtitle,
    required this.primary,
  });

  final String title;
  final String? subtitle;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.manrope(
            fontSize: primary ? 20 : 17,
            fontWeight: FontWeight.w800,
            color: MonVlogTheme.onBg,
            height: 1.2,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            style: GoogleFonts.manrope(
              color: MonVlogTheme.muted,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.field, required this.button});

  final Widget field;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 520;
    if (narrow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          field,
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: button,
          ),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: field),
        const SizedBox(width: 10),
        button,
      ],
    );
  }
}

class _InlineStatus extends StatelessWidget {
  const _InlineStatus({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Text(
      message,
      style: GoogleFonts.manrope(
        color: isError ? MonVlogTheme.coral : const Color(0xFF8FCF9B),
        fontSize: 13,
        height: 1.35,
      ),
    );
  }
}

/// One soft, collapsible tip — replaces stacked loud red API-key banners.
class _ApiKeyTip extends StatelessWidget {
  const _ApiKeyTip({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MonVlogTheme.communityElevated.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(12),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: const Key('admin_catalog_api_key_tip'),
          initiallyExpanded: false,
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          leading: Icon(
            Icons.info_outline_rounded,
            size: 20,
            color: MonVlogTheme.muted.withValues(alpha: 0.95),
          ),
          title: Text(
            title,
            style: GoogleFonts.manrope(
              color: MonVlogTheme.onBg,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          iconColor: MonVlogTheme.muted,
          collapsedIconColor: MonVlogTheme.muted,
          children: [
            Text(
              body,
              style: GoogleFonts.manrope(
                color: MonVlogTheme.muted,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchHitTile extends StatelessWidget {
  const _SearchHitTile({required this.hit, required this.onAdd});

  final YoutubeSearchHit hit;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      color: MonVlogTheme.communitySurface,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: MonVlogTheme.communityElevated,
          backgroundImage:
              hit.thumbnailUrl.isNotEmpty ? NetworkImage(hit.thumbnailUrl) : null,
          child: hit.thumbnailUrl.isEmpty
              ? Icon(
                  hit.isPlaylist
                      ? Icons.playlist_play_rounded
                      : Icons.person_rounded,
                  color: MonVlogTheme.muted,
                )
              : null,
        ),
        title: Text(
          hit.title,
          style: GoogleFonts.manrope(
            color: MonVlogTheme.onBg,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          '${hit.isPlaylist ? l10n.playlist : l10n.channel}'
          '${hit.isMock ? ' · ${l10n.mockLabel}' : ''}\n${hit.description}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.manrope(color: MonVlogTheme.muted, fontSize: 12),
        ),
        isThreeLine: true,
        trailing: FilledButton(
          onPressed: onAdd,
          style: FilledButton.styleFrom(
            backgroundColor: MonVlogTheme.brandRed,
          ),
          child: Text(
            l10n.add,
            style: GoogleFonts.manrope(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}
