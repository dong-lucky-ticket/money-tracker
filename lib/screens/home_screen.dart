import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';

import '../models/record.dart';
import '../providers/data_provider.dart';
import '../screens/search_screen.dart';
import '../theme/app_colors.dart';
import '../utils/record_queries.dart';
import '../utils/record_timeline.dart';
import '../widgets/edit_record_sheet.dart';
import '../widgets/common/empty_state.dart';
import '../widgets/record/record_list_item.dart';

// Note: floatingActionButton replacement skipped as it is likely located in the parent Scaffold/MainScreen.
class HomeScreen extends StatefulWidget {
  final VoidCallback onOpenDrawer;
  final ValueChanged<bool> onScrollToTopVisibilityChanged;

  const HomeScreen({
    super.key,
    required this.onOpenDrawer,
    required this.onScrollToTopVisibilityChanged,
  });

  @override
  HomeScreenState createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  DataProvider? _provider;
  final ScrollController _scrollController = ScrollController();
  DateTime _selectedMonth = _monthOnly(DateTime.now());
  final List<DateTime> _loadedMonths = [];
  final Map<DateTime, GlobalKey> _monthAnchorKeys = {};
  final Map<String, GlobalKey> _recordAnchorKeys = {};
  final GlobalKey _listViewportKey = GlobalKey();
  bool _anchorUpdateScheduled = false;
  bool _positioningSelectedMonth = false;
  bool _userScrollActive = false;
  bool _scrollingTowardOlder = false;
  bool _scrollingTowardNewer = false;

  static DateTime _monthOnly(DateTime date) {
    return DateTime(date.year, date.month);
  }

