import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../domain/models.dart';
import '../dashboard/dashboard_controller.dart';
import 'activity_row.dart';

enum ActivityFilter { all, sent, received, pending }

/// All 1,000 seeded items.
///
/// Performance: ListView.builder only builds rows that are on screen, rows
/// are stateless with no per-row controllers, the list is filtered once per
/// filter change (not per frame), and the JSON was decoded off the UI
/// isolate. We deliberately don't use `itemExtent`/`prototypeItem`: at
/// 200% text some names wrap, and a fixed extent would clip them.
class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key, required this.controller});

  final DashboardController controller;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  ActivityFilter _filter = ActivityFilter.all;
  List<Activity>? _source;
  List<Activity> _filtered = const [];

  List<Activity> _apply(List<Activity> all) {
    if (identical(all, _source) && _filteredFor == _filter) return _filtered;
    _source = all;
    _filteredFor = _filter;
    return _filtered = switch (_filter) {
      ActivityFilter.all => all,
      ActivityFilter.sent => all.where((a) => a.direction == ActivityDirection.sent).toList(),
      ActivityFilter.received => all.where((a) => a.direction == ActivityDirection.received).toList(),
      ActivityFilter.pending => all.where((a) => a.status == ActivityStatus.pending).toList(),
    };
  }

  ActivityFilter? _filteredFor;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Padding(
          padding: EdgeInsets.only(left: WmSpace.screen),
          child: Text('Activity'),
        ),
      ),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) => switch (widget.controller.state) {
          DashboardLoading() => const _ListSkeleton(),
          DashboardFailed() => Center(
            child: StateView.error(
              title: "We couldn't load your activity",
              message: 'Check your connection and try again.',
              onAction: widget.controller.load,
            ),
          ),
          DashboardLoaded(:final data) => _buildList(context, data.activity),
        },
      ),
    );
  }

  Widget _buildList(BuildContext context, List<Activity> all) {
    final items = _apply(all);
    final now = DateTime.now();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(WmSpace.screen, 0, WmSpace.screen, WmSpace.x8),
          child: SegmentedControl<ActivityFilter>(
            semanticLabel: 'Filter activity',
            segments: const [
              WmSegment(value: ActivityFilter.all, label: 'All'),
              WmSegment(value: ActivityFilter.sent, label: 'Sent'),
              WmSegment(value: ActivityFilter.received, label: 'Received'),
              WmSegment(value: ActivityFilter.pending, label: 'Pending'),
            ],
            selected: _filter,
            onChanged: (f) => setState(() => _filter = f),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: widget.controller.refresh,
            color: context.wm.primary,
            child: items.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      StateView(
                        icon: WmIcons.activity,
                        title: all.isEmpty ? 'No activity yet' : 'Nothing here',
                        message: all.isEmpty
                            ? 'When you send money or pay with your card, it shows up here.'
                            : 'No ${_filter.name} transactions. Try another filter.',
                      ),
                    ],
                  )
                : Scrollbar(
                    child: ListView.builder(
                      key: PageStorageKey('activity-${_filter.name}'),
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(WmSpace.screen, 0, WmSpace.screen, WmSpace.x24),
                      itemCount: items.length,
                      // Rows are cheap to rebuild; keeping 1,000 alive
                      // would only cost memory.
                      addAutomaticKeepAlives: false,
                      itemBuilder: (context, i) => ActivityRow(activity: items[i], now: now),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) {
    return SkeletonScope(
      label: 'Loading activity',
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: WmSpace.screen),
        itemCount: 10,
        itemBuilder: (_, _) => const Padding(
          padding: EdgeInsets.symmetric(vertical: WmSpace.x12),
          child: Row(
            children: [
              Skeleton(width: 40, height: 40, radius: 20),
              SizedBox(width: WmSpace.x12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Skeleton(width: 140, height: 14),
                    SizedBox(height: WmSpace.x8),
                    Skeleton(width: 90, height: 12),
                  ],
                ),
              ),
              Skeleton(width: 70, height: 14),
            ],
          ),
        ),
      ),
    );
  }
}
