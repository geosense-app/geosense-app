import 'package:material_ui/material_ui.dart';
import 'package:geosense_korelasi/components/bar/upper_navbar.dart';
import 'package:geosense_korelasi/components/feed/feed_header_card.dart';
import 'package:geosense_korelasi/components/feed/feed_list.dart';
import 'package:geosense_korelasi/components/feed/feed_status_views.dart';
import 'package:geosense_korelasi/models/feed_category.dart';
import 'package:geosense_korelasi/models/feed_item.dart';
import 'package:geosense_korelasi/services/feed_service.dart';

class Feed extends StatefulWidget {
  const Feed({super.key});

  @override
  State<Feed> createState() => _FeedState();
}

class _FeedState extends State<Feed> {
  /// Batas bawah date picker (batas minimum data MAGMA).
  static final DateTime _firstDate = DateTime(2015, 5, 1);

  /// Mulai memuat halaman berikutnya saat sisa scroll kurang dari ini (px).
  static const double _loadMoreThreshold = 400;

  final FeedService _service = FeedService();
  final ScrollController _scroll = ScrollController();

  late DateTime _date = _today();
  FeedCategory _selected = FeedCategory.semua;

  final List<FeedItem> _items = [];
  final Set<String> _seenIds = {};
  List<String> _unavailable = const [];

  int _page = 0; // halaman terakhir yang sudah dimuat
  bool _hasMore = true;
  bool _loadingFirst = false;
  bool _loadingMore = false;
  String? _error; // gagal memuat halaman pertama
  String? _moreError; // gagal memuat halaman berikutnya

  /// Naik setiap ganti tanggal/kategori/refresh, supaya respons usang diabaikan.
  int _generation = 0;

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _reload();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _service.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final remaining = _scroll.position.maxScrollExtent - _scroll.position.pixels;
    if (remaining < _loadMoreThreshold) _loadMore();
  }

  Future<void> _reload() async {
    final gen = ++_generation;
    setState(() {
      _items.clear();
      _seenIds.clear();
      _unavailable = const [];
      _page = 0;
      _hasMore = true;
      _error = null;
      _moreError = null;
      _loadingMore = false;
      _loadingFirst = true;
    });

    try {
      final result = await _service.fetch(
        date: _date,
        category: _selected,
        page: 1,
      );
      if (!mounted || gen != _generation) return;
      setState(() {
        _append(result);
        _loadingFirst = false;
      });
      _fillViewportIfNeeded();
    } on FeedServiceException catch (e) {
      if (!mounted || gen != _generation) return;
      setState(() {
        _error = e.message;
        _loadingFirst = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingFirst || _loadingMore || !_hasMore || _error != null) return;
    final gen = _generation;
    setState(() {
      _loadingMore = true;
      _moreError = null;
    });

    try {
      final result = await _service.fetch(
        date: _date,
        category: _selected,
        page: _page + 1,
      );
      if (!mounted || gen != _generation) return;
      setState(() {
        _append(result);
        _loadingMore = false;
      });
      _fillViewportIfNeeded();
    } on FeedServiceException catch (e) {
      if (!mounted || gen != _generation) return;
      setState(() {
        _moreError = e.message;
        _loadingMore = false;
      });
    }
  }

  void _append(FeedPage result) {
    for (final item in result.items) {
      if (_seenIds.add(item.id)) _items.add(item);
    }
    _page = result.page;
    _hasMore = result.hasMore;
    _unavailable = result.unavailable;
  }

  /// Jika isi halaman belum memenuhi layar (tidak bisa di-scroll), lanjut muat berikutnya.
  void _fillViewportIfNeeded() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      if (_hasMore && _scroll.position.maxScrollExtent <= _loadMoreThreshold) {
        _loadMore();
      }
    });
  }

  Future<void> _pickDate() async {
    final today = _today();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: _firstDate,
      lastDate: today,
      helpText: 'Pilih tanggal',
    );
    if (picked == null || !mounted) return;
    final day = DateTime(picked.year, picked.month, picked.day);
    if (day == _date) return;
    _date = day;
    _jumpToTop();
    _reload();
  }

  void _onCategoryChanged(FeedCategory c) {
    if (c == _selected) return;
    _selected = c;
    _jumpToTop();
    _reload();
  }

  void _jumpToTop() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const UpperNavbar(),
      backgroundColor: const Color(0xEEEEEEEE),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _reload,
          child: CustomScrollView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: FeedHeaderCard(
                    date: _date,
                    selected: _selected,
                    onCategoryChanged: _onCategoryChanged,
                    onDateTap: _pickDate,
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 14)),
              ..._buildBody(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildBody() {
    const pad = EdgeInsets.symmetric(horizontal: 16);

    if (_loadingFirst) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }

    if (_error != null) {
      return [
        SliverPadding(
          padding: pad,
          sliver: SliverToBoxAdapter(
            child: FeedMessageCard(
              icon: Icons.cloud_off_rounded,
              message: _error!,
              onAction: _reload,
            ),
          ),
        ),
      ];
    }

    if (_items.isEmpty) {
      return [
        SliverPadding(
          padding: pad,
          sliver: SliverToBoxAdapter(
            child: FeedMessageCard(
              icon: Icons.event_busy_rounded,
              message: _unavailable.isNotEmpty
                  ? 'Sebagian sumber gagal dimuat (${_unavailable.join(', ')}). '
                      'Belum tentu tidak ada kejadian — tarik untuk memuat ulang.'
                  : 'Tidak ada kejadian ${_selected == FeedCategory.semua ? '' : '${_selected.label.toLowerCase()} '}pada tanggal ini.',
            ),
          ),
        ),
      ];
    }

    return [
      if (_unavailable.isNotEmpty)
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          sliver: SliverToBoxAdapter(
            child: FeedMessageCard(
              icon: Icons.warning_amber_rounded,
              message:
                  'Data ${_unavailable.join(', ')} gagal dimuat, daftar mungkin tidak lengkap.',
            ),
          ),
        ),
      SliverPadding(
        padding: pad,
        sliver: SliverFeedList(items: _items),
      ),
      SliverPadding(
        padding: pad,
        sliver: SliverToBoxAdapter(
          child: FeedListFooter(
            loadingMore: _loadingMore,
            error: _moreError,
            hasMore: _hasMore,
            onRetry: _loadMore,
          ),
        ),
      ),
    ];
  }
}