  DateTime _resolveDisplayMonth(DataProvider provider) {
    final records = provider.records;
    if (records.isEmpty) {
      return _monthOnly(DateTime.now());
    }
    return _monthOnly(records.first.date);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.read<DataProvider>();
    if (!identical(_provider, provider)) {
      _provider = provider;
      _selectedMonth = _resolveDisplayMonth(provider);
      _loadedMonths
        ..clear()
        ..add(_selectedMonth);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _selectMonth(DateTime month) {
    final normalizedMonth = _monthOnly(month);
    final provider = context.read<DataProvider>();
    DateTime? nextMonth;
    for (final record in provider.records) {
      final recordMonth = _monthOnly(record.date);
      if (!recordMonth.isAfter(normalizedMonth)) continue;
      if (nextMonth == null || recordMonth.isBefore(nextMonth)) {
        nextMonth = recordMonth;
      }
    }

    setState(() {
      _selectedMonth = normalizedMonth;
      _loadedMonths
        ..clear()
        ..addAll([
          if (nextMonth != null) nextMonth,
          normalizedMonth,
        ]);
      _monthAnchorKeys.clear();
      _scrollingTowardOlder = false;
      _scrollingTowardNewer = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      var targetOffset = 0.0;
      if (nextMonth != null) {
        final newerMonthObject =
            _monthAnchorKeys[nextMonth]?.currentContext?.findRenderObject();
        if (newerMonthObject is RenderBox && newerMonthObject.hasSize) {
          targetOffset = newerMonthObject.size.height;
        }
      }
      final position = _scrollController.position;
      _positioningSelectedMonth = true;
      _scrollController.jumpTo(
        targetOffset.clamp(position.minScrollExtent, position.maxScrollExtent),
      );
      _positioningSelectedMonth = false;
      _updateScrollToTopVisibility();
    });
  }

  DateTime? _previousMonthWithRecords(DataProvider provider) {
    final oldestLoadedMonth = _loadedMonths.last;
    DateTime? previousMonth;
    for (final record in provider.records) {
      final month = _monthOnly(record.date);
      if (!month.isBefore(oldestLoadedMonth)) continue;
      if (previousMonth == null || month.isAfter(previousMonth)) {
        previousMonth = month;
      }
    }
    return previousMonth;
  }

  DateTime? _nextMonthWithRecords(DataProvider provider) {
    final newestLoadedMonth = _loadedMonths.first;
    DateTime? nextMonth;
    for (final record in provider.records) {
      final month = _monthOnly(record.date);
      if (!month.isAfter(newestLoadedMonth)) continue;
      if (nextMonth == null || month.isBefore(nextMonth)) {
        nextMonth = month;
      }
    }
    return nextMonth;
  }

  bool _handleListScrollEnd(
      ScrollEndNotification notification, DataProvider provider) {
    if (notification.depth != 0) {
      return false;
    }

    _appendPreviousMonthIfNearBottom(provider, notification.metrics);
    _prependNextMonthIfNearTop(provider, notification.metrics);
    _userScrollActive = false;
    _scrollingTowardOlder = false;
    _scrollingTowardNewer = false;
    return false;
  }

  void _appendPreviousMonthIfNearBottom(
    DataProvider provider,
    ScrollMetrics metrics,
  ) {
    final prefetchDistance = metrics.viewportDimension * 1.5;
    if (!_scrollingTowardOlder ||
        metrics.extentAfter > prefetchDistance ||
        metrics.pixels == 0) {
      return;
    }

    _scrollingTowardOlder = false;
    final previousMonth = _previousMonthWithRecords(provider);
    if (previousMonth == null) return;

    setState(() => _loadedMonths.add(previousMonth));
    _scheduleMonthAnchorUpdate();
  }

  void _prependNextMonthIfNearTop(
    DataProvider provider,
    ScrollMetrics metrics,
  ) {
    final prefetchDistance = metrics.viewportDimension * 1.5;
    if (!_scrollingTowardNewer || metrics.extentBefore > prefetchDistance) {
      return;
    }

    _scrollingTowardNewer = false;
    final nextMonth = _nextMonthWithRecords(provider);
    if (nextMonth == null) return;

    final currentFirstMonth = _loadedMonths.first;
    final currentFirstMonthObject =
        _monthAnchorKeys[currentFirstMonth]?.currentContext?.findRenderObject();
    final currentFirstMonthTop =
        currentFirstMonthObject is RenderBox && currentFirstMonthObject.hasSize
            ? currentFirstMonthObject.localToGlobal(Offset.zero).dy
            : null;

    setState(() => _loadedMonths.insert(0, nextMonth));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (currentFirstMonthTop != null && _scrollController.hasClients) {
        final updatedObject = _monthAnchorKeys[currentFirstMonth]
            ?.currentContext
            ?.findRenderObject();
        if (updatedObject is RenderBox && updatedObject.hasSize) {
          final updatedTop = updatedObject.localToGlobal(Offset.zero).dy;
          final offset =
              _scrollController.offset + updatedTop - currentFirstMonthTop;
          final position = _scrollController.position;
          _scrollController.jumpTo(
            offset.clamp(position.minScrollExtent, position.maxScrollExtent),
          );
        }
      }
      _scheduleMonthAnchorUpdate();
    });
  }

  void _updateMonthAnchor() {
    final viewportObject = _listViewportKey.currentContext?.findRenderObject();
    if (viewportObject is! RenderBox || !viewportObject.hasSize) return;

    final viewportTop = viewportObject.localToGlobal(Offset.zero).dy;
    final anchorLine = viewportTop + 8;
    var anchoredMonth = _loadedMonths.first;
    var precedingMonth = _loadedMonths.first;
    var foundMonthAtAnchor = false;
    for (final month in _loadedMonths) {
      final anchorObject =
          _monthAnchorKeys[month]?.currentContext?.findRenderObject();
      if (anchorObject is! RenderBox || !anchorObject.hasSize) continue;
      final anchorTop = anchorObject.localToGlobal(Offset.zero).dy;
      if (anchorTop <= anchorLine) {
        precedingMonth = month;
      }
      if (anchorTop <= anchorLine &&
          anchorObject
                  .localToGlobal(
                    Offset(0, anchorObject.size.height),
                  )
                  .dy >
              anchorLine) {
        anchoredMonth = month;
        foundMonthAtAnchor = true;
        break;
      }
    }
    if (!foundMonthAtAnchor) anchoredMonth = precedingMonth;

    if (anchoredMonth != _selectedMonth && mounted) {
      setState(() => _selectedMonth = anchoredMonth);
    }
  }

  void _scheduleMonthAnchorUpdate() {
    if (_anchorUpdateScheduled) return;
    _anchorUpdateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _anchorUpdateScheduled = false;
      if (!mounted) return;
      _updateMonthAnchor();
      _updateScrollToTopVisibility();
    });
  }

  void _updateScrollToTopVisibility() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    final shouldShow = position.pixels > position.viewportDimension * 1.25;
    widget.onScrollToTopVisibilityChanged(shouldShow);
  }

  void scrollToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  void showRecord(String recordId) {
    final provider = context.read<DataProvider>();
    Record? targetRecord;
    for (final record in provider.records) {
      if (record.id == recordId) {
        targetRecord = record;
        break;
      }
    }
    if (targetRecord == null) return;

    final targetMonth = _monthOnly(targetRecord.date);
    setState(() {
      _selectedMonth = targetMonth;
      _loadedMonths
        ..clear()
        ..add(targetMonth);
      _monthAnchorKeys.clear();
      _scrollingTowardOlder = false;
      _scrollingTowardNewer = false;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.jumpTo(0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final recordContext = _recordAnchorKeys[recordId]?.currentContext;
        if (recordContext == null) return;
        Scrollable.ensureVisible(
          recordContext,
          alignment: 0.12,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        );
      });
    });
  }

  void _pickMonth() {
    showDialog(
      context: context,
      builder: (context) {
        int tempYear = _selectedMonth.year;
        return AlertDialog(
          title: const Text('选择月份'),
          content: StatefulBuilder(
            builder: (context, setStateDialog) {
              return SizedBox(
                width: 300,
                height: 300,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                            icon: const Icon(Icons.chevron_left),
                            onPressed: () => setStateDialog(() => tempYear--)),
                        Text('$tempYear年',
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        IconButton(
                            icon: const Icon(Icons.chevron_right),
                            onPressed: () => setStateDialog(() => tempYear++)),
                      ],
                    ),
                    Expanded(
                      child: GridView.builder(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3, childAspectRatio: 2),
                        itemCount: 12,
                        itemBuilder: (context, index) {
                          int month = index + 1;
                          bool isSelected = tempYear == _selectedMonth.year &&
                              month == _selectedMonth.month;
                          return InkWell(
                            onTap: () {
                              _selectMonth(DateTime(tempYear, month));
                              Navigator.pop(context);
                            },
                            child: Container(
                              alignment: Alignment.center,
                              margin: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFF4A90E2)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text('$month月',
                                  style: TextStyle(
                                      color: isSelected
                                          ? Colors.white
                                          : Colors.black87)),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          // 顶部导航
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: SizedBox(
              height: 48,
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: IconButton(
                      alignment: Alignment.centerLeft,
                      padding: EdgeInsets.zero,
                      onPressed: widget.onOpenDrawer,
                      tooltip: '打开菜单',
                      icon: const Icon(
                        Icons.menu,
                        size: 28,
                        color: Color(0xFF4B5563),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: _pickMonth,
                      borderRadius: BorderRadius.circular(8),
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              DateFormat('yyyy年M月').format(_selectedMonth),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                height: 1,
                                color: Color(0xFF111827),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              MdiIcons.chevronDown,
                              color: const Color(0xFF6B7280),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: IconButton(
                      alignment: Alignment.centerRight,
                      padding: EdgeInsets.zero,
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const SearchScreen(),
                          ),
                        );
                      },
                      tooltip: '搜索账单',
                      icon: Icon(
                        MdiIcons.magnify,
                        size: 28,
                        color: const Color(0xFF4B5563),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Consumer<DataProvider>(
              builder: (context, provider, child) {
                final monthRecords =
                    recordsForMonth(provider.records, _selectedMonth);
                return _buildOverviewCard(summarizeRecords(monthRecords));
              },
            ),
          ),

          // 主内容滚动区
          Expanded(
            child: Consumer<DataProvider>(builder: (context, provider, child) {
              return NotificationListener<ScrollEndNotification>(
                onNotification: (notification) =>
                    _handleListScrollEnd(notification, provider),
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification is ScrollStartNotification &&
                        notification.dragDetails != null) {
                      _userScrollActive = true;
                    } else if (notification is ScrollUpdateNotification) {
                      if (_positioningSelectedMonth) return false;
                      final scrollDelta = notification.scrollDelta;
                      if (!_userScrollActive) {
                        _scheduleMonthAnchorUpdate();
                        return false;
                      }
                      if (scrollDelta != null && scrollDelta > 0) {
                        _scrollingTowardOlder = true;
                        _scrollingTowardNewer = false;
                        _appendPreviousMonthIfNearBottom(
                          provider,
                          notification.metrics,
                        );
                      } else if (scrollDelta != null && scrollDelta < 0) {
                        _scrollingTowardNewer = true;
                        _scrollingTowardOlder = false;
                        _prependNextMonthIfNearTop(
                          provider,
                          notification.metrics,
                        );
                      }
                      _scheduleMonthAnchorUpdate();
                    }
                    return false;
                  },
                  child: ListView(
                    key: _listViewportKey,
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                    physics: const BouncingScrollPhysics(),
                    children: [
                      for (final month in _loadedMonths)
                        _buildMonthSection(month, provider),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthSection(DateTime month, DataProvider provider) {
    final records = recordsForMonth(provider.records, month);
    final sections = buildRecordTimelineSections(records);
    final monthAnchorKey = _monthAnchorKeys.putIfAbsent(month, GlobalKey.new);

    return RepaintBoundary(
      key: monthAnchorKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (records.isEmpty && month == _loadedMonths.first)
            _buildEmptyState()
          else if (records.isNotEmpty)
            ...sections
                .map((section) => _buildDailyRecordList(section, provider)),
        ],
      ),
    );
  }

  Widget _buildOverviewCard(RecordAmountSummary summary) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary,
            AppColors.primary.withOpacity(0.88),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.18),
            blurRadius: 14,
            offset: const Offset(0, 6),
          )
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '本月支出',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.82),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 7),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '￥${summary.expense.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      height: 1.05,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Container(
            width: 1,
            height: 52,
            color: Colors.white.withOpacity(0.24),
          ),
          const SizedBox(width: 14),
          Expanded(
            flex: 5,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildSummaryMetric('收入', summary.income),
                const SizedBox(height: 9),
                _buildSummaryMetric('结余', summary.balance),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryMetric(String label, double amount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.72),
            fontSize: 11,
            height: 1.2,
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              amount.toStringAsFixed(2),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                height: 1.2,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDailyRecordList(
    RecordTimelineSection section,
    DataProvider provider,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        // 日期和汇总
        Padding(
          padding: const EdgeInsets.only(top: 6.0, left: 4.0, right: 4.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                section.label(),
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFF6B7280)),
              ),
              Text(
                '支出 ${section.expense.toStringAsFixed(2)}  收入 ${section.income.toStringAsFixed(2)}',
                style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
              ),
            ],
          ),
        ),

        // 记录列表
        ...section.records.map((r) => _buildRecordItem(r, provider)),
      ],
    );
  }

  Widget _buildRecordItem(Record record, DataProvider provider) {
    final recordAnchorKey =
        _recordAnchorKeys.putIfAbsent(record.id, GlobalKey.new);
    return KeyedSubtree(
      key: recordAnchorKey,
      child: RecordListItem(
        record: record,
        margin: const EdgeInsets.only(top: 12),
        onTap: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => EditRecordSheet(record: record, provider: provider),
          );
        },
        onConfirmDelete: () async {
          return await showDialog<bool>(
            context: context,
            builder: (dialogContext) {
              return AlertDialog(
                title: const Text('移入回收站'),
                content: const Text('这条账单将移入回收站，之后仍可恢复。确定继续吗？'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    child: const Text(
                      '取消',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    child: const Text(
                      '移入回收站',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              );
            },
          );
        },
        onDelete: () => provider.deleteRecord(record.id),
        onToggleVoided: () {
          provider.toggleRecordVoided(record);
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return EmptyState(
      icon: Icon(
        MdiIcons.textBoxRemoveOutline,
        size: 64,
        color: AppColors.border,
      ),
      title: '本月还没有记账哦\n快去记录第一笔账单吧！',
    );
  }
}
